import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/settings/app_settings_cubit.dart';

void main() {
  group('AppSettingsCubit', () {
    test('defaults to light mode and Arabic locale', () async {
      final cubit = AppSettingsCubit();
      expect(cubit.state.isDarkMode, isFalse);
      expect(cubit.state.localeCode, 'ar');
      await cubit.close();
    });

    test('toggles dark mode and switches locale between ar and en', () async {
      final cubit = AppSettingsCubit();

      await cubit.toggleDarkMode();
      expect(cubit.state.isDarkMode, isTrue);

      await cubit.setLocale('en');
      expect(cubit.state.localeCode, 'en');

      await cubit.toggleLocale();
      expect(cubit.state.localeCode, 'ar');

      await cubit.close();
    });
  });
}
