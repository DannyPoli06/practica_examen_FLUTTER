import 'package:material_ui/material_ui.dart';

import '../../shared/models/guard_status.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum StatusBadgeType { success, info, warning, error }

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.type,
    this.icon,
  });

  factory StatusBadge.fromGuardStatus(GuardStatus status) {
    switch (status) {
      case GuardStatus.disarmed:
        return StatusBadge(
          label: status.label,
          type: StatusBadgeType.info,
          icon: Icons.shield_outlined,
        );
      case GuardStatus.arming:
        return StatusBadge(
          label: status.label,
          type: StatusBadgeType.warning,
          icon: Icons.hourglass_top_rounded,
        );
      case GuardStatus.armed:
        return StatusBadge(
          label: status.label,
          type: StatusBadgeType.success,
          icon: Icons.verified_user_rounded,
        );
      case GuardStatus.preAlarm:
        return StatusBadge(
          label: status.label,
          type: StatusBadgeType.warning,
          icon: Icons.timer_outlined,
        );
      case GuardStatus.triggered:
        return StatusBadge(
          label: status.label,
          type: StatusBadgeType.error,
          icon: Icons.notifications_active_rounded,
        );
    }
  }

  factory StatusBadge.fromIncidentOutcome(IncidentOutcome outcome) {
    switch (outcome) {
      case IncidentOutcome.alarmTriggered:
        return StatusBadge(
          label: outcome.label,
          type: StatusBadgeType.error,
          icon: Icons.warning_rounded,
        );
      case IncidentOutcome.falseAlarmCancelled:
        return StatusBadge(
          label: outcome.label,
          type: StatusBadgeType.success,
          icon: Icons.check_circle_outline_rounded,
        );
      case IncidentOutcome.manualSos:
        return StatusBadge(
          label: outcome.label,
          type: StatusBadgeType.warning,
          icon: Icons.sos_rounded,
        );
    }
  }

  final String label;
  final StatusBadgeType type;
  final IconData? icon;

  Color get _backgroundColor {
    switch (type) {
      case StatusBadgeType.success:
        return AppColors.successSoft;
      case StatusBadgeType.info:
        return AppColors.primarySoft;
      case StatusBadgeType.warning:
        return AppColors.warningSoft;
      case StatusBadgeType.error:
        return AppColors.errorSoft;
    }
  }

  Color get _textColor {
    switch (type) {
      case StatusBadgeType.success:
        return AppColors.success;
      case StatusBadgeType.info:
        return AppColors.primary;
      case StatusBadgeType.warning:
        return AppColors.warning;
      case StatusBadgeType.error:
        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: _textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: _textColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
