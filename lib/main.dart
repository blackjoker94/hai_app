import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hai_app/app_router.dart';
import 'package:hai_app/core/di/injection.dart';
import 'package:hai_app/core/helpers/route_names.dart';
import 'package:hai_app/core/services/classification_service.dart';
import 'package:hai_app/core/services/notification_service.dart';
import 'package:hai_app/core/services/offline_sync_service.dart';
import 'package:hai_app/core/services/report_status_watcher_service.dart';
import 'package:hai_app/core/settings/app_settings_cubit.dart';
import 'package:hai_app/core/settings/app_settings_state.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/firebase_options.dart';
import 'package:hive_flutter/hive_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('Failed to load .env: $e');
  }

  await Hive.initFlutter();
  await Hive.openBox('cached');
  await Hive.openBox('authBox');
  await Hive.openBox('offline_reports');

  await configureDependencies();

  try {
    await getIt<LocalNotificationService>().init();
  } catch (e) {
    debugPrint('Failed to init notifications: $e');
  }

  try {
    await getIt<ClassificationService>().loadModel();
  } catch (e) {
    debugPrint('Failed to preload classification model: $e');
  }

  getIt<OfflineSyncService>().startListening();
  getIt<ReportStatusWatcherService>().startListening();

  runApp(HaiApp(appRouter: AppRouter()));
}

class HaiApp extends StatelessWidget {
  final AppRouter appRouter;
  const HaiApp({super.key, required this.appRouter});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: getIt<AppSettingsCubit>(),
      child: BlocBuilder<AppSettingsCubit, AppSettingsState>(
        builder: (context, settings) {
          final isEnglish = settings.localeCode == 'en';
          final locale = isEnglish
              ? const Locale('en', 'US')
              : const Locale('ar', 'EG');
          final direction =
              isEnglish ? TextDirection.ltr : TextDirection.rtl;

          return ScreenUtilInit(
            designSize: const Size(375, 812),
            minTextAdapt: true,
            splitScreenMode: true,
            builder: (_, __) => MaterialApp(
              debugShowCheckedModeBanner: false,
              onGenerateRoute: appRouter.generateRoute,
              initialRoute: RouteNames.splash,
              locale: locale,
              supportedLocales: const [
                Locale('ar', 'EG'),
                Locale('en', 'US'),
              ],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              builder: (context, child) => Directionality(
                textDirection: direction,
                child: child ?? const SizedBox.shrink(),
              ),
              themeMode:
                  settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
              theme: ThemeData(
                useMaterial3: true,
                brightness: Brightness.light,
                fontFamily: 'Tajawal',
                scaffoldBackgroundColor: AppColors.background,
                cardColor: AppColors.card,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: AppColors.primary,
                  brightness: Brightness.light,
                ),
              ),
              darkTheme: ThemeData(
                useMaterial3: true,
                brightness: Brightness.dark,
                fontFamily: 'Tajawal',
                scaffoldBackgroundColor: const Color(0xFF121212),
                cardColor: const Color(0xFF1E1E1E),
                colorScheme: ColorScheme.fromSeed(
                  seedColor: AppColors.primary,
                  brightness: Brightness.dark,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
