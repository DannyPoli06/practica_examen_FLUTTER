import 'package:flutter_test/flutter_test.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/data/guardian_repository.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/models/alert_settings.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/models/guard_status.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/models/security_incident.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/models/sensitivity_profile.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/models/sensor_diagnostics.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/state/guardian_scope.dart';

class FakeGuardianRepository implements GuardianRepository {
  FakeGuardianRepository({
    this.shouldFail = false,
    List<SecurityIncident>? initialIncidents,
    AlertSettings? initialSettings,
  })  : _incidents = List<SecurityIncident>.from(initialIncidents ?? const []),
        _settings = initialSettings ?? AlertSettings.defaults;

  bool shouldFail;
  final List<SecurityIncident> _incidents;
  AlertSettings _settings;
  int _nextId = 1;

  @override
  Future<List<SensitivityProfile>> fetchProfiles() async {
    if (shouldFail) throw Exception('sin conexion');
    return SensitivityProfile.defaults;
  }

  @override
  Future<AlertSettings> fetchSettings({
    List<SensitivityProfile> profiles = SensitivityProfile.defaults,
  }) async {
    if (shouldFail) throw Exception('sin conexion');
    return _settings;
  }

  @override
  Future<AlertSettings> saveSettings(
    AlertSettings settings, {
    List<SensitivityProfile> profiles = SensitivityProfile.defaults,
  }) async {
    if (shouldFail) throw Exception('error guardando');
    _settings = settings;
    return _settings;
  }

  @override
  Future<List<SecurityIncident>> fetchIncidents() async {
    if (shouldFail) throw Exception('sin conexion');
    return List<SecurityIncident>.from(_incidents);
  }

  @override
  Future<SecurityIncident> createIncident(SecurityIncident incident) async {
    if (shouldFail) throw Exception('error red');
    final created = incident.copyWith(id: 'inc-${_nextId++}');
    _incidents.insert(0, created);
    return created;
  }

