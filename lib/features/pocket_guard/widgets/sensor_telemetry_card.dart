import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../shared/models/alert_settings.dart';
import '../services/sensor_fusion_service.dart';

class SensorTelemetryCard extends StatelessWidget {
  const SensorTelemetryCard({
    super.key,
    required this.reading,
    required this.settings,
    required this.activeThresholdMs2,
  });

  final SensorReading reading;
  final AlertSettings settings;
  final double activeThresholdMs2;

  @override
  Widget build(BuildContext context) {
    final ratio = activeThresholdMs2 > 0
        ? (reading.netAccelerationMs2 / activeThresholdMs2).clamp(0.0, 1.0)
        : 0.0;
    final barColor = ratio >= 0.95
        ? AppColors.error
        : ratio >= 0.65
        ? AppColors.warning
        : AppColors.primary;

    final proximityBadge = reading.usingFallbackMode
        ? const StatusBadge(
            label: 'Solo acelerómetro',
            type: StatusBadgeType.warning,
          )
        : reading.isProximityNear
        ? const StatusBadge(
            label: 'Cubierto (bolsillo)',
            type: StatusBadgeType.success,
          )
        : const StatusBadge(
            label: 'Descubierto',
            type: StatusBadgeType.warning,
          );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.sensors_rounded,
                color: AppColors.primarySoft,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              const Text(
                'Telemetría en vivo',
                style: TextStyle(
                  color: AppColors.surface,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              proximityBadge,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Aceleración neta',
                  value: '${reading.netAccelerationMs2.toStringAsFixed(2)} m/s²',
                  icon: Icons.speed_rounded,
                  valueColor: barColor == AppColors.primary
                      ? AppColors.surface
                      : barColor,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MetricTile(
                  label: 'Umbral activo',
                  value: '${activeThresholdMs2.toStringAsFixed(1)} m/s²',
                  icon: Icons.bolt_rounded,
                  valueColor: AppColors.primarySoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: const Color(0xFF0F172A),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              _MetaChip(label: 'Perfil: ${settings.profile.name}'),
              _MetaChip(label: 'Ventana: ${settings.fusionWindowMs} ms'),
              _MetaChip(label: 'Gracia: ${settings.graceSeconds} s'),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.valueColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: const Color(0xFF94A3B8)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFCBD5E1),
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
