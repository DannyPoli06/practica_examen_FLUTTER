import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/guardian_app_bar.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../shared/state/guardian_scope.dart';

class PocketGuardPage extends StatelessWidget {
  const PocketGuardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = GuardianScope.of(context);

    return Scaffold(
      backgroundColor: AppColors.navy,
      appBar: GuardianAppBar(
        title: 'Guardia Activa',
        trailing: StatusBadge(
          label: state.guardStatus.label,
          type: StatusBadgeType.info,
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.shield_outlined,
                  size: 48,
                  color: AppColors.primary,
                ),
                SizedBox(height: AppSpacing.md),
                Text(
                  'Monitor de Guardia Anti-Carterista',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.surface,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: AppSpacing.sm),
                Text(
                  'Activación de Modo Bolsillo, lectura en vivo del sensor de proximidad y acelerómetro, cuenta regresiva PIN, sirena y flash LED.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
