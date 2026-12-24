import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hai_app/core/styling/app_colors.dart';

class UserAvatar extends StatelessWidget {
  final String? photoUrl;
  final double radius;
  final Color? backgroundColor;
  final Color? iconColor;

  const UserAvatar({
    super.key,
    required this.photoUrl,
    this.radius = 30,
    this.backgroundColor,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = photoUrl?.trim() ?? '';
    final hasPhoto = trimmed.isNotEmpty &&
        (trimmed.startsWith('http://') || trimmed.startsWith('https://'));

    if (!hasPhoto) {
      return _placeholder();
    }

    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: trimmed,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        placeholder: (_, __) => _placeholder(),
        errorWidget: (_, __, ___) => _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor ?? AppColors.primary.withValues(alpha: 0.12),
      ),
      child: Icon(
        Icons.person_rounded,
        size: radius * 1.1,
        color: iconColor ?? AppColors.primary,
      ),
    );
  }
}
