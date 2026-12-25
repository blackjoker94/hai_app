import 'package:flutter/material.dart';
import 'package:hai_app/core/l10n/app_strings.dart';

class VerifiedBadge extends StatelessWidget {
  final bool showLabel;
  final double size;

  const VerifiedBadge({
    super.key,
    this.showLabel = false,
    this.size = 18,
  });

  static const Color _badgeColor = Color(0xFF1D9BF0);

  @override
  Widget build(BuildContext context) {
    final label = AppStrings.of(context).verifiedCitizen;
    final icon = Icon(
      Icons.verified_rounded,
      color: _badgeColor,
      size: size,
    );

    if (!showLabel) {
      return Tooltip(
        message: label,
        child: icon,
      );
    }

    return Tooltip(
      message: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: _badgeColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: _badgeColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
