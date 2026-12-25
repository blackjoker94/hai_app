import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/app_router.dart';
import 'package:hai_app/core/helpers/route_names.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/widgets/verified_badge.dart';
import 'package:hai_app/features/auth/presentation/widgets/app_textfield.dart';
import 'package:hai_app/features/auth/presentation/widgets/auth_button.dart';
import 'package:hai_app/features/home/data/models/report_model.dart';

void main() {
  group('AppRouter', () {
    final router = AppRouter();

    test('returns MaterialPageRoute for known routes', () {
      for (final routeName in [
        RouteNames.splash,
        RouteNames.welcomeBoard,
        RouteNames.login,
        RouteNames.signup,
        RouteNames.idCard,
        RouteNames.homeRoot,
        RouteNames.notifications,
        RouteNames.myReports,
        RouteNames.leaderboard,
        RouteNames.coupons,
        RouteNames.posts,
        RouteNames.issueMap,
      ]) {
        final route = router.generateRoute(RouteSettings(name: routeName));
        expect(route, isA<MaterialPageRoute<dynamic>>(), reason: routeName);
      }
    });

    test('returns ReportDetailsScreen route when valid Report argument passed', () {
      const report = Report(
        id: 'rep_1',
        rawTitle: 'trash',
        imageUrl: 'https://example.com/a.jpg',
        status: 'قيد المراجعه',
        createdAt: '2026-09-01T12:00:00Z',
      );
      final route = router.generateRoute(
        const RouteSettings(
          name: RouteNames.reportDetails,
          arguments: report,
        ),
      );
      expect(route, isA<MaterialPageRoute<dynamic>>());
    });

    test('handles chat route with valid map arguments without throwing', () {
      final route = router.generateRoute(
        const RouteSettings(
          name: RouteNames.chat,
          arguments: {'reportLabel': 'قمامة'},
        ),
      );
      expect(route, isA<MaterialPageRoute<dynamic>>());
    });

    test('handles chat route with invalid non-map arguments without throwing TypeError', () {
      final route = router.generateRoute(
        const RouteSettings(
          name: RouteNames.chat,
          arguments: 'unexpected_string_arg',
        ),
      );
      expect(route, isA<MaterialPageRoute<dynamic>>());
    });

    testWidgets('returns 404 page for unknown routes', (tester) async {
      final route = router.generateRoute(
        const RouteSettings(name: '/does-not-exist'),
      ) as MaterialPageRoute<dynamic>;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(builder: (context) => route.builder(context)),
        ),
      );

      expect(find.text('404 - Page not found'), findsOneWidget);
    });

    test('returns SelfieScreen route when File argument passed', () {
      final route = router.generateRoute(
        RouteSettings(
          name: RouteNames.selfie,
          arguments: File('id_card.jpg'),
        ),
      );
      expect(route, isA<MaterialPageRoute<dynamic>>());
    });

    testWidgets('returns 404 fallback for selfie route without File argument', (tester) async {
      final route = router.generateRoute(
        const RouteSettings(name: RouteNames.selfie),
      ) as MaterialPageRoute<dynamic>;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(builder: (context) => route.builder(context)),
        ),
      );

      expect(find.text('404 - ID card not found'), findsOneWidget);
    });
  });

  group('Auth widgets dark-mode contrast', () {
    testWidgets('AppTextfield uses dark text on light field background in dark theme', (tester) async {
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, __) => MaterialApp(
            theme: ThemeData.dark(),
            home: const Scaffold(
              body: AppTextfield(
                hintText: 'البريد',
                backgroundColor: Colors.white,
              ),
            ),
          ),
        ),
      );

      final textField = tester.widget<EditableText>(find.byType(EditableText));
      expect(textField.style.color, AppColors.h1);
    });

    testWidgets('AuthButton renders white text when btnColor is primary', (tester) async {
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, __) => MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: AuthButton(
                text: 'تأكيد',
                btnColor: AppColors.primary,
                onTap: () {},
              ),
            ),
          ),
        ),
      );

      final label = tester.widget<Text>(find.text('تأكيد'));
      expect(label.style?.color, Colors.white);
    });

    testWidgets('VerifiedBadge renders verified icon', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: VerifiedBadge()),
        ),
      );

      expect(find.byIcon(Icons.verified_rounded), findsOneWidget);
    });
  });
}