  @override
  Future<SecurityIncident> updateIncident(
    String incidentId, {
    IncidentOutcome? outcome,
    String? notes,
  }) async {
    if (shouldFail) throw Exception('error actualizando');
    final index = _incidents.indexWhere((item) => item.id == incidentId);
    if (index == -1) throw Exception('no encontrado');
    final updated = _incidents[index].copyWith(
      outcome: outcome ?? _incidents[index].outcome,
      notes: notes ?? _incidents[index].notes,
    );
    _incidents[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteIncident(String incidentId) async {
    if (shouldFail) throw Exception('error eliminando');
    _incidents.removeWhere((item) => item.id == incidentId);
  }

  @override
  Future<void> clearIncidents() async {
    if (shouldFail) throw Exception('error limpiando');
    _incidents.clear();
  }

  @override
  void dispose() {}
}

void main() {
  group('Modelos de GuardianPocket', () {
    test('serializa y reconstruye AlertSettings desde JSON de Supabase', () {
      final original = AlertSettings.defaults.copyWith(
        profile: SensitivityProfile.backpack,
        jerkThresholdMs2: 14.5,
        fusionWindowMs: 1700,
        graceSeconds: 5,
        sirenEnabled: false,
        pinCode: '5678',
      );

      final restored = AlertSettings.fromSupabaseJson(
        original.toSupabaseJson(),
      );

      expect(restored.profile.code, 'backpack');
      expect(restored.jerkThresholdMs2, 14.5);
      expect(restored.fusionWindowMs, 1700);
      expect(restored.graceSeconds, 5);
      expect(restored.sirenEnabled, isFalse);
      expect(restored.pinCode, '5678');
    });

    test('serializa y reconstruye SecurityIncident correctamente', () {
      final incident = SecurityIncident(
        id: 'abc-1',
        occurredAt: DateTime(2026, 12, 13, 18, 15),
        peakAccelerationMs2: 19.4,
        profileCode: 'crowded_transit',
        detectionMode: DetectionMode.fullFusion,
        outcome: IncidentOutcome.alarmTriggered,
        deviceLabel: 'Xiaomi 17T',
        notes: 'Tirón en bus',
      );

      final map = incident.toSupabaseJson();
      map['id'] = 'abc-1';
      final restored = SecurityIncident.fromSupabaseJson(map);

      expect(restored.id, 'abc-1');
      expect(restored.peakAccelerationMs2, 19.4);
      expect(restored.detectionMode, DetectionMode.fullFusion);
      expect(restored.outcome, IncidentOutcome.alarmTriggered);
      expect(restored.deviceLabel, 'Xiaomi 17T');
      expect(restored.notes, 'Tirón en bus');
    });
  });

  group('GuardianState', () {
    test('valida y cambia PIN con reglas de 4 dígitos', () async {
      final repo = FakeGuardianRepository();
      final state = GuardianState(repository: repo, autoLoad: false);
      await state.initialize();

      expect(state.verifyPin('1234'), isTrue);

      final wrongCurrent = await state.changePin(
        currentPin: '0000',
        newPin: '4321',
        confirmPin: '4321',
      );
      expect(wrongCurrent, contains('PIN actual'));

      final invalidFormat = await state.changePin(
        currentPin: '1234',
        newPin: '12a4',
        confirmPin: '12a4',
      );
      expect(invalidFormat, contains('4 dígitos'));

      final ok = await state.changePin(
        currentPin: '1234',
        newPin: '4321',
        confirmPin: '4321',
      );
      expect(ok, isNull);
      expect(state.verifyPin('4321'), isTrue);

      state.dispose();
    });

    test('registra, reclasifica, calcula métricas y elimina incidentes', () async {
      final repo = FakeGuardianRepository();
      final state = GuardianState(repository: repo, autoLoad: false);
      await state.initialize();

      final first = await state.recordIncident(
        SecurityIncident(
          occurredAt: DateTime(2026, 12, 13, 17, 10),
          peakAccelerationMs2: 18.2,
          profileCode: 'crowded_transit',
          detectionMode: DetectionMode.fullFusion,
          outcome: IncidentOutcome.alarmTriggered,
        ),
      );
      await state.recordIncident(
        SecurityIncident(
          occurredAt: DateTime(2026, 12, 13, 17, 25),
          peakAccelerationMs2: 22.6,
          profileCode: 'normal_walk',
          detectionMode: DetectionMode.accelerometerFallback,
          outcome: IncidentOutcome.falseAlarmCancelled,
        ),
      );

      expect(state.totalIncidents, 2);
      expect(state.triggeredCount, 1);
      expect(state.falseAlarmCount, 1);
      expect(state.maxPeakAcceleration, 22.6);

      await state.updateIncident(
        first.id,
        outcome: IncidentOutcome.falseAlarmCancelled,
        notes: 'Confirmado como falsa alarma',
      );
      expect(state.triggeredCount, 0);
      expect(state.falseAlarmCount, 2);

      await state.deleteIncident(first.id);
      expect(state.totalIncidents, 1);

      await state.clearIncidents();
      expect(state.totalIncidents, 0);

      state.dispose();
    });

    test('maneja fallo de red sin cerrar la app y ejecuta diagnóstico con error controlado', () async {
      final repo = FakeGuardianRepository(shouldFail: true);
      final state = GuardianState(repository: repo, autoLoad: false);

      await state.initialize();
      expect(state.syncError, isNotNull);

      final diag = await state.runSensorDiagnostic();
      expect(diag.usingFallbackMode, isTrue);
      expect(diag.lastErrorMessage, isNotNull);

      state.onTestFlashlight = () async => throw Exception('permiso cámara denegado');
      final flashResult = await state.runFlashlightTest();
      expect(flashResult, contains('No se pudo activar el flash'));
      expect(state.diagnostics.flashlightAvailable, isFalse);

      state.onRunSensorDiagnostic = () async => const SensorDiagnostics(
            accelerometerAvailable: true,
            proximityAvailable: true,
            flashlightAvailable: true,
            audioReady: true,
          );
      final okDiag = await state.runSensorDiagnostic();
      expect(okDiag.accelerometerAvailable, isTrue);
      expect(okDiag.proximityAvailable, isTrue);

      state.dispose();
    });
  });
}
