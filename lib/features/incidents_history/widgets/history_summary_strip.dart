import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

class HistorySummaryStrip extends StatelessWidget {
  const HistorySummaryStrip({
    super.key,
    required this.totalCount,
    required this.triggeredCount,
    required this.falseAlarmCount,
    required this.maxPeakMs2,
  });

  final int totalCount;
  final int triggeredCount;
  final int falseAlarmCount;
  final double maxPeakMs2;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MetricTile(
            label: 'Total',
            value: '$totalCount',
            accent: AppColors.primary,
            background: AppColors.primarySoft,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _MetricTile(
            label: 'Alertas',
            value: '$triggeredCount',
            accent: AppColors.error,
            background: AppColors.errorSoft,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _MetricTile(
            label: 'Falsas',
            value: '$falseAlarmCount',
            accent: AppColors.success,
            background: AppColors.successSoft,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _MetricTile(
            label: 'Pico máx.',
            value: maxPeakMs2.toStringAsFixed(1),
            unit: 'm/s²',
            accent: AppColors.warning,
            background: AppColors.warningSoft,
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.accent,
    required this.background,
    this.unit,
  });

  final String label;
  final String value;
  final String? unit;
  final Color accent;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: accent,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (unit != null)
            Text(
              unit!,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }
}
