import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medicion_visualizacion_viniles_ar/features/pocket_guard/logic/pocket_guard_controller.dart';
import 'package:medicion_visualizacion_viniles_ar/features/pocket_guard/services/alert_actuator_service.dart';
import 'package:medicion_visualizacion_viniles_ar/features/pocket_guard/services/sensor_fusion_service.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/models/guard_status.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/state/guardian_scope.dart';

import '../../guardian_state_test.dart';

class _FakeSensorFusionService implements SensorFusionService {
  final StreamController<SensorReading> controller =
      StreamController<SensorReading>.broadcast();
  SensorReading _latest = SensorReading.initial();

  void emit(SensorReading reading) {
    _latest = reading;
    controller.add(reading);
  }

  @override
  Stream<SensorReading> get readings => controller.stream;

  @override
  SensorReading get latestReading => _latest;

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<String> getDeviceLabel() async => 'Xiaomi 17T';

  @override
  void dispose() {
    controller.close();
  }
}

class _FakeAlertActuatorService implements AlertActuatorService {
  bool sirenRunning = false;
  bool flashRunning = false;
  bool wakelockEnabled = false;
  bool failFlash = false;
  int vibrationCount = 0;

  @override
  bool audioReady = true;

  @override
  bool flashlightAvailable = true;

  @override
  String? lastErrorMessage;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> checkFlashlightAvailability() async => !failFlash;

  @override
  Future<void> startSiren() async {
    sirenRunning = true;
  }

  @override
  Future<void> stopSiren() async {
    sirenRunning = false;
  }

  @override
  Future<String> testSiren() async => 'Sirena OK';

  @override
  Future<void> startFlashStrobe() async {
    if (failFlash) {
      flashlightAvailable = false;
      lastErrorMessage = 'Flash LED sin permiso';
      return;
    }
    flashRunning = true;
  }

  @override
  Future<void> stopFlashStrobe() async {
    flashRunning = false;
  }

  @override
  Future<String> testFlashlight() async =>
      failFlash ? 'Flash LED sin permiso' : 'Flash OK';

  @override
  Future<void> triggerVibrationPulse({int durationMs = 350}) async {
    vibrationCount++;
  }

  @override
  Future<void> enableWakelock() async {
    wakelockEnabled = true;
  }

  @override
  Future<void> disableWakelock() async {
    wakelockEnabled = false;
  }

  @override
  Future<void> stopAllAlerts() async {
    sirenRunning = false;
    flashRunning = false;
  }

  @override
  Future<void> dispose() async {
    await stopAllAlerts();
    await disableWakelock();
  }
}

