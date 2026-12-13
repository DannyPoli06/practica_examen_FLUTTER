import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/vinylpro_app_bar.dart';

class QuoterPage extends StatelessWidget {
  const QuoterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const VinylProAppBar(
        title: 'Cotizador',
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    Icons.calculate_outlined,
                    size: 48,
                    color: AppColors.primary,
                  ),
                  SizedBox(height: AppSpacing.md),
                  Text(
                    'Cotizador Técnico de Viniles',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: AppSpacing.sm),
                  Text(
                    'Resumen de dimensiones, selección de materiales, ancho de rollo, desperdicio y cálculo de costo total estimado.',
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
