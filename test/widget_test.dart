import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/app_router.dart';
import 'package:hai_app/core/helpers/route_names.dart';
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
  });
}
