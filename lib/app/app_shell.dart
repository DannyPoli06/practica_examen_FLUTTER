import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../features/ar_measurement/presentation/pages/ar_measurement_page.dart';
import '../features/projects_history/presentation/pages/projects_history_page.dart';
import '../features/quoter/presentation/pages/quoter_page.dart';
import '../shared/state/vinylpro_scope.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  static const List<Widget> _pages = [
    ArMeasurementPage(),
    QuoterPage(),
    ProjectsHistoryPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final state = VinylProScope.of(context);
    final currentIndex = state.selectedTabIndex;

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(
            top: BorderSide(color: AppColors.border),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                _NavTabItem(
                  icon: Icons.straighten_rounded,
                  label: 'Medición',
                  selected: currentIndex == 0,
                  onTap: () => state.selectTab(0),
                ),
                const SizedBox(width: AppSpacing.sm),
                _NavTabItem(
                  icon: Icons.calculate_outlined,
                  label: 'Cotizador',
                  selected: currentIndex == 1,
                  onTap: () => state.selectTab(1),
                ),
                const SizedBox(width: AppSpacing.sm),
                _NavTabItem(
                  icon: Icons.history_rounded,
                  label: 'Historial',
                  selected: currentIndex == 2,
                  onTap: () => state.selectTab(2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
