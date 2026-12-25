import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/core/services/report_status_watcher_service.dart';
import 'package:hai_app/core/styling/app_images.dart';
import 'package:hai_app/features/home/data/models/city_news.dart';
import 'package:hai_app/features/home/data/models/hero_progress.dart';
import 'package:hai_app/features/home/data/models/report_model.dart';
import 'package:hai_app/features/report/data/remote/report_remote.dart';
import 'package:injectable/injectable.dart';
import 'home_state.dart';

@injectable
class HomeCubit extends Cubit<HomeState> {
  final FlutterSecureStorage _storage;
  final PostsRemoteDataSource _postsDataSource;
  final FirebaseFirestore _firestore;
  final FirebaseAuthService _authService;
  final ReportStatusWatcherService? _statusWatcher;

  HomeCubit(
    this._storage,
    this._postsDataSource,
    this._firestore,
    this._authService, {
    ReportStatusWatcherService? statusWatcher,
  })  : _statusWatcher = statusWatcher,
        super(
          HomeState(
            unreadNotificationsCount: statusWatcher?.unreadCount.value ?? 0,
          ),
        ) {
    _statusWatcher?.unreadCount.addListener(_onUnreadChanged);
    loadHomeData();
  }

  void _onUnreadChanged() {
    if (isClosed) return;
    emit(
      state.copyWith(
        unreadNotificationsCount: _statusWatcher?.unreadCount.value ?? 0,
      ),
    );
  }

  @override
  Future<void> close() {
    _statusWatcher?.unreadCount.removeListener(_onUnreadChanged);
    return super.close();
  }

  Future<void> loadHomeData({bool isRefresh = false}) async {
    if (isRefresh) {
      emit(state.copyWith(isRefreshing: true));
    } else {
      emit(state.copyWith(status: HomeStatus.loading));
    }

    try {
      var userName = await _storage.read(key: 'user_name') ?? 'المستخدم';
      var userAddress = await _storage.read(key: 'user_address') ?? '';
      var pointsStr = await _storage.read(key: 'user_points') ?? '0';
      var points = int.tryParse(pointsStr) ?? 0;
      var userPhotoUrl = (await _storage.read(key: 'user_photo_url'))?.trim();
      var isVerified = (await _storage.read(key: 'is_verified')) == 'true';
      final localVerified = isVerified;
      if (userPhotoUrl != null && userPhotoUrl.isEmpty) {
        userPhotoUrl = null;
      }

      // Sync latest authoritative profile from Firestore if online
      final uid = _authService.currentUserId;
      if (uid != null) {
        try {
          final userDoc = await _firestore.collection('users').doc(uid).get();
          if (isClosed) return;
          final data = userDoc.data();
          if (data != null) {
            points = (data['points'] as num?)?.toInt() ?? points;
            userName = data['name'] as String? ?? userName;
            userAddress = data['address'] as String? ?? userAddress;
            var remoteVerified = data['isVerified'] as bool? ?? false;
            if (localVerified && !remoteVerified) {
              try {
                await _firestore.collection('users').doc(uid).update({
                  'isVerified': true,
                  'updatedAt': FieldValue.serverTimestamp(),
                });
                remoteVerified = true;
              } catch (_) {}
            }
            isVerified = remoteVerified || localVerified;
            final rawPhoto = (data['photoUrl'] as String?)?.trim();
            userPhotoUrl =
                (rawPhoto != null && rawPhoto.isNotEmpty) ? rawPhoto : null;
            await _storage.write(key: 'user_points', value: points.toString());
            await _storage.write(key: 'user_name', value: userName);
            await _storage.write(key: 'user_address', value: userAddress);
            await _storage.write(
              key: 'is_verified',
              value: isVerified.toString(),
            );
            if (userPhotoUrl != null) {
              await _storage.write(key: 'user_photo_url', value: userPhotoUrl);
            } else {
              await _storage.delete(key: 'user_photo_url');
            }

            // Best-effort sync so existing logged-in users appear on the leaderboard.
            try {
              final safeName = userName.trim().isEmpty ? 'مواطن' : userName.trim();
              await _firestore.collection('leaderboard').doc(uid).set(
                {
                  'name': safeName,
                  'points': points < 0 ? 0 : points,
                  'rank': HeroProgress.fromPoints(points).currentRank,
                  'photoUrl': userPhotoUrl ?? '',
                  'isVerified': remoteVerified,
                  'updatedAt': FieldValue.serverTimestamp(),
                },
                SetOptions(merge: true),
              );
            } catch (_) {}
          }
        } catch (_) {}
      }

      if (isClosed) return;

      final heroData = HeroProgress.fromPoints(points);

      List<Report> reportsData = [];
      String? reportsError;
      try {
        final allPosts = await _postsDataSource.fetchUserPosts();
        reportsData = allPosts.take(2).toList();
      } catch (e) {
        reportsError = e.toString();
      }

      if (isClosed) return;

      List<CityNews> newsData = [];
      try {
        final newsSnapshot = await _firestore.collection('news').get();
        if (isClosed) return;
        if (newsSnapshot.docs.isNotEmpty) {
          newsData =
              newsSnapshot.docs.map(CityNews.fromFirestore).toList();
        }
      } catch (_) {}

      if (newsData.isEmpty) {
        newsData = [
          const CityNews(
            id: '1',
            title: 'تم التحقق من بلاغ (بلاعه مفتوحه)',
            description:
                'تم البلاغ علي (بلاعه مفتوحه) من قبل البطل (اسامه) و تم....',
            imageUrl: AppImages.cityImage,
          ),
          const CityNews(
            id: '2',
            title: 'حملة تشجير في الحي الثامن',
            description:
                'قام ابطال الحي بمساعدة عمال النظافة في تجميل المنطقة...',
            imageUrl: AppImages.cityImage,
          ),
          const CityNews(
            id: '3',
            title: 'تم التحقق من بلاغ (بلاعه مفتوحه)',
            description:
                'تم البلاغ علي (بلاعه مفتوحه) من قبل البطل (اسامه) و تم....',
            imageUrl: AppImages.cityImage,
          ),
        ];
      }

      emit(state.copyWith(
        status: HomeStatus.success,
        hero: heroData,
        reports: reportsData,
        news: newsData,
        userName: userName,
        userAddress: userAddress,
        userPhotoUrl: userPhotoUrl,
        clearUserPhotoUrl: userPhotoUrl == null,
        isVerified: isVerified,
        unreadNotificationsCount: _statusWatcher?.unreadCount.value ??
            state.unreadNotificationsCount,
        isRefreshing: false,
        reportsError: reportsError,
        clearReportsError: reportsError == null,
      ));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(status: HomeStatus.failure, isRefreshing: false));
    }
  }

  Future<void> refreshPoints() async {
    try {
      final uid = _authService.currentUserId;
      if (uid != null) {
        final userDoc = await _firestore.collection('users').doc(uid).get();
        if (isClosed) return;
        final data = userDoc.data();
        if (data != null) {
          final points = (data['points'] as num?)?.toInt() ?? 0;
          await _storage.write(key: 'user_points', value: points.toString());
          if (isClosed) return;
          emit(state.copyWith(hero: HeroProgress.fromPoints(points)));
          return;
        }
      }
      final pointsStr = await _storage.read(key: 'user_points') ?? '0';
      if (isClosed) return;
      final points = int.tryParse(pointsStr) ?? 0;
      emit(state.copyWith(hero: HeroProgress.fromPoints(points)));
    } catch (_) {}
  }
}