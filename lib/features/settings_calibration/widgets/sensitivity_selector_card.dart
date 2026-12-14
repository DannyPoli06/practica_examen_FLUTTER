import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/models/alert_settings.dart';
import '../../../../shared/models/sensitivity_profile.dart';

class SensitivitySelectorCard extends StatelessWidget {
  const SensitivitySelectorCard({
    super.key,
    required this.profiles,
    required this.settings,
    required this.onSelectProfile,
    required this.onChangeJerkThreshold,
    required this.onChangeFusionWindow,
    required this.onChangeGraceSeconds,
    required this.onChangeFallbackThreshold,
  });

  final List<SensitivityProfile> profiles;
  final AlertSettings settings;
  final ValueChanged<SensitivityProfile> onSelectProfile;
  final ValueChanged<double> onChangeJerkThreshold;
  final ValueChanged<int> onChangeFusionWindow;
  final ValueChanged<int> onChangeGraceSeconds;
  final ValueChanged<double> onChangeFallbackThreshold;

  IconData _iconForProfile(String code) {
    switch (code) {
      case 'crowded_transit':
        return Icons.directions_bus_rounded;
      case 'normal_walk':
        return Icons.directions_walk_rounded;
      case 'backpack':
        return Icons.backpack_outlined;
      default:
        return Icons.tune_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Perfil de sensibilidad',
              subtitle:
                  'Selecciona un escenario o ajusta manualmente los umbrales de detección.',
            ),
            const SizedBox(height: AppSpacing.md),
            for (final profile in profiles) ...[
              _ProfileOptionTile(
                profile: profile,
                icon: _iconForProfile(profile.code),
                selected: settings.profile.code == profile.code,
                onTap: () => onSelectProfile(profile),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            const Divider(height: 24),
            _SliderParameter(
              label: 'Umbral de tirón brusco',
              valueText: '${settings.jerkThresholdMs2.toStringAsFixed(1)} m/s²',
              value: settings.jerkThresholdMs2.clamp(8.0, 25.0),
              min: 8.0,
              max: 25.0,
              divisions: 34,
              onChanged: onChangeJerkThreshold,
            ),
            _SliderParameter(
              label: 'Ventana de fusión temporal',
              valueText: '${settings.fusionWindowMs} ms',
              value: settings.fusionWindowMs.toDouble().clamp(800.0, 2500.0),
              min: 800.0,
              max: 2500.0,
              divisions: 17,
              onChanged: (value) => onChangeFusionWindow(value.round()),
            ),
            _SliderParameter(
              label: 'Tiempo de gracia para PIN',
              valueText: '${settings.graceSeconds} s',
              value: settings.graceSeconds.toDouble().clamp(2.0, 10.0),
              min: 2.0,
              max: 10.0,
              divisions: 8,
              onChanged: (value) => onChangeGraceSeconds(value.round()),
            ),
            _SliderParameter(
              label: 'Umbral fallback (sin proximidad)',
              valueText:
                  '${settings.fallbackThresholdMs2.toStringAsFixed(1)} m/s²',
              value: settings.fallbackThresholdMs2.clamp(14.0, 28.0),
              min: 14.0,
              max: 28.0,
              divisions: 28,
              onChanged: onChangeFallbackThreshold,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileOptionTile extends StatelessWidget {
  const _ProfileOptionTile({
    required this.profile,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final SensitivityProfile profile;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.background,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: selected ? AppColors.primary : AppColors.navy,
              size: 22,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.name,
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    profile.description,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '${profile.jerkThresholdMs2.toStringAsFixed(1)} m/s²',
              style: TextStyle(
                color: selected ? AppColors.primary : AppColors.navy,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderParameter extends StatelessWidget {
  const _SliderParameter({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              valueText,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
