import 'package:flutter/material.dart';
import 'package:hai_app/core/styling/app_text_styles.dart';

class AppText {
  static Widget _themedText({
    required String text,
    required TextStyle Function({Color? color}) styleBuilder,
    required Color darkDefault,
    Color? color,
    FontWeight? fontWeight,
    TextAlign? textAlign,
    bool fullWidth = true,
  }) =>
      SizedBox(
        width: fullWidth ? double.infinity : null,
        child: Builder(
          builder: (context) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final resolvedColor = color ?? (isDark ? darkDefault : null);
            return Text(
              text,
              textAlign: textAlign ?? TextAlign.start,
              style: styleBuilder(color: resolvedColor).copyWith(
                fontWeight: fontWeight,
              ),
            );
          },
        ),
      );

  /// 🟩 H1 text widget
  static Widget h1(
    String text, {
    Color? color,
    FontWeight? fontWeight,
    TextAlign? textAlign,
    bool fullWidth = true,
  }) =>
      _themedText(
        text: text,
        styleBuilder: AppTextStyles.h1,
        darkDefault: Colors.white,
        color: color,
        fontWeight: fontWeight,
        textAlign: textAlign,
        fullWidth: fullWidth,
      );

  /// 🟩 H2 text widget
  static Widget h2(
    String text, {
    Color? color,
    FontWeight? fontWeight,
    TextAlign? textAlign,
    bool fullWidth = true,
  }) =>
      _themedText(
        text: text,
        styleBuilder: AppTextStyles.h2,
        darkDefault: Colors.white,
        color: color,
        fontWeight: fontWeight,
        textAlign: textAlign,
        fullWidth: fullWidth,
      );

  /// 🟩 X1 text widget
  static Widget x1(
    String text, {
    Color? color,
    FontWeight? fontWeight,
    TextAlign? textAlign,
    bool fullWidth = true,
  }) =>
      _themedText(
        text: text,
        styleBuilder: AppTextStyles.x1,
        darkDefault: Colors.white,
        color: color,
        fontWeight: fontWeight,
        textAlign: textAlign,
        fullWidth: fullWidth,
      );

  /// 🟩 X2 text widget
  static Widget x2(
    String text, {
    Color? color,
    FontWeight? fontWeight,
    TextAlign? textAlign,
    bool fullWidth = true,
  }) =>
      _themedText(
        text: text,
        styleBuilder: AppTextStyles.x2,
        darkDefault: Colors.white70,
        color: color,
        fontWeight: fontWeight,
        textAlign: textAlign,
        fullWidth: fullWidth,
      );

  /// 🟩 X3 text widget
  static Widget x3(
    String text, {
    Color? color,
    FontWeight? fontWeight,
    TextAlign? textAlign,
    bool fullWidth = true,
  }) =>
      _themedText(
        text: text,
        styleBuilder: AppTextStyles.x3,
        darkDefault: Colors.white70,
        color: color,
        fontWeight: fontWeight,
        textAlign: textAlign,
        fullWidth: fullWidth,
      );
}
