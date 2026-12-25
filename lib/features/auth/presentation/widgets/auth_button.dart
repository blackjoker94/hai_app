import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/styling/app_text_styles.dart';

class AuthButton extends StatelessWidget {
  final String text;
  final String? svgAsset;
  final VoidCallback? onTap;
  final Color? btnColor;
  final Color? textColor;

  const AuthButton({
    super.key,
    required this.text,
    this.svgAsset,
    required this.onTap,
    this.btnColor = const Color(0xFFE4E4E4),
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveBtnColor = (btnColor == AppColors.card && isDark)
        ? Theme.of(context).cardColor
        : (btnColor ?? const Color(0xFFE4E4E4));
    final isDarkBtn = effectiveBtnColor == AppColors.primary ||
        ThemeData.estimateBrightnessForColor(effectiveBtnColor) ==
            Brightness.dark;
    final effectiveTextColor =
        textColor ?? (isDarkBtn ? Colors.white : AppColors.x2);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 343.w,
        height: 52.h,
        decoration: BoxDecoration(
          color: effectiveBtnColor,
          borderRadius: BorderRadius.circular(12.r),

          border: Border.all(
            color: isDark
                ? Theme.of(context).dividerColor.withValues(alpha: 0.2)
                : Colors.grey.shade300,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              spreadRadius: 0,
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (svgAsset != null) ...[
              SvgPicture.asset(svgAsset!, width: 24.w, height: 24.h),
              SizedBox(width: 8.w),
            ],
            Text(
              text,
              style: AppTextStyles.x2(
                color: effectiveTextColor,
              ).copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
