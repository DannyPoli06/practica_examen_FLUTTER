import 'package:material_ui/material_ui.dart';

import '../models/measurement_result.dart';

class VinylProState extends ChangeNotifier {
  int _selectedTabIndex = 0;
  MeasurementResult? _latestMeasurement;

  int get selectedTabIndex => _selectedTabIndex;
  MeasurementResult? get latestMeasurement => _latestMeasurement;

  void selectTab(int index) {
    if (index == _selectedTabIndex) return;
    _selectedTabIndex = index;
    notifyListeners();
  }

  void setMeasurement(MeasurementResult result, {bool openQuoter = false}) {
    _latestMeasurement = result;
    if (openQuoter) {
      _selectedTabIndex = 1;
    }
    notifyListeners();
  }

  void clearMeasurement() {
    _latestMeasurement = null;
    notifyListeners();
  }
}

class VinylProScope extends InheritedNotifier<VinylProState> {
  const VinylProScope({
    super.key,
    required VinylProState notifier,
    required super.child,
  }) : super(notifier: notifier);

  static VinylProState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<VinylProScope>();
    assert(scope != null, 'VinylProScope no encontrado en el árbol de widgets');
    return scope!.notifier!;
  }
}
