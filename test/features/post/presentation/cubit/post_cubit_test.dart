import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/core/services/classification_service.dart';
import 'package:hai_app/core/services/geo_service.dart';
import 'package:hai_app/core/services/image_service.dart';
import 'package:hai_app/features/post/data/models/post_model.dart';
import 'package:hai_app/features/post/data/models/prediction_result.dart';
import 'package:hai_app/features/post/data/repo/post_repo.dart';
import 'package:hai_app/features/post/presentation/cubit/post_cubit/post_cubit.dart';
import 'package:hai_app/features/post/presentation/cubit/post_cubit/post_state.dart';

class _FakePostRepo implements PostRepo {
  bool shouldFail = false;

  @override
  Future<PostModel> createPost({
    required File image,
    required double lat,
    required double lng,
    required String title,
  }) async {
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
  @override
  Future<PredictionResult?> classify(File image) async {
    return PredictionResult(index: 3, label: 'trash', confidence: 0.92);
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
  });
}
