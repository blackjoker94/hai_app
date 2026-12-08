import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/core/services/classification_service.dart';
import 'package:hai_app/core/services/connectivity_service.dart';
import 'package:hai_app/core/services/file_service.dart';
import 'package:hai_app/core/services/geo_service.dart';
import 'package:hai_app/core/services/image_service.dart';
import 'package:hai_app/features/post/data/local/offline_report_draft.dart';
import 'package:hai_app/features/post/data/local/offline_report_queue.dart';
import 'package:hai_app/features/post/data/models/post_model.dart';
import 'package:hai_app/features/post/data/models/prediction_result.dart';
import 'package:hai_app/features/post/data/repo/post_repo.dart';
import 'package:hai_app/features/post/presentation/cubit/post_cubit/post_cubit.dart';
import 'package:hai_app/features/post/presentation/cubit/post_cubit/post_state.dart';

class _FakePostRepo implements PostRepo {
  bool shouldFail = false;
  NearbyDuplicateIssue? duplicateToReturn;
  final Map<String, NearbyDuplicateIssue?> duplicatesByCategory = {};
  Map<String, dynamic>? lastAiFeedback;
  String? lastSeverity;
  String? lastDepartment;

  @override
  Future<PostModel> createPost({
    required File image,
    required double lat,
    required double lng,
    required String title,
    String district = 'القاهرة',
    String description = '',
    String severity = 'medium',
    String department = '',
    Map<String, dynamic>? aiFeedback,
  }) async {
    lastAiFeedback = aiFeedback;
    lastSeverity = severity;
    lastDepartment = department;
    if (shouldFail) {
      throw const ServerFailure('فشل رفع الصورة');
    }
    return PostModel(
      id: 'post_1',
      imageUrl: 'https://example.com/a.jpg',
      lat: lat,
      lng: lng,
      creatorId: 'user_1',
      userPoints: 25,
      creatorName: 'أحمد',
    );
  }

  @override
  Future<NearbyDuplicateIssue?> findNearbyDuplicate({
    required double lat,
    required double lng,
    required String category,
    double radiusMeters = 100,
  }) async {
    if (duplicatesByCategory.containsKey(category)) {
      return duplicatesByCategory[category];
    }
    return duplicateToReturn;
  }

  @override
  Future<int> upvoteIssue(String issueId) async {
    return 35;
  }
}

class _FakeImageService extends ImageService {
  @override
  Future<File?> pickImage({bool fromCamera = false, int? imageQuality = 100}) async {
    return File('dummy_report.jpg');
  }
}

class _FakeGeoService extends GeoService {
  @override
  Future<Position?> getCurrentPosition({
    LocationAccuracy accuracy = LocationAccuracy.high,
    Duration? timeLimit,
  }) async {
    return Position(
      longitude: 31.2357,
      latitude: 30.0444,
      timestamp: DateTime(2026, 1, 1),
      accuracy: 5.0,
      altitude: 0.0,
      altitudeAccuracy: 0.0,
      heading: 0.0,
      headingAccuracy: 0.0,
      speed: 0.0,
      speedAccuracy: 0.0,
    );
  }
}

class _FakeClassificationService extends ClassificationService {
  PredictionResult? resultToReturn =
      const PredictionResult(index: 3, label: 'trash', confidence: 0.92);

  @override
  Future<PredictionResult?> classify(File image) async => resultToReturn;
}

class _FakeConnectivityService extends ConnectivityService {
  bool online = true;

  @override
  Future<bool> hasConnection() async => online;
}

class _FakeOfflineQueue extends OfflineReportQueue {
  final List<OfflineReportDraft> saved = [];

  _FakeOfflineQueue() : super(FileService());

  @override
  int get pendingCount => saved.length;

  @override
  Future<OfflineReportDraft> enqueue({
    required File image,
    required double lat,
    required double lng,
    required String title,
    required String district,
    required String description,
    required String severity,
    required String department,
    Map<String, dynamic>? aiFeedback,
  }) async {
    final draft = OfflineReportDraft(
      id: 'd1',
      imagePath: image.path,
      lat: lat,
      lng: lng,
      title: title,
      district: district,
      description: description,
      severity: severity,
      department: department,
      aiFeedback: aiFeedback,
      createdAt: DateTime(2026, 1, 1),
    );
    saved.add(draft);
    return draft;
  }
}

