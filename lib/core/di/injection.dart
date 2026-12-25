import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:hai_app/core/network/networkservice.dart';
import 'package:hai_app/core/services/classification_service.dart';
import 'package:hai_app/core/services/cloudinary_service.dart';
import 'package:hai_app/core/services/connectivity_service.dart';
import 'package:hai_app/core/services/file_service.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/core/services/geo_service.dart';
import 'package:hai_app/core/services/geocoding_service.dart';
import 'package:hai_app/core/services/image_service.dart';
import 'package:hai_app/core/services/notification_service.dart';
import 'package:hai_app/core/services/offline_sync_service.dart';
import 'package:hai_app/core/services/report_status_watcher_service.dart';
import 'package:hai_app/core/services/report_triage_service.dart';
import 'package:hai_app/core/settings/app_settings_cubit.dart';
import 'package:hai_app/features/coupons/data/repo/coupons_repo_impl.dart';
import 'package:hai_app/features/coupons/domain/repo/coupons_repository.dart';
import 'package:hai_app/features/coupons/presentation/cubit/coupons_cubit.dart';
import 'package:hai_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:hai_app/features/leaderboard/data/remote/leaderboard_remote.dart';
import 'package:hai_app/features/leaderboard/data/repo/leaderboard_repo.dart';
import 'package:hai_app/features/leaderboard/domain/repo/leaderboard_repository.dart';
import 'package:hai_app/features/leaderboard/presentation/cubit/leaderboard_cubit.dart';
import 'package:hai_app/features/map/data/repo/issue_map_repo_impl.dart';
import 'package:hai_app/features/map/domain/repo/issue_map_repository.dart';
import 'package:hai_app/features/map/presentation/cubit/issue_map_cubit.dart';
import 'package:hai_app/features/notification/data/repo/notifications_repo_impl.dart';
import 'package:hai_app/features/notification/domain/repo/notifications_repository.dart';
import 'package:hai_app/features/notification/presentation/cubit/notifications_cubit.dart';
import 'package:hai_app/features/post/data/local/offline_report_queue.dart';
import 'package:hai_app/features/post/data/repo/post_repo.dart';
import 'package:hai_app/features/post/presentation/cubit/post_cubit/post_cubit.dart';
import 'package:hai_app/features/profile/data/repo/profile_repo_impl.dart';
import 'package:hai_app/features/profile/domain/repo/profile_repository.dart';
import 'package:hai_app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:hai_app/features/report/data/remote/report_remote.dart';
import 'package:injectable/injectable.dart';
import 'injection.config.dart';

final getIt = GetIt.instance;

@injectableInit
Future<void> configureDependencies() async {
  getIt.init();

  getIt.allowReassignment = true;

  getIt.registerLazySingleton<AppSettingsCubit>(() => AppSettingsCubit());
  getIt.registerLazySingleton<GeocodingService>(
    () => GeocodingService(getIt<NetworkService>()),
  );
  getIt.registerLazySingleton<ReportTriageService>(
    () => ReportTriageService(),
  );
  getIt.registerLazySingleton<OfflineReportQueue>(
    () => OfflineReportQueue(
      getIt<FileService>(),
      authService: getIt<FirebaseAuthService>(),
    ),
  );
  getIt.registerLazySingleton<OfflineSyncService>(
    () => OfflineSyncService(
      getIt<ConnectivityService>(),
      getIt<OfflineReportQueue>(),
      getIt<PostRepo>(),
      getIt<LocalNotificationService>(),
      getIt<FirebaseAuthService>(),
    ),
  );

  getIt.registerLazySingleton<ReportStatusWatcherService>(
    () => ReportStatusWatcherService(
      getIt<FirebaseFirestore>(),
      getIt<FirebaseAuthService>(),
      getIt<LocalNotificationService>(),
    ),
  );

  // Notifications
  getIt.registerLazySingleton<NotificationsRepository>(
    () => NotificationsRepoImpl(
      getIt<PostsRemoteDataSource>(),
      getIt<LocalNotificationService>(),
      statusWatcher: getIt<ReportStatusWatcherService>(),
    ),
  );
  getIt.registerFactory<NotificationsCubit>(
    () => NotificationsCubit(getIt<NotificationsRepository>()),
  );

  // Issue Map
  getIt.registerLazySingleton<IssueMapRepository>(
    () => IssueMapRepoImpl(
      getIt<FirebaseFirestore>(),
      getIt<PostRepo>(),
    ),
  );
  getIt.registerFactory<IssueMapCubit>(
    () => IssueMapCubit(
      getIt<IssueMapRepository>(),
      geoService: getIt<GeoService>(),
      authService: getIt<FirebaseAuthService>(),
    ),
  );

  // Override HomeCubit to attach real-time status watcher
  getIt.registerFactory<HomeCubit>(
    () => HomeCubit(
      getIt<FlutterSecureStorage>(),
      getIt<PostsRemoteDataSource>(),
      getIt<FirebaseFirestore>(),
      getIt<FirebaseAuthService>(),
      statusWatcher: getIt<ReportStatusWatcherService>(),
    ),
  );

  // Leaderboard
  getIt.registerLazySingleton<LeaderboardRemoteDataSource>(
    () => LeaderboardRemoteDataSource(getIt<FirebaseFirestore>()),
  );
  getIt.registerLazySingleton<LeaderboardRepository>(
    () => LeaderboardRepoImpl(getIt<LeaderboardRemoteDataSource>()),
  );
  getIt.registerFactory<LeaderboardCubit>(
    () => LeaderboardCubit(getIt<LeaderboardRepository>()),
  );

  // Coupons
  getIt.registerLazySingleton<CouponsRepository>(
    () => CouponsRepoImpl(
      getIt<FirebaseFirestore>(),
      getIt<FirebaseAuthService>(),
      getIt<FlutterSecureStorage>(),
    ),
  );
  getIt.registerFactory<CouponsCubit>(
    () => CouponsCubit(getIt<CouponsRepository>()),
  );

  // Profile
  getIt.registerLazySingleton<ProfileRepository>(
    () => ProfileRepoImpl(
      getIt<FlutterSecureStorage>(),
      getIt<FirebaseFirestore>(),
      getIt<FirebaseAuthService>(),
      getIt<CloudinaryService>(),
    ),
  );
  getIt.registerFactory<ProfileCubit>(
    () => ProfileCubit.withRepository(
      getIt<ProfileRepository>(),
      getIt<ImageService>(),
    ),
  );

  // Override generated PostCubit to inject new services cleanly without build_runner
  getIt.registerFactory<PostCubit>(
    () => PostCubit(
      getIt<PostRepo>(),
      getIt<ImageService>(),
      getIt<GeoService>(),
      getIt<ClassificationService>(),
      geocodingService: getIt<GeocodingService>(),
      triageService: getIt<ReportTriageService>(),
      connectivityService: getIt<ConnectivityService>(),
      offlineQueue: getIt<OfflineReportQueue>(),
    ),
  );

  getIt.allowReassignment = false;
}
