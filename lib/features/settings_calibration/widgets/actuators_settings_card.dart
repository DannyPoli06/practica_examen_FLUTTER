import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/models/alert_settings.dart';

class ActuatorsSettingsCard extends StatelessWidget {
  const ActuatorsSettingsCard({
    super.key,
    required this.settings,
    required this.onToggleSiren,
    required this.onToggleFlashlight,
    required this.onToggleVibration,
    required this.onToggleDarkPocketScreen,
  });

  final AlertSettings settings;
  final ValueChanged<bool> onToggleSiren;
  final ValueChanged<bool> onToggleFlashlight;
  final ValueChanged<bool> onToggleVibration;
  final ValueChanged<bool> onToggleDarkPocketScreen;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Actuadores y protección en bolsillo',
              subtitle:
                  'Define qué respuestas se activan al dispararse la alerta.',
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(
                Icons.volume_up_rounded,
                color: AppColors.primary,
              ),
              title: const Text(
                'Sirena por canal de alarma',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Suena incluso si el volumen multimedia está silenciado.',
                style: TextStyle(fontSize: 12),
              ),
              value: settings.sirenEnabled,
              onChanged: onToggleSiren,
            ),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(
                Icons.flashlight_on_rounded,
                color: AppColors.warning,
              ),
              title: const Text(
                'Parpadeo del flash LED',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Emite destellos cada 300 ms para ubicar el dispositivo.',
                style: TextStyle(fontSize: 12),
              ),
              value: settings.flashlightEnabled,
              onChanged: onToggleFlashlight,
            ),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(
                Icons.vibration_rounded,
                color: AppColors.navy,
              ),
              title: const Text(
                'Vibración en pre-alerta',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Avisa suavemente durante la cuenta regresiva del PIN.',
                style: TextStyle(fontSize: 12),
              ),
              value: settings.vibrationEnabled,
              onChanged: onToggleVibration,
            ),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(
                Icons.dark_mode_outlined,
                color: AppColors.navy,
              ),
              title: const Text(
                'Pantalla oscura anti-toques',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Mantiene la app activa en el bolsillo evitando pulsaciones accidentales.',
                style: TextStyle(fontSize: 12),
              ),
              value: settings.darkPocketScreenEnabled,
              onChanged: onToggleDarkPocketScreen,
            ),
          ],
        ),
      ),
    );
  }
}
