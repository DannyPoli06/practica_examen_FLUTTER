import 'package:material_ui/material_ui.dart';

import '../data/guardian_repository.dart';
import '../models/alert_settings.dart';
import '../models/guard_status.dart';
import '../models/security_incident.dart';
import '../models/sensitivity_profile.dart';
import '../models/sensor_diagnostics.dart';

class GuardianState extends ChangeNotifier {
  GuardianState({
    GuardianRepository? repository,
    bool autoLoad = true,
  })  : _repository = repository ?? SupabaseGuardianRepository(),
        _ownsRepository = repository == null {
    if (autoLoad) {
      initialize();
    }
  }

  final GuardianRepository _repository;
  final bool _ownsRepository;

  int _selectedTabIndex = 0;
  GuardStatus _guardStatus = GuardStatus.disarmed;
  AlertSettings _settings = AlertSettings.defaults;
  List<SensitivityProfile> _profiles = SensitivityProfile.defaults;
  List<SecurityIncident> _incidents = [];
  SensorDiagnostics _diagnostics = SensorDiagnostics.initial;

  bool _isLoadingData = false;
  bool _isSavingSettings = false;
  bool _isRunningDiagnostic = false;
  String? _syncError;

  Future<String> Function()? onTestSiren;
  Future<String> Function()? onTestFlashlight;
  Future<SensorDiagnostics> Function()? onRunSensorDiagnostic;

  int get selectedTabIndex => _selectedTabIndex;
  GuardStatus get guardStatus => _guardStatus;
  AlertSettings get settings => _settings;
  List<SensitivityProfile> get profiles => List.unmodifiable(_profiles);
  List<SecurityIncident> get incidents => List.unmodifiable(_incidents);
  SensorDiagnostics get diagnostics => _diagnostics;

  bool get isLoadingData => _isLoadingData;
  bool get isSavingSettings => _isSavingSettings;
  bool get isRunningDiagnostic => _isRunningDiagnostic;
  String? get syncError => _syncError;

  int get totalIncidents => _incidents.length;

  int get triggeredCount => _incidents
      .where((item) => item.outcome == IncidentOutcome.alarmTriggered)
      .length;

  int get falseAlarmCount => _incidents
      .where((item) => item.outcome == IncidentOutcome.falseAlarmCancelled)
      .length;

  int get manualSosCount => _incidents
      .where((item) => item.outcome == IncidentOutcome.manualSos)
      .length;

  double get maxPeakAcceleration {
    if (_incidents.isEmpty) return 0.0;
    return _incidents
        .map((item) => item.peakAccelerationMs2)
        .reduce((a, b) => a > b ? a : b);
  }

  void selectTab(int index) {
    if (_selectedTabIndex == index) return;
    _selectedTabIndex = index;
    notifyListeners();
  }

  void updateGuardStatus(GuardStatus status) {
    if (_guardStatus == status) return;
    _guardStatus = status;
    notifyListeners();
  }

  void updateDiagnostics(SensorDiagnostics diagnostics) {
    _diagnostics = diagnostics;
    notifyListeners();
  }

  bool verifyPin(String inputPin) => inputPin.trim() == _settings.pinCode;

  Future<void> initialize() async {
    _isLoadingData = true;
    _syncError = null;
    notifyListeners();

    try {
      final fetchedProfiles = await _repository.fetchProfiles();
      if (fetchedProfiles.isNotEmpty) {
        _profiles = fetchedProfiles;
      }

      final fetchedSettings = await _repository.fetchSettings(
        profiles: _profiles,
      );
      final fetchedIncidents = await _repository.fetchIncidents();

      _settings = fetchedSettings;
      _incidents = fetchedIncidents;
    } catch (error) {
      _syncError = _formatError(
        'No se pudo sincronizar con Supabase. Se usan valores locales.',
        error,
      );
    } finally {
      _isLoadingData = false;
      notifyListeners();
    }
  }

