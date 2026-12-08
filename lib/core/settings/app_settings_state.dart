class AppSettingsState {
  final bool isDarkMode;
  final String localeCode; // 'ar' | 'en'

  const AppSettingsState({
    this.isDarkMode = false,
    this.localeCode = 'ar',
  });

  AppSettingsState copyWith({
    bool? isDarkMode,
    String? localeCode,
  }) {
    return AppSettingsState(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      localeCode: localeCode ?? this.localeCode,
    );
  }
}