void main() {
  group('PostCubit', () {
    test('restores PostLocationFetched after submit fails so user can retry', () async {
      final repo = _FakePostRepo()..shouldFail = true;
      final cubit = PostCubit(
        repo,
        _FakeImageService(),
        _FakeGeoService(),
        _FakeClassificationService(),
      );

      await cubit.pickImage();
      expect(cubit.state, isA<PostClassified>());

      await cubit.fetchLocation();
      expect(cubit.state, isA<PostLocationFetched>());

      final emitted = <PostState>[];
      final sub = cubit.stream.listen(emitted.add);

      await cubit.submit();
      await Future<void>.delayed(Duration.zero);

      expect(emitted.any((s) => s is PostError && s.message == 'فشل رفع الصورة'), isTrue);
      expect(cubit.state, isA<PostLocationFetched>());
      final restored = cubit.state as PostLocationFetched;
      expect(restored.lat, 30.0444);
      expect(restored.lng, 31.2357);
      expect(restored.prediction.label, 'trash');

      await sub.cancel();
      await cubit.close();
    });

    test('allows manual category override when classification fails and logs aiFeedback', () async {
      final repo = _FakePostRepo();
      final classifier = _FakeClassificationService()..resultToReturn = null;
      final cubit = PostCubit(
        repo,
        _FakeImageService(),
        _FakeGeoService(),
        classifier,
      );

      await cubit.pickImage();
      expect(cubit.state, isA<PostClassificationFailed>());

      cubit.selectManualCategory('road');
      expect(cubit.state, isA<PostClassified>());
      final classified = cubit.state as PostClassified;
      expect(classified.prediction.label, 'road');
      expect(classified.prediction.isManualOverride, isTrue);

      await cubit.fetchLocation();
      await cubit.submit();

      expect(cubit.state, isA<PostSuccess>());
      expect(repo.lastAiFeedback?['wasCorrected'], isTrue);
      expect(repo.lastDepartment, 'هيئة الطرق والكباري');
      await cubit.close();
    });

    test('queues report offline when device has no connectivity', () async {
      final repo = _FakePostRepo();
      final connectivity = _FakeConnectivityService()..online = false;
      final queue = _FakeOfflineQueue();
      final cubit = PostCubit(
        repo,
        _FakeImageService(),
        _FakeGeoService(),
        _FakeClassificationService(),
        connectivityService: connectivity,
        offlineQueue: queue,
      );

      await cubit.pickImage();
      await cubit.fetchLocation();
      await cubit.submit();

      expect(cubit.state, isA<PostQueuedOffline>());
      expect((cubit.state as PostQueuedOffline).pendingCount, 1);
      expect(queue.saved.length, 1);
      await cubit.close();
    });

    test('confirms nearby duplicate issue instead of creating duplicate post', () async {
      final repo = _FakePostRepo()
        ..duplicateToReturn = const NearbyDuplicateIssue(
          id: 'dup_1',
          category: 'trash',
          title: 'trash',
          district: 'المعادي',
          upvotes: 2,
          distanceMeters: 25,
        );
      final cubit = PostCubit(
        repo,
        _FakeImageService(),
        _FakeGeoService(),
        _FakeClassificationService(),
      );

      await cubit.pickImage();
      await cubit.fetchLocation();
      expect((cubit.state as PostLocationFetched).nearbyDuplicate, isNotNull);

      await cubit.confirmDuplicate();
      expect(cubit.state, isA<PostDuplicateConfirmed>());
      expect((cubit.state as PostDuplicateConfirmed).updatedPoints, 35);
      await cubit.close();
    });

    test('clears stale duplicate and re-checks when category changes after location', () async {
      final repo = _FakePostRepo();
      repo.duplicatesByCategory['trash'] = const NearbyDuplicateIssue(
        id: 'dup_trash',
        category: 'trash',
        title: 'trash',
        district: 'المعادي',
        upvotes: 1,
        distanceMeters: 15,
      );
      repo.duplicatesByCategory['road'] = null;

      final cubit = PostCubit(
        repo,
        _FakeImageService(),
        _FakeGeoService(),
        _FakeClassificationService(),
      );

      await cubit.pickImage();
      await cubit.fetchLocation();
      expect((cubit.state as PostLocationFetched).nearbyDuplicate?.id, 'dup_trash');

      await cubit.selectManualCategory('road');
      final updated = cubit.state as PostLocationFetched;
      expect(updated.prediction.label, 'road');
      expect(updated.nearbyDuplicate, isNull);
      await cubit.close();
    });
  });
}