  Future<void> refreshIncidents() async {
    _isLoadingData = true;
    _syncError = null;
    notifyListeners();

    try {
      _incidents = await _repository.fetchIncidents();
    } catch (error) {
      _syncError = _formatError('No se pudo actualizar el historial.', error);
    } finally {
      _isLoadingData = false;
      notifyListeners();
    }
  }

  Future<void> selectProfile(SensitivityProfile profile) async {
    final nextSettings = _settings.copyWith(
      profile: profile,
      jerkThresholdMs2: profile.jerkThresholdMs2,
      fusionWindowMs: profile.fusionWindowMs,
      graceSeconds: profile.graceSeconds,
      fallbackThresholdMs2: profile.fallbackThresholdMs2,
    );
    await updateSettings(nextSettings);
  }

  Future<void> updateSettings(AlertSettings nextSettings) async {
    final previous = _settings;
    _settings = nextSettings;
    _isSavingSettings = true;
    _syncError = null;
    notifyListeners();

    try {
      _settings = await _repository.saveSettings(
        nextSettings,
        profiles: _profiles,
      );
    } catch (error) {
      _settings = previous;
      _syncError = _formatError(
        'No se pudo guardar la configuración en Supabase.',
        error,
      );
      rethrow;
    } finally {
      _isSavingSettings = false;
      notifyListeners();
    }
  }

  Future<String?> changePin({
    required String currentPin,
    required String newPin,
    required String confirmPin,
  }) async {
    final cleanCurrent = currentPin.trim();
    final cleanNew = newPin.trim();
    final cleanConfirm = confirmPin.trim();

    if (!verifyPin(cleanCurrent)) {
      return 'El PIN actual no coincide.';
    }
    if (!RegExp(r'^\d{4}$').hasMatch(cleanNew)) {
      return 'El nuevo PIN debe tener exactamente 4 dígitos numéricos.';
    }
    if (cleanNew != cleanConfirm) {
      return 'La confirmación del nuevo PIN no coincide.';
    }
    if (cleanNew == cleanCurrent) {
      return 'El nuevo PIN debe ser diferente al actual.';
    }

    try {
      await updateSettings(_settings.copyWith(pinCode: cleanNew));
      return null;
    } catch (_) {
      return 'No se pudo actualizar el PIN en Supabase.';
    }
  }

  Future<void> resetDefaults() async {
    final defaultProfile = _profiles.firstWhere(
      (item) => item.code == SensitivityProfile.crowdedTransit.code,
      orElse: () => SensitivityProfile.crowdedTransit,
    );
    await updateSettings(
      AlertSettings.defaults.copyWith(
        profile: defaultProfile,
        pinCode: _settings.pinCode,
      ),
    );
  }

  Future<SecurityIncident> recordIncident(SecurityIncident incident) async {
    _syncError = null;
    try {
      final created = await _repository.createIncident(incident);
      _incidents = [created, ..._incidents];
      notifyListeners();
      return created;
    } catch (error) {
      final fallback = incident.copyWith(
        id: incident.id.isEmpty
            ? 'local_${DateTime.now().microsecondsSinceEpoch}'
            : incident.id,
      );
      _incidents = [fallback, ..._incidents];
      _syncError = _formatError(
        'Incidente guardado solo en memoria por fallo de red.',
        error,
      );
      notifyListeners();
      return fallback;
    }
  }

