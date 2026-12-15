import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medicion_visualizacion_viniles_ar/core/theme/app_theme.dart';
import 'package:medicion_visualizacion_viniles_ar/features/pocket_guard/logic/pocket_guard_controller.dart';
import 'package:medicion_visualizacion_viniles_ar/features/pocket_guard/presentation/pages/pocket_guard_page.dart';
import 'package:medicion_visualizacion_viniles_ar/features/pocket_guard/services/alert_actuator_service.dart';
import 'package:medicion_visualizacion_viniles_ar/features/pocket_guard/services/sensor_fusion_service.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/models/guard_status.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/state/guardian_scope.dart';

import '../../guardian_state_test.dart';

class _TestSensorService implements SensorFusionService {
  final StreamController<SensorReading> controller =
      StreamController<SensorReading>.broadcast();
  final SensorReading _latest = SensorReading(
    netAccelerationMs2: 0.45,
    isProximityNear: true,
    accelerometerAvailable: true,
    proximityAvailable: true,
    usingFallbackMode: false,
    timestamp: DateTime(2026, 12, 13),
  );

  @override
  Stream<SensorReading> get readings => controller.stream;

  @override
  SensorReading get latestReading => _latest;

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<String> getDeviceLabel() async => 'Tecno Spark 30C';

  @override
  void dispose() {
    controller.close();
  }
}

class _TestActuatorService implements AlertActuatorService {
  bool sirenRunning = false;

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
  Future<void> startSiren() async {
    sirenRunning = true;
  }

  @override
  Future<void> stopSiren() async {
    sirenRunning = false;
  }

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
  Future<void> stopAllAlerts() async {
    sirenRunning = false;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  testWidgets('dispara SOS manual y desactiva unicamente con PIN valido', (
    WidgetTester tester,
  ) async {
    final state = GuardianState(
      repository: FakeGuardianRepository(),
      autoLoad: false,
    );
    final actuators = _TestActuatorService();
    final controller = PocketGuardController(
      guardianState: state,
      sensorService: _TestSensorService(),
      actuatorService: actuators,
    );

    await tester.pumpWidget(
      GuardianScope(
        notifier: state,
        child: MaterialApp(
          theme: AppTheme.light,
          home: PocketGuardPage(controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Monitor de Guardia Anti-Carterista'), findsOneWidget);
    expect(find.text('0.45 m/s²'), findsOneWidget);

    final sosButton = find.byKey(const Key('pocket_guard_sos_button'));
    await tester.ensureVisible(sosButton);
    await tester.pumpAndSettle();
    await tester.tap(sosButton);
    await tester.pumpAndSettle();

    expect(state.guardStatus, GuardStatus.triggered);
    expect(actuators.sirenRunning, isTrue);
    expect(find.text('ALARMA ACTIVA'), findsOneWidget);
    expect(state.incidents.length, 1);
    expect(state.incidents.first.outcome, IncidentOutcome.manualSos);

    for (final digit in ['0', '0', '0', '0']) {
      final keyFinder = find.byKey(Key('pin_key_$digit'));
      await tester.ensureVisible(keyFinder);
      await tester.tap(keyFinder);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('PIN incorrecto. Intenta nuevamente.'), findsOneWidget);
    expect(state.guardStatus, GuardStatus.triggered);

    for (final digit in ['1', '2', '3', '4']) {
      final keyFinder = find.byKey(Key('pin_key_$digit'));
      await tester.ensureVisible(keyFinder);
      await tester.tap(keyFinder);
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(state.guardStatus, GuardStatus.disarmed);
    expect(actuators.sirenRunning, isFalse);

    controller.dispose();
    state.dispose();
  });
}
