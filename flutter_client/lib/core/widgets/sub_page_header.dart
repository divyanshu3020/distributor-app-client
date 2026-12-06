import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Standard white sub-page header used under the primary role AppBar (or pushed screens)
/// so title typography, height (52px), alignment, and bottom dividers stay identical everywhere.
class SubPageHeader extends StatelessWidget {
  final String title;
  final bool showBackButton;
  final List<Widget>? actions;
  final Widget? bottom;

  const SubPageHeader({
    super.key,
    required this.title,
    this.showBackButton = false,
    this.actions,
    this.bottom,
  });

  static const double titleBarHeight = 52.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: titleBarHeight,
            child: Padding(
              padding: EdgeInsets.only(
                left: showBackButton ? 4 : 16,
                right: 8,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (showBackButton) ...[
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: AppTheme.textMain),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 2),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textMain,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  if (actions != null) ...actions!,
                ],
              ),
            ),
          ),
          if (bottom != null) bottom!,
          const Divider(height: 1, color: AppTheme.borderSubtle),
        ],
      ),
    );
  }
}