  Future<SecurityIncident> updateIncident(
    String incidentId, {
    IncidentOutcome? outcome,
    String? notes,
  }) async {
    _syncError = null;
    try {
      final updated = await _repository.updateIncident(
        incidentId,
        outcome: outcome,
        notes: notes,
      );
      _incidents = _incidents
          .map((item) => item.id == incidentId ? updated : item)
          .toList();
      notifyListeners();
      return updated;
    } catch (error) {
      _syncError = _formatError('No se pudo actualizar el incidente.', error);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteIncident(String incidentId) async {
    _syncError = null;
    try {
      if (!incidentId.startsWith('local_')) {
        await _repository.deleteIncident(incidentId);
      }
      _incidents = _incidents.where((item) => item.id != incidentId).toList();
      notifyListeners();
    } catch (error) {
      _syncError = _formatError('No se pudo eliminar el incidente.', error);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> clearIncidents() async {
    _syncError = null;
    try {
      await _repository.clearIncidents();
      _incidents = [];
      notifyListeners();
    } catch (error) {
      _syncError = _formatError('No se pudo limpiar el historial.', error);
      notifyListeners();
      rethrow;
    }
  }

  Future<String> runSirenTest() async {
    if (!_settings.sirenEnabled) {
      return 'La sirena está desactivada en configuración.';
    }
    final handler = onTestSiren;
    if (handler == null) {
      const message =
          'El módulo de audio aún no está vinculado desde Guardia Activa.';
      _diagnostics = _diagnostics.copyWith(
        audioReady: false,
        lastErrorMessage: message,
        checkedAt: DateTime.now(),
      );
      notifyListeners();
      return message;
    }
    try {
      final result = await handler();
      _diagnostics = _diagnostics.copyWith(
        audioReady: true,
        clearError: true,
        checkedAt: DateTime.now(),
      );
      notifyListeners();
      return result;
    } catch (error) {
      final message = 'Error al probar sirena: $error';
      _diagnostics = _diagnostics.copyWith(
        audioReady: false,
        lastErrorMessage: message,
        checkedAt: DateTime.now(),
      );
      notifyListeners();
      return message;
    }
  }

  Future<String> runFlashlightTest() async {
    if (!_settings.flashlightEnabled) {
      return 'El flash LED está desactivado en configuración.';
    }
    final handler = onTestFlashlight;
    if (handler == null) {
      const message =
          'El control de flash aún no está vinculado desde Guardia Activa.';
      _diagnostics = _diagnostics.copyWith(
        flashlightAvailable: false,
        lastErrorMessage: message,
        checkedAt: DateTime.now(),
      );
      notifyListeners();
      return message;
    }
    try {
      final result = await handler();
      _diagnostics = _diagnostics.copyWith(
        flashlightAvailable: true,
        clearError: true,
        checkedAt: DateTime.now(),
      );
      notifyListeners();
      return result;
    } catch (error) {
      final message = 'No se pudo activar el flash LED: $error';
      _diagnostics = _diagnostics.copyWith(
        flashlightAvailable: false,
        lastErrorMessage: message,
        checkedAt: DateTime.now(),
      );
      notifyListeners();
      return message;
    }
  }

  Future<SensorDiagnostics> runSensorDiagnostic() async {
    _isRunningDiagnostic = true;
    notifyListeners();

    try {
      final handler = onRunSensorDiagnostic;
      if (handler == null) {
        _diagnostics = _diagnostics.copyWith(
          usingFallbackMode: true,
          lastErrorMessage:
              'Sin controlador de sensores enlazado. Se requiere activar el módulo de Guardia Activa en dispositivo físico.',
          checkedAt: DateTime.now(),
        );
        return _diagnostics;
      }

      _diagnostics = await handler();
      return _diagnostics;
    } catch (error) {
      _diagnostics = _diagnostics.copyWith(
        lastErrorMessage: 'Fallo en diagnóstico de sensores: $error',
        checkedAt: DateTime.now(),
      );
      return _diagnostics;
    } finally {
      _isRunningDiagnostic = false;
      notifyListeners();
    }
  }

  String _formatError(String prefix, Object error) {
    final detail = error.toString().replaceFirst('Exception: ', '');
    return '$prefix ($detail)';
  }

  @override
  void dispose() {
    if (_ownsRepository) {
      _repository.dispose();
    }
    super.dispose();
  }
}

class GuardianScope extends InheritedNotifier<GuardianState> {
  const GuardianScope({
    super.key,
    required GuardianState notifier,
    required super.child,
  }) : super(notifier: notifier);

  static GuardianState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<GuardianScope>();
    assert(scope != null, 'GuardianScope no encontrado en el árbol de widgets');
    return scope!.notifier!;
  }
}
