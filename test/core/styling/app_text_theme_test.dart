import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/styling/app_text.dart';

void main() {
  Widget wrapWithTheme(Brightness brightness, Widget child) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      builder: (_, __) => MaterialApp(
        theme: ThemeData(brightness: brightness),
        home: Scaffold(body: child),
      ),
    );
  }

  testWidgets('AppText defaults to readable light text in dark theme', (tester) async {
    await tester.pumpWidget(
      wrapWithTheme(
        Brightness.dark,
        Column(
          children: [
            AppText.h1('Title', fullWidth: false),
            AppText.x2('Subtitle', fullWidth: false),
          ],
        ),
      ),
    );

    final h1Text = tester.widget<Text>(find.text('Title'));
    final x2Text = tester.widget<Text>(find.text('Subtitle'));

    expect(h1Text.style?.color, Colors.white);
    expect(x2Text.style?.color, Colors.white70);
  });

  testWidgets('AppText preserves light theme defaults and explicit overrides', (tester) async {
    await tester.pumpWidget(
      wrapWithTheme(
        Brightness.light,
        Column(
          children: [
            AppText.h1('Light Title', fullWidth: false),
            AppText.x2('Custom', color: AppColors.primary, fullWidth: false),
          ],
        ),
      ),
    );

    final h1Text = tester.widget<Text>(find.text('Light Title'));
    final customText = tester.widget<Text>(find.text('Custom'));

    expect(h1Text.style?.color, AppColors.h1);
    expect(customText.style?.color, AppColors.primary);
  });
}
