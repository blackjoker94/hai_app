import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hai_app/core/settings/app_settings_state.dart';
import 'package:hive_flutter/hive_flutter.dart';

class AppSettingsCubit extends Cubit<AppSettingsState> {
  static const _darkModeKey = 'is_dark_mode';
  static const _localeKey = 'locale_code';

  final Box? _box;

  AppSettingsCubit({Box? box})
      : _box = box ?? (Hive.isBoxOpen('cached') ? Hive.box('cached') : null),
        super(
          AppSettingsState(
            isDarkMode:
                (box ?? (Hive.isBoxOpen('cached') ? Hive.box('cached') : null))
                        ?.get(_darkModeKey) as bool? ??
                    false,
            localeCode:
                (box ?? (Hive.isBoxOpen('cached') ? Hive.box('cached') : null))
                        ?.get(_localeKey) as String? ??
                    'ar',
          ),
        );

  Future<void> toggleDarkMode() async {
    final next = !state.isDarkMode;
    await _box?.put(_darkModeKey, next);
    if (isClosed) return;
    emit(state.copyWith(isDarkMode: next));
  }

  Future<void> setLocale(String code) async {
    final normalized = code == 'en' ? 'en' : 'ar';
    if (normalized == state.localeCode) return;
    await _box?.put(_localeKey, normalized);
    if (isClosed) return;
    emit(state.copyWith(localeCode: normalized));
  }

  Future<void> toggleLocale() {
    return setLocale(state.localeCode == 'ar' ? 'en' : 'ar');
  }
}
