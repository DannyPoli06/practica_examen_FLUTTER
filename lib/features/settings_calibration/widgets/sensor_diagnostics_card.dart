import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../shared/models/sensor_diagnostics.dart';

class SensorDiagnosticsCard extends StatelessWidget {
  const SensorDiagnosticsCard({
    super.key,
    required this.diagnostics,
    required this.isRunningDiagnostic,
    required this.onRunDiagnostic,
    required this.onTestSiren,
    required this.onTestFlashlight,
  });

  final SensorDiagnostics diagnostics;
  final bool isRunningDiagnostic;
  final VoidCallback onRunDiagnostic;
  final VoidCallback onTestSiren;
  final VoidCallback onTestFlashlight;

  @override
  Widget build(BuildContext context) {
    final badge = diagnostics.usingFallbackMode
        ? const StatusBadge(
            label: 'Fallback activo',
            type: StatusBadgeType.warning,
            icon: Icons.warning_amber_rounded,
          )
        : diagnostics.accelerometerAvailable && diagnostics.proximityAvailable
            ? const StatusBadge(
                label: 'Sensores listos',
                type: StatusBadgeType.success,
                icon: Icons.check_circle_outline_rounded,
              )
            : const StatusBadge(
                label: 'Sin verificar',
                type: StatusBadgeType.info,
                icon: Icons.sensors_rounded,
              );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Diagnóstico de sensores y actuadores',
              subtitle:
                  'Valida acelerómetro, proximidad, audio y flash en el dispositivo.',
              trailing: badge,
            ),
            const SizedBox(height: AppSpacing.md),
            if (diagnostics.lastErrorMessage != null &&
                diagnostics.lastErrorMessage!.trim().isNotEmpty) ...[
              ErrorBanner(
                message: diagnostics.lastErrorMessage!,
                isWarning: diagnostics.usingFallbackMode,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.sm),
            KeyValueRow(
              label: 'Acelerómetro (filtro EMA)',
              value: diagnostics.accelerometerAvailable
                  ? 'Operativo (${diagnostics.currentAccelerationMs2.toStringAsFixed(1)} m/s²)'
                  : 'Pendiente / No disponible',
              valueColor: diagnostics.accelerometerAvailable
                  ? AppColors.success
                  : AppColors.textSecondary,
            ),
            KeyValueRow(
              label: 'Sensor de proximidad',
              value: diagnostics.proximityAvailable
                  ? (diagnostics.isProximityNear ? 'Cubierto' : 'Descubierto')
                  : (diagnostics.usingFallbackMode
                        ? 'Modo solo acelerómetro'
                        : 'Pendiente / No disponible'),
              valueColor: diagnostics.proximityAvailable
                  ? AppColors.success
                  : (diagnostics.usingFallbackMode
                        ? AppColors.warning
                        : AppColors.textSecondary),
            ),
            KeyValueRow(
              label: 'Flash LED',
              value: diagnostics.flashlightAvailable
                  ? 'Disponible'
                  : 'No verificado',
            ),
            KeyValueRow(
              label: 'Canal de sirena',
              value: diagnostics.audioReady ? 'Listo' : 'No verificado',
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isRunningDiagnostic ? null : onRunDiagnostic,
                icon: isRunningDiagnostic
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.surface,
                        ),
                      )
                    : const Icon(Icons.health_and_safety_outlined),
                label: Text(
                  isRunningDiagnostic
                      ? 'Diagnosticando...'
                      : 'Ejecutar diagnóstico de sensores',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onTestSiren,
                    icon: const Icon(Icons.volume_up_outlined, size: 18),
                    label: const Text('Probar sirena'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onTestFlashlight,
                    icon: const Icon(Icons.flashlight_on_outlined, size: 18),
                    label: const Text('Probar flash'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
