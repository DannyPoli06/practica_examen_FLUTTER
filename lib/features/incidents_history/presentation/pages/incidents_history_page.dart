import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/guardian_app_bar.dart';
import '../../../../core/widgets/status_badge.dart';

class IncidentsHistoryPage extends StatelessWidget {
  const IncidentsHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GuardianAppBar(
        title: 'Historial',
        trailing: StatusBadge(
          label: 'Base',
          type: StatusBadgeType.info,
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 48,
                    color: AppColors.primary,
                  ),
                  SizedBox(height: AppSpacing.md),
                  Text(
                    'Historial de Incidentes',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: AppSpacing.sm),
                  Text(
                    'Registro de alertas disparadas, falsas alarmas desactivadas con PIN, fuerza del tirón detectado y respaldo en Supabase.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