void main() {
  group('PocketGuardController', () {
    test('aborta armado si esta descubierto fuera de fallback', () async {
      final state = GuardianState(
        repository: FakeGuardianRepository(),
        autoLoad: false,
      );
      final sensors = _FakeSensorFusionService();
      final actuators = _FakeAlertActuatorService();
      final controller = PocketGuardController(
        guardianState: state,
        sensorService: sensors,
        actuatorService: actuators,
        armingDurationSeconds: 1,
      );

      await controller.initialize();
      sensors.emit(
        SensorReading(
          netAccelerationMs2: 0.2,
          isProximityNear: false,
          accelerometerAvailable: true,
          proximityAvailable: true,
          usingFallbackMode: false,
          timestamp: DateTime.now(),
        ),
      );

      controller.startArming();
      expect(controller.status, GuardStatus.arming);
      await Future<void>.delayed(const Duration(milliseconds: 1150));

      expect(controller.status, GuardStatus.disarmed);
      expect(
        controller.statusNoticeMessage,
        'Coloca el teléfono dentro del bolsillo o mochila para activar',
      );
      expect(actuators.wakelockEnabled, isFalse);

      controller.dispose();
      state.dispose();
    });

    test('fusion bidireccional dispara preAlarm y PIN cancela como falsa alarma', () async {
      final state = GuardianState(
        repository: FakeGuardianRepository(),
        autoLoad: false,
      );
      final sensors = _FakeSensorFusionService();
      final actuators = _FakeAlertActuatorService();
      final controller = PocketGuardController(
        guardianState: state,
        sensorService: sensors,
        actuatorService: actuators,
        armingDurationSeconds: 1,
      );

      await controller.initialize();
      final t0 = DateTime(2026, 12, 13, 18, 0, 0);
      sensors.emit(
        SensorReading(
          netAccelerationMs2: 0.1,
          isProximityNear: true,
          accelerometerAvailable: true,
          proximityAvailable: true,
          usingFallbackMode: false,
          timestamp: t0,
        ),
      );

      controller.startArming();
      await Future<void>.delayed(const Duration(milliseconds: 1150));
      expect(controller.status, GuardStatus.armed);
      expect(actuators.wakelockEnabled, isTrue);

      sensors.emit(
        SensorReading(
          netAccelerationMs2: 16.5,
          isProximityNear: true,
          accelerometerAvailable: true,
          proximityAvailable: true,
          usingFallbackMode: false,
          timestamp: t0.add(const Duration(milliseconds: 200)),
        ),
      );
      sensors.emit(
        SensorReading(
          netAccelerationMs2: 2.0,
          isProximityNear: false,
          accelerometerAvailable: true,
          proximityAvailable: true,
          usingFallbackMode: false,
          timestamp: t0.add(const Duration(milliseconds: 900)),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(controller.status, GuardStatus.preAlarm);
      final wrong = await controller.submitPin('0000');
      expect(wrong, isFalse);
      expect(controller.status, GuardStatus.preAlarm);

      final ok = await controller.submitPin('1234');
      expect(ok, isTrue);
      expect(controller.status, GuardStatus.disarmed);
      expect(actuators.wakelockEnabled, isFalse);
      expect(state.incidents.length, 1);
      expect(state.incidents.first.outcome, IncidentOutcome.falseAlarmCancelled);
      expect(state.incidents.first.detectionMode, DetectionMode.fullFusion);

      controller.dispose();
      state.dispose();
    });

    test('fusion orden inverso y vencimiento de gracia disparan alarma aunque falle flash', () async {
      final state = GuardianState(
        repository: FakeGuardianRepository(),
        autoLoad: false,
      );
      await state.updateSettings(state.settings.copyWith(graceSeconds: 1));
      final sensors = _FakeSensorFusionService();
      final actuators = _FakeAlertActuatorService()..failFlash = true;
      final controller = PocketGuardController(
        guardianState: state,
        sensorService: sensors,
        actuatorService: actuators,
        armingDurationSeconds: 1,
      );

      await controller.initialize();
      final t0 = DateTime(2026, 12, 13, 18, 5, 0);
      sensors.emit(
        SensorReading(
          netAccelerationMs2: 0.1,
          isProximityNear: true,
          accelerometerAvailable: true,
          proximityAvailable: true,
          usingFallbackMode: false,
          timestamp: t0,
        ),
      );

      controller.startArming();
      await Future<void>.delayed(const Duration(milliseconds: 1150));
      expect(controller.status, GuardStatus.armed);

      sensors.emit(
        SensorReading(
          netAccelerationMs2: 1.0,
          isProximityNear: false,
          accelerometerAvailable: true,
          proximityAvailable: true,
          usingFallbackMode: false,
          timestamp: t0.add(const Duration(milliseconds: 100)),
        ),
      );
      sensors.emit(
        SensorReading(
          netAccelerationMs2: 15.0,
          isProximityNear: false,
          accelerometerAvailable: true,
          proximityAvailable: true,
          usingFallbackMode: false,
          timestamp: t0.add(const Duration(milliseconds: 600)),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.status, GuardStatus.preAlarm);

      await Future<void>.delayed(const Duration(milliseconds: 1150));
      expect(controller.status, GuardStatus.triggered);
      expect(actuators.sirenRunning, isTrue);
      expect(actuators.flashRunning, isFalse);
      expect(state.diagnostics.lastErrorMessage, 'Flash LED sin permiso');
      expect(state.incidents.first.outcome, IncidentOutcome.alarmTriggered);

      final disarmed = await controller.submitPin('1234');
      expect(disarmed, isTrue);
      expect(actuators.sirenRunning, isFalse);
      expect(controller.status, GuardStatus.disarmed);

      controller.dispose();
      state.dispose();
    });

    test('modo fallback dispara por acelerometro y registra callbacks de diagnostico', () async {
      final state = GuardianState(
        repository: FakeGuardianRepository(),
        autoLoad: false,
      );
      final sensors = _FakeSensorFusionService();
      final actuators = _FakeAlertActuatorService();
      final controller = PocketGuardController(
        guardianState: state,
        sensorService: sensors,
        actuatorService: actuators,
        armingDurationSeconds: 1,
      );

      await controller.initialize();
      expect(state.onTestSiren, isNotNull);
      expect(state.onTestFlashlight, isNotNull);
      expect(state.onRunSensorDiagnostic, isNotNull);
      expect(await state.onTestSiren!(), 'Sirena OK');
      expect(await state.onTestFlashlight!(), 'Flash OK');

      sensors.emit(
        SensorReading(
          netAccelerationMs2: 0.2,
          isProximityNear: false,
          accelerometerAvailable: true,
          proximityAvailable: false,
          usingFallbackMode: true,
          timestamp: DateTime.now(),
        ),
      );
      controller.startArming();
      await Future<void>.delayed(const Duration(milliseconds: 1150));
      expect(controller.status, GuardStatus.armed);

      sensors.emit(
        SensorReading(
          netAccelerationMs2: 20.5,
          isProximityNear: false,
          accelerometerAvailable: true,
          proximityAvailable: false,
          usingFallbackMode: true,
          timestamp: DateTime.now(),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.status, GuardStatus.preAlarm);

      controller.dispose();
      state.dispose();
    });
  });
}
