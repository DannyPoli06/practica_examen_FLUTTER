import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class VinylProAppBar extends StatelessWidget implements PreferredSizeWidget {
  const VinylProAppBar({
    super.key,
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.navy,
      foregroundColor: AppColors.surface,
      title: Text(title),
      actions: trailing != null
          ? [
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.lg),
                child: Center(child: trailing),
              ),
            ]
          : null,
    );
  }
}
