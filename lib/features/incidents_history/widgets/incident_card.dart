import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../shared/models/guard_status.dart';
import '../../../../shared/models/security_incident.dart';

class IncidentCard extends StatelessWidget {
  const IncidentCard({
    super.key,
    required this.incident,
    required this.onTap,
  });

  final SecurityIncident incident;
  final VoidCallback onTap;

  Color get _iconColor {
    switch (incident.outcome) {
      case IncidentOutcome.alarmTriggered:
        return AppColors.error;
      case IncidentOutcome.falseAlarmCancelled:
        return AppColors.success;
      case IncidentOutcome.manualSos:
        return AppColors.warning;
    }
  }

  Color get _iconBg {
    switch (incident.outcome) {
      case IncidentOutcome.alarmTriggered:
        return AppColors.errorSoft;
      case IncidentOutcome.falseAlarmCancelled:
        return AppColors.successSoft;
      case IncidentOutcome.manualSos:
        return AppColors.warningSoft;
    }
  }

  IconData get _iconData {
    switch (incident.outcome) {
      case IncidentOutcome.alarmTriggered:
        return Icons.notifications_active_rounded;
      case IncidentOutcome.falseAlarmCancelled:
        return Icons.verified_user_outlined;
      case IncidentOutcome.manualSos:
        return Icons.sos_rounded;
    }
  }

  static String formatDateTime(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$day/$month/${dateTime.year} · $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final hasNotes = incident.notes != null && incident.notes!.trim().isNotEmpty;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _iconBg,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Icon(_iconData, color: _iconColor, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            incident.displayProfileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.navy,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        StatusBadge.fromIncidentOutcome(incident.outcome),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatDateTime(incident.occurredAt),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _MetaChip(
                          icon: Icons.speed_rounded,
                          label:
                              '${incident.peakAccelerationMs2.toStringAsFixed(1)} m/s²',
                        ),
                        _MetaChip(
                          icon: Icons.sensors_rounded,
                          label: incident.detectionMode.label,
                        ),
                        if (incident.deviceLabel != null &&
                            incident.deviceLabel!.trim().isNotEmpty)
                          _MetaChip(
                            icon: Icons.smartphone_rounded,
                            label: incident.deviceLabel!.trim(),
                          ),
                      ],
                    ),
                    if (hasNotes) ...[
                      const SizedBox(height: 8),
                      Text(
                        incident.notes!.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
