import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medicion_visualizacion_viniles_ar/features/pocket_guard/logic/pocket_guard_controller.dart';
import 'package:medicion_visualizacion_viniles_ar/features/pocket_guard/services/alert_actuator_service.dart';
import 'package:medicion_visualizacion_viniles_ar/features/pocket_guard/services/background_guard_service.dart';
import 'package:medicion_visualizacion_viniles_ar/features/pocket_guard/services/sensor_fusion_service.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/models/alert_settings.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/models/guard_status.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/models/security_incident.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/state/guardian_scope.dart';

import '../../guardian_state_test.dart';

class _IdleSensorService implements SensorFusionService {
  final StreamController<SensorReading> _controller =
      StreamController<SensorReading>.broadcast();

  @override
  Stream<SensorReading> get readings => _controller.stream;

  @override
  SensorReading get latestReading => SensorReading.initial();

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<String> getDeviceLabel() async => 'Xiaomi 17T';

  @override
  void dispose() {
    _controller.close();
  }
}

class _IdleActuatorService implements AlertActuatorService {
  @override
  bool get audioReady => true;

  @override
  bool get flashlightAvailable => true;

  @override
  String? get lastErrorMessage => null;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> checkFlashlightAvailability() async => true;

  @override
  Future<void> startSiren() async {}

  @override
  Future<void> stopSiren() async {}

  @override
  Future<String> testSiren() async => 'OK';

  @override
  Future<void> startFlashStrobe() async {}

  @override
  Future<void> stopFlashStrobe() async {}

  @override
  Future<String> testFlashlight() async => 'OK';

  @override
  Future<void> triggerVibrationPulse({int durationMs = 350}) async {}

  @override
  Future<void> enableWakelock() async {}

  @override
  Future<void> disableWakelock() async {}

  @override
  Future<void> stopAllAlerts() async {}

  @override
  Future<void> dispose() async {}
}

class _FakeBackgroundGuardService implements BackgroundGuardService {
  final StreamController<BackgroundGuardSnapshot> eventController =
      StreamController<BackgroundGuardSnapshot>.broadcast();

  BackgroundGuardSnapshot? currentSnapshot;
  BackgroundReadiness readiness = const BackgroundReadiness(
    notificationsGranted: true,
    ignoringBatteryOptimizations: true,
  );
  int startArmingCalls = 0;
  int cancelArmingCalls = 0;
  int disarmCalls = 0;
  int sosCalls = 0;
  int clearIncidentsCalls = 0;
  AlertSettings? lastUpdatedSettings;

  @override
  bool get isSupported => true;

  @override
  Stream<BackgroundGuardSnapshot> get events => eventController.stream;

  @override
  Future<void> startArming(AlertSettings settings) async {
    startArmingCalls++;
  }

  @override
  Future<void> cancelArming() async {
    cancelArmingCalls++;
  }

  @override
  Future<void> updateSettings(AlertSettings settings) async {
    lastUpdatedSettings = settings;
  }

  @override
  Future<void> triggerManualSos(AlertSettings settings) async {
    sosCalls++;
  }

  @override
  Future<void> disarm() async {
    disarmCalls++;
  }

  @override
  Future<BackgroundGuardSnapshot?> getSnapshot() async => currentSnapshot;

  @override
  Future<void> clearPendingIncidents() async {
    clearIncidentsCalls++;
    currentSnapshot = null;
  }

  @override
  Future<BackgroundReadiness> getReadiness() async => readiness;

  @override
  Future<bool> requestNotificationPermission() async => true;

  @override
  Future<bool> requestIgnoreBatteryOptimizations() async => true;

  @override
  void dispose() {
    eventController.close();
  }
}

