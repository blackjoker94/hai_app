import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/features/home/presentation/cubit/home_state.dart';
import 'package:hai_app/features/report/presentation/cubit/report_state.dart';

void main() {
  group('State error clearing', () {
    test('HomeState.copyWith(clearReportsError: true) clears existing reportsError', () {
      const initial = HomeState(reportsError: 'network error');
      final cleared = initial.copyWith(clearReportsError: true);
      expect(cleared.reportsError, isNull);
    });

    test('HomeState.copyWith without clearReportsError preserves reportsError', () {
      const initial = HomeState(reportsError: 'network error');
      final updated = initial.copyWith(isRefreshing: true);
      expect(updated.reportsError, 'network error');
    });

    test('ReportsState.copyWith(clearError: true) clears existing errorMessage', () {
      const initial = ReportsState(errorMessage: 'failed');
      final cleared = initial.copyWith(clearError: true);
      expect(cleared.errorMessage, isNull);
    });

    test('HomeState.copyWith sets userPhotoUrl', () {
      const initial = HomeState();
      final updated = initial.copyWith(
        userPhotoUrl: 'https://example.com/avatar.jpg',
      );
      expect(updated.userPhotoUrl, 'https://example.com/avatar.jpg');
    });

    test('HomeState.copyWith(clearUserPhotoUrl: true) clears userPhotoUrl', () {
      const initial = HomeState(
        userPhotoUrl: 'https://example.com/avatar.jpg',
      );
      final cleared = initial.copyWith(clearUserPhotoUrl: true);
      expect(cleared.userPhotoUrl, isNull);
    });
  });
}
