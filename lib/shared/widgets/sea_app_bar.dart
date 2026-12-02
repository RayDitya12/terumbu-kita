import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Pita header gradien tipis (deep ocean → teal) untuk layar non-Home.
/// Home tetap imersif tanpa pita (unit tema, spec.md §9).
class SeaAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SeaAppBar({super.key, required this.title, this.actions});

  /// R-04 (spec §14): satu nilai jarak atas untuk semua layar sekunder,
  /// dipakai padding terluar body agar tidak ada layar yang menempel atau
  /// terlalu longgar di bawah pita header.
  static const double contentTopPadding = 16;

  final String title;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      flexibleSpace: Container(
        decoration: const BoxDecoration(gradient: seaHeaderGradient),
      ),
      backgroundColor: Colors.transparent,
      foregroundColor: AppColors.foam,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      title: Text(title),
      actions: actions,
    );
  }
}