void main() {
  group('BackgroundGuardService integration', () {
    test('delega armado y sincroniza alarma disparada con pantalla apagada', () async {
      final state = GuardianState(
        repository: FakeGuardianRepository(),
        autoLoad: false,
      );
      final background = _FakeBackgroundGuardService();
      final controller = PocketGuardController(
        guardianState: state,
        sensorService: _IdleSensorService(),
        actuatorService: _IdleActuatorService(),
        backgroundService: background,
      );

      await controller.initialize();
      controller.startArming();
      await Future<void>.delayed(Duration.zero);

      expect(background.startArmingCalls, 1);
      expect(controller.status, GuardStatus.arming);

      background.eventController.add(
        BackgroundGuardSnapshot(
          status: GuardStatus.triggered,
          detectionMode: DetectionMode.fullFusion,
          armingSecondsRemaining: 0,
          graceSecondsRemaining: 0,
          currentAccelerationMs2: 19.4,
          peakAccelerationMs2: 19.4,
          accelerometerAvailable: true,
          proximityAvailable: true,
          usingFallbackMode: false,
          isProximityNear: false,
          flashlightAvailable: true,
          audioReady: true,
          pendingIncidents: [
            SecurityIncident(
              occurredAt: DateTime(2026, 12, 14, 21, 45),
              peakAccelerationMs2: 19.4,
              profileCode: 'crowded_transit',
              detectionMode: DetectionMode.fullFusion,
              outcome: IncidentOutcome.alarmTriggered,
              deviceLabel: 'Xiaomi 17T',
              notes: 'Disparo en segundo plano con pantalla bloqueada.',
            ),
          ],
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(controller.status, GuardStatus.triggered);
      expect(controller.showPinOverlay, isTrue);
      expect(background.clearIncidentsCalls, 1);
      expect(state.incidents.length, 1);
      expect(state.incidents.first.outcome, IncidentOutcome.alarmTriggered);

      final wrong = await controller.submitPin('9999');
      expect(wrong, isFalse);
      expect(background.disarmCalls, 0);

      final ok = await controller.submitPin('1234');
      expect(ok, isTrue);
      expect(background.disarmCalls, 1);
      expect(controller.status, GuardStatus.disarmed);

      controller.dispose();
      state.dispose();
    });

    test('propaga cambios de ajustes al servicio activo y cancela falsa alarma con PIN', () async {
      final state = GuardianState(
        repository: FakeGuardianRepository(),
        autoLoad: false,
      );
      final background = _FakeBackgroundGuardService();
      final controller = PocketGuardController(
        guardianState: state,
        sensorService: _IdleSensorService(),
        actuatorService: _IdleActuatorService(),
        backgroundService: background,
      );

      await controller.initialize();
      background.eventController.add(
        const BackgroundGuardSnapshot(
          status: GuardStatus.armed,
          detectionMode: DetectionMode.fullFusion,
          armingSecondsRemaining: 0,
          graceSecondsRemaining: 0,
          currentAccelerationMs2: 0.4,
          peakAccelerationMs2: 0.4,
          accelerometerAvailable: true,
          proximityAvailable: true,
          usingFallbackMode: false,
          isProximityNear: true,
          flashlightAvailable: true,
          audioReady: true,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.status, GuardStatus.armed);

      await state.updateSettings(state.settings.copyWith(graceSeconds: 5));
      expect(background.lastUpdatedSettings?.graceSeconds, 5);

      background.eventController.add(
        const BackgroundGuardSnapshot(
          status: GuardStatus.preAlarm,
          detectionMode: DetectionMode.fullFusion,
          armingSecondsRemaining: 0,
          graceSecondsRemaining: 5,
          currentAccelerationMs2: 14.8,
          peakAccelerationMs2: 14.8,
          accelerometerAvailable: true,
          proximityAvailable: true,
          usingFallbackMode: false,
          isProximityNear: false,
          flashlightAvailable: true,
          audioReady: true,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.status, GuardStatus.preAlarm);

      final cancelled = await controller.submitPin('1234');
      expect(cancelled, isTrue);
      expect(background.disarmCalls, 1);
      expect(state.incidents.length, 1);
      expect(state.incidents.first.outcome, IncidentOutcome.falseAlarmCancelled);

      controller.dispose();
      state.dispose();
    });
  });
}
