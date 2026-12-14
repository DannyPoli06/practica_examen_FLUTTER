import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../shared/models/alert_settings.dart';
import '../../../shared/models/guard_status.dart';
import '../../../shared/models/security_incident.dart';
import '../../../shared/models/sensor_diagnostics.dart';
import '../../../shared/state/guardian_scope.dart';
import '../services/alert_actuator_service.dart';
import '../services/sensor_fusion_service.dart';

class PocketGuardController extends ChangeNotifier {
  PocketGuardController({
    required this.guardianState,
    SensorFusionService? sensorService,
    AlertActuatorService? actuatorService,
    this.armingDurationSeconds = 3,
  }) : _sensorService = sensorService ?? DeviceSensorFusionService(),
       _actuatorService = actuatorService ?? DeviceAlertActuatorService() {
    _registerGlobalCallbacks();
  }

  final GuardianState guardianState;
  final SensorFusionService _sensorService;
  final AlertActuatorService _actuatorService;
  final int armingDurationSeconds;

  StreamSubscription<SensorReading>? _sensorSubscription;
  Timer? _armingTimer;
  Timer? _graceTimer;
  Timer? _alarmVibrationTimer;

  GuardStatus _status = GuardStatus.disarmed;
  SensorReading _latestReading = SensorReading.initial();
  DetectionMode _activeDetectionMode = DetectionMode.fullFusion;
  String _deviceLabel = 'Dispositivo Android';
  int _armingSecondsRemaining = 0;
  int _graceSecondsRemaining = 0;
  double _peakAccelerationMs2 = 0.0;
  bool _wasProximityNear = false;
  DateTime? _lastJerkAt;
  DateTime? _lastUncoveredAt;
  DateTime _lastDiagnosticSyncAt = DateTime.fromMillisecondsSinceEpoch(0);
  String? _statusNoticeMessage;
  String? _pinErrorMessage;
  bool _manualPinPromptOpen = false;
  bool _initialized = false;
  bool _disposed = false;

  GuardStatus get status => _status;
  SensorReading get latestReading => _latestReading;
  AlertSettings get settings => guardianState.settings;
  int get armingSecondsRemaining => _armingSecondsRemaining;
  int get graceSecondsRemaining => _graceSecondsRemaining;
  double get peakAccelerationMs2 => _peakAccelerationMs2;
  String? get statusNoticeMessage => _statusNoticeMessage;
  String? get pinErrorMessage => _pinErrorMessage;
  bool get manualPinPromptOpen => _manualPinPromptOpen;
  bool get usingFallbackMode => _latestReading.usingFallbackMode;

  bool get showDarkPocketOverlay =>
      _status == GuardStatus.armed &&
      settings.darkPocketScreenEnabled &&
      !_manualPinPromptOpen;

  bool get showPinOverlay =>
      _status == GuardStatus.preAlarm ||
      _status == GuardStatus.triggered ||
      (_status == GuardStatus.armed && _manualPinPromptOpen);

  double get activeThresholdMs2 => usingFallbackMode
      ? settings.fallbackThresholdMs2
      : settings.jerkThresholdMs2;

  Future<void> initialize() async {
    if (_initialized || _disposed) {
      return;
    }
    _initialized = true;
    await _actuatorService.initialize();
    _deviceLabel = await _sensorService.getDeviceLabel();
    _sensorSubscription = _sensorService.readings.listen(_onSensorReading);
    await _sensorService.start();
    _latestReading = _sensorService.latestReading;
    _wasProximityNear = _latestReading.isProximityNear;
    _publishDiagnostics(force: true);
    _safeNotify();
  }

