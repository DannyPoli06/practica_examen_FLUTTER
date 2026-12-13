import 'package:material_ui/material_ui.dart';

import '../models/alert_settings.dart';
import '../models/guard_status.dart';
import '../models/security_incident.dart';
import '../models/sensitivity_profile.dart';
import '../models/sensor_diagnostics.dart';

class GuardianState extends ChangeNotifier {
  int _selectedTabIndex = 0;
  GuardStatus _guardStatus = GuardStatus.disarmed;
  AlertSettings _settings = AlertSettings.defaults;
  List<SensitivityProfile> _profiles = SensitivityProfile.defaults;
  List<SecurityIncident> _incidents = [];
  SensorDiagnostics _diagnostics = SensorDiagnostics.initial;

  Future<String> Function()? onTestSiren;
  Future<String> Function()? onTestFlashlight;
  Future<SensorDiagnostics> Function()? onRunSensorDiagnostic;

  int get selectedTabIndex => _selectedTabIndex;
  GuardStatus get guardStatus => _guardStatus;
  AlertSettings get settings => _settings;
  List<SensitivityProfile> get profiles => List.unmodifiable(_profiles);
  List<SecurityIncident> get incidents => List.unmodifiable(_incidents);
  SensorDiagnostics get diagnostics => _diagnostics;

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

  Future<void> updateSettings(AlertSettings nextSettings) async {
    _settings = nextSettings;
    notifyListeners();
  }

  Future<void> recordIncident(SecurityIncident incident) async {
    final saved = incident.id.isEmpty
        ? incident.copyWith(
            id: 'local_${DateTime.now().microsecondsSinceEpoch}',
          )
        : incident;
    _incidents = [saved, ..._incidents];
    notifyListeners();
  }

  void setProfiles(List<SensitivityProfile> profiles) {
    if (profiles.isEmpty) return;
    _profiles = profiles;
    notifyListeners();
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
