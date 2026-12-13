import 'package:material_ui/material_ui.dart';

import 'app/app_shell.dart';
import 'core/theme/app_theme.dart';
import 'shared/state/vinylpro_scope.dart';

void main() {
  runApp(const VinylProApp());
}

class VinylProApp extends StatefulWidget {
  const VinylProApp({super.key});

  @override
  State<VinylProApp> createState() => _VinylProAppState();
}

class _VinylProAppState extends State<VinylProApp> {
  final VinylProState _state = VinylProState();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VinylProScope(
      notifier: _state,
      child: MaterialApp(
        title: 'VINYLPRO',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const AppShell(),
      ),
    );
  }
}
