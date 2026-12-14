import 'package:material_ui/material_ui.dart';

import 'app/app_shell.dart';
import 'core/theme/app_theme.dart';
import 'shared/data/guardian_repository.dart';
import 'shared/state/guardian_scope.dart';

void main() {
  runApp(const GuardianPocketApp());
}

class GuardianPocketApp extends StatefulWidget {
  const GuardianPocketApp({
    super.key,
    this.repository,
    this.autoLoad = true,
  });

  final GuardianRepository? repository;
  final bool autoLoad;

  @override
  State<GuardianPocketApp> createState() => _GuardianPocketAppState();
}

class _GuardianPocketAppState extends State<GuardianPocketApp> {
  late final GuardianState _state;

  @override
  void initState() {
    super.initState();
    _state = GuardianState(
      repository: widget.repository,
      autoLoad: widget.autoLoad,
    );
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GuardianScope(
      notifier: _state,
      child: MaterialApp(
        title: 'GuardianPocket',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const AppShell(),
      ),
    );
  }
}
