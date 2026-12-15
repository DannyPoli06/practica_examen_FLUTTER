import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

class PocketDarkOverlay extends StatelessWidget {
  const PocketDarkOverlay({
    super.key,
    required this.profileName,
    required this.usingFallbackMode,
    required this.onUnlockRequested,
  });

  final String profileName;
  final bool usingFallbackMode;
  final VoidCallback onUnlockRequested;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.shield_rounded,
                  color: Color(0xFF334155),
                  size: 56,
                ),
                const SizedBox(height: AppSpacing.md),
                const Text(
                  'Modo Bolsillo Activo',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  usingFallbackMode
                      ? 'Perfil $profileName · Solo acelerómetro'
                      : 'Perfil $profileName · Sensores activos sin suspensión',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl * 1.5),
                GestureDetector(
                  key: const Key('pocket_dark_unlock_button'),
                  onLongPress: onUnlockRequested,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                      vertical: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                      border: Border.all(color: const Color(0xFF334155)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_open_rounded,
                          color: AppColors.textSecondary,
                          size: 18,
                        ),
                        SizedBox(width: AppSpacing.sm),
                        Text(
                          'Mantén presionado para ingresar PIN',
                          style: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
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