  void startArming() {
    if (_status != GuardStatus.disarmed || _disposed) {
      return;
    }
    _clearTimers();
    _statusNoticeMessage = null;
    _pinErrorMessage = null;
    _manualPinPromptOpen = false;
    _armingSecondsRemaining = armingDurationSeconds;
    _setStatus(GuardStatus.arming);

    _armingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      _armingSecondsRemaining -= 1;
      if (_armingSecondsRemaining <= 0) {
        timer.cancel();
        _completeArming();
      } else {
        _safeNotify();
      }
    });
  }

  void cancelArming() {
    if (_status != GuardStatus.arming) {
      return;
    }
    _armingTimer?.cancel();
    _armingTimer = null;
    _armingSecondsRemaining = 0;
    _setStatus(GuardStatus.disarmed);
  }

  void requestManualDisarm() {
    if (_status != GuardStatus.armed) {
      return;
    }
    _pinErrorMessage = null;
    _manualPinPromptOpen = true;
    _safeNotify();
  }

  void cancelManualDisarm() {
    if (!_manualPinPromptOpen) {
      return;
    }
    _manualPinPromptOpen = false;
    _pinErrorMessage = null;
    _safeNotify();
  }

  void clearStatusNotice() {
    if (_statusNoticeMessage == null) {
      return;
    }
    _statusNoticeMessage = null;
    _safeNotify();
  }

  Future<bool> submitPin(String inputPin) async {
    if (!guardianState.verifyPin(inputPin)) {
      _pinErrorMessage = 'PIN incorrecto. Intenta nuevamente.';
      _safeNotify();
      return false;
    }

    _pinErrorMessage = null;
    _manualPinPromptOpen = false;

    if (_status == GuardStatus.preAlarm) {
      final mode = _activeDetectionMode;
      final peak = _peakAccelerationMs2;
      await _disarmInternal();
      await guardianState.recordIncident(
        SecurityIncident(
          occurredAt: DateTime.now(),
          peakAccelerationMs2: peak,
          profileCode: settings.profile.code,
          profileName: settings.profile.name,
          detectionMode: mode,
          outcome: IncidentOutcome.falseAlarmCancelled,
          deviceLabel: _deviceLabel,
          notes: 'Alerta cancelada con PIN durante la cuenta regresiva.',
        ),
      );
      _statusNoticeMessage = 'Guardia desactivada. Falsa alarma registrada.';
      _safeNotify();
      return true;
    }

    if (_status == GuardStatus.triggered || _status == GuardStatus.armed) {
      await _disarmInternal();
      _statusNoticeMessage = 'Guardia desactivada correctamente.';
      _safeNotify();
      return true;
    }

    return true;
  }

  Future<void> triggerManualSos() async {
    if (_disposed || _status == GuardStatus.triggered) {
      return;
    }
    _clearTimers();
    _manualPinPromptOpen = false;
    _pinErrorMessage = null;
    _activeDetectionMode = DetectionMode.manualSos;
    _peakAccelerationMs2 = _latestReading.netAccelerationMs2;
    await _actuatorService.enableWakelock();
    await _activateAlarmOutputs();
    _setStatus(GuardStatus.triggered);
    await guardianState.recordIncident(
      SecurityIncident(
        occurredAt: DateTime.now(),
        peakAccelerationMs2: _peakAccelerationMs2,
        profileCode: settings.profile.code,
        profileName: settings.profile.name,
        detectionMode: DetectionMode.manualSos,
        outcome: IncidentOutcome.manualSos,
        deviceLabel: _deviceLabel,
        notes: 'Activación manual de SOS desde Guardia Activa.',
      ),
    );
    _publishDiagnostics(force: true);
  }

  Future<String> testSiren() async {
    final result = await _actuatorService.testSiren();
    _publishDiagnostics(force: true);
    _safeNotify();
    return result;
  }

  Future<String> testFlashlight() async {
    final result = await _actuatorService.testFlashlight();
    _publishDiagnostics(force: true);
    _safeNotify();
    return result;
  }

  Future<SensorDiagnostics> runSensorDiagnostic() async {
    await _actuatorService.checkFlashlightAvailability();
    final snapshot = _buildDiagnostics();
    guardianState.updateDiagnostics(snapshot);
    _safeNotify();
    return snapshot;
  }

  Future<void> _completeArming() async {
    if (!_latestReading.usingFallbackMode && !_latestReading.isProximityNear) {
      _statusNoticeMessage =
          'Coloca el teléfono dentro del bolsillo o mochila para activar';
      _setStatus(GuardStatus.disarmed);
      return;
    }

    _lastJerkAt = null;
    _lastUncoveredAt = null;
    _peakAccelerationMs2 = 0.0;
    _wasProximityNear = _latestReading.isProximityNear;
    _statusNoticeMessage = null;
    await _actuatorService.enableWakelock();
    _setStatus(GuardStatus.armed);
  }

  void _onSensorReading(SensorReading reading) {
    if (_disposed) {
      return;
    }
    final previousReading = _latestReading;
    _latestReading = reading;

    if (_status == GuardStatus.armed) {
      _evaluateArmedReading(reading);
    }

    _wasProximityNear = reading.isProximityNear;

    final stateChanged =
        previousReading.isProximityNear != reading.isProximityNear ||
        previousReading.proximityAvailable != reading.proximityAvailable ||
        previousReading.accelerometerAvailable !=
            reading.accelerometerAvailable ||
        previousReading.usingFallbackMode != reading.usingFallbackMode ||
        previousReading.lastErrorMessage != reading.lastErrorMessage;

    _publishDiagnostics(force: stateChanged);
    _safeNotify();
  }

  void _evaluateArmedReading(SensorReading reading) {
    _peakAccelerationMs2 = math.max(
      _peakAccelerationMs2,
      reading.netAccelerationMs2,
    );

    if (reading.usingFallbackMode) {
      if (reading.netAccelerationMs2 > settings.fallbackThresholdMs2) {
        _enterPreAlarm(DetectionMode.accelerometerFallback);
      }
      return;
    }

    if (reading.netAccelerationMs2 > settings.jerkThresholdMs2) {
      _lastJerkAt = reading.timestamp;
    }

    if (_wasProximityNear && !reading.isProximityNear) {
      _lastUncoveredAt = reading.timestamp;
    }

    if (!reading.isProximityNear &&
        _lastJerkAt != null &&
        _lastUncoveredAt != null) {
      final deltaMs = _lastJerkAt!.difference(_lastUncoveredAt!).inMilliseconds.abs();
      if (deltaMs <= settings.fusionWindowMs) {
        _enterPreAlarm(DetectionMode.fullFusion);
      }
    }
  }

  void _enterPreAlarm(DetectionMode mode) {
    if (_status != GuardStatus.armed || _disposed) {
      return;
    }
    _clearTimers();
    _manualPinPromptOpen = false;
    _pinErrorMessage = null;
    _activeDetectionMode = mode;
    _graceSecondsRemaining = math.max(1, settings.graceSeconds);
    _setStatus(GuardStatus.preAlarm);

    if (settings.vibrationEnabled) {
      _actuatorService.triggerVibrationPulse(durationMs: 220);
    }

    _graceTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      _graceSecondsRemaining -= 1;
      if (_graceSecondsRemaining <= 0) {
        timer.cancel();
        _triggerAlarm();
      } else {
        if (settings.vibrationEnabled) {
          _actuatorService.triggerVibrationPulse(durationMs: 220);
        }
        _safeNotify();
      }
    });
  }

  Future<void> _triggerAlarm() async {
    if (_disposed) {
      return;
    }
    _clearTimers();
    _graceSecondsRemaining = 0;
    await _activateAlarmOutputs();
    _setStatus(GuardStatus.triggered);

    final notes = _activeDetectionMode == DetectionMode.accelerometerFallback
        ? 'Tirón brusco detectado en modo solo acelerómetro sin PIN a tiempo.'
        : 'Tirón y extracción del bolsillo detectados sin PIN dentro del tiempo de gracia.';

    await guardianState.recordIncident(
      SecurityIncident(
        occurredAt: DateTime.now(),
        peakAccelerationMs2: _peakAccelerationMs2,
        profileCode: settings.profile.code,
        profileName: settings.profile.name,
        detectionMode: _activeDetectionMode,
        outcome: IncidentOutcome.alarmTriggered,
        deviceLabel: _deviceLabel,
        notes: notes,
      ),
    );
    _publishDiagnostics(force: true);
  }

  Future<void> _activateAlarmOutputs() async {
    if (settings.sirenEnabled) {
      await _actuatorService.startSiren();
    }
    if (settings.flashlightEnabled) {
      await _actuatorService.startFlashStrobe();
    }
    if (settings.vibrationEnabled) {
      await _actuatorService.triggerVibrationPulse(durationMs: 450);
      _alarmVibrationTimer?.cancel();
      _alarmVibrationTimer = Timer.periodic(
        const Duration(milliseconds: 800),
        (_) {
          if (!_disposed && _status == GuardStatus.triggered) {
            _actuatorService.triggerVibrationPulse(durationMs: 400);
          }
        },
      );
    }
  }

  Future<void> _disarmInternal() async {
    _clearTimers();
    _armingSecondsRemaining = 0;
    _graceSecondsRemaining = 0;
    _lastJerkAt = null;
    _lastUncoveredAt = null;
    _peakAccelerationMs2 = 0.0;
    await _actuatorService.stopAllAlerts();
    await _actuatorService.disableWakelock();
    _setStatus(GuardStatus.disarmed);
  }

  void _setStatus(GuardStatus next) {
    _status = next;
    guardianState.updateGuardStatus(next);
    _safeNotify();
  }

  void _publishDiagnostics({required bool force}) {
    final now = DateTime.now();
    if (!force &&
        now.difference(_lastDiagnosticSyncAt).inMilliseconds < 250) {
      return;
    }
    _lastDiagnosticSyncAt = now;
    guardianState.updateDiagnostics(_buildDiagnostics());
  }

  SensorDiagnostics _buildDiagnostics() {
    final errorMessage =
        _actuatorService.lastErrorMessage ?? _latestReading.lastErrorMessage;
    return SensorDiagnostics(
      accelerometerAvailable: _latestReading.accelerometerAvailable,
      proximityAvailable: _latestReading.proximityAvailable,
      usingFallbackMode: _latestReading.usingFallbackMode,
      flashlightAvailable: _actuatorService.flashlightAvailable,
      audioReady: _actuatorService.audioReady,
      currentAccelerationMs2: _latestReading.netAccelerationMs2,
      isProximityNear: _latestReading.isProximityNear,
      lastErrorMessage: errorMessage,
      checkedAt: DateTime.now(),
    );
  }

  void _registerGlobalCallbacks() {
    guardianState.onTestSiren = testSiren;
    guardianState.onTestFlashlight = testFlashlight;
    guardianState.onRunSensorDiagnostic = runSensorDiagnostic;
  }

  void _clearTimers() {
    _armingTimer?.cancel();
    _armingTimer = null;
    _graceTimer?.cancel();
    _graceTimer = null;
    _alarmVibrationTimer?.cancel();
    _alarmVibrationTimer = null;
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _clearTimers();
    _sensorSubscription?.cancel();
    _sensorService.dispose();
    _actuatorService.dispose();
    if (guardianState.onTestSiren == testSiren) {
      guardianState.onTestSiren = null;
    }
    if (guardianState.onTestFlashlight == testFlashlight) {
      guardianState.onTestFlashlight = null;
    }
    if (guardianState.onRunSensorDiagnostic == runSensorDiagnostic) {
      guardianState.onRunSensorDiagnostic = null;
    }
    super.dispose();
  }
}
