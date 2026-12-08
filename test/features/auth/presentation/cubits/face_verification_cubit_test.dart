import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/services/face_detection_models.dart';
import 'package:hai_app/features/auth/data/repo/face_verification_repository.dart';
import 'package:hai_app/features/auth/presentation/cubits/face_verification_cubit/face_verification_cubit.dart';

class _FakeCameraImage implements CameraImage {
  @override
  int get width => 640;

  @override
  int get height => 480;

  @override
  List<Plane> get planes => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFaceVerificationRepository implements FaceVerificationRepository {
  Completer<(FaceVerificationFailure?, DetectedFace?)>? nextDetectCompleter;
  bool shouldThrowOnDetect = false;

  @override
  Future<(FaceVerificationFailure?, DetectedFace?)> detectLiveFace(
    CameraImage frame,
  ) async {
    if (shouldThrowOnDetect) {
      throw Exception('detector boom');
    }
    if (nextDetectCompleter != null) {
      return nextDetectCompleter!.future;
    }
    return (
      null,
      const DetectedFace(
        boundingBox: Rect.fromLTWH(10, 10, 100, 100),
        landmarks: {},
      ),
    );
  }

  @override
  Future<(FaceVerificationFailure?, bool)> processIdCard(File idCardFile) async {
    return (null, true);
  }

  @override
  Future<(FaceVerificationFailure?, double?)> compareSelfie(File selfieFile) async {
    return (null, 90.0);
  }

  @override
  void clearSession() {}
}

void main() {
  group('FaceVerificationCubit', () {
    test('does not overwrite FaceVerificationCapturing when an in-flight detectLiveFace completes late', () async {
      final repo = _FakeFaceVerificationRepository();
      final completer = Completer<(FaceVerificationFailure?, DetectedFace?)>();
      repo.nextDetectCompleter = completer;

      final cubit = FaceVerificationCubit(repo);
      final frameFuture = cubit.onCameraFrame(_FakeCameraImage());

      cubit.onCapturing();
      expect(cubit.state, isA<FaceVerificationCapturing>());

      completer.complete((
        null,
        const DetectedFace(
          boundingBox: Rect.fromLTWH(0, 0, 50, 50),
          landmarks: {},
        ),
      ));
      await frameFuture;

      expect(cubit.state, isA<FaceVerificationCapturing>());
      await cubit.close();
    });

    test('resets _isProcessing in finally when detectLiveFace throws', () async {
      final repo = _FakeFaceVerificationRepository()..shouldThrowOnDetect = true;
      final cubit = FaceVerificationCubit(repo);

      await expectLater(
        () => cubit.onCameraFrame(_FakeCameraImage()),
        throwsException,
      );

      // Next frame (after throttle window) must still be processed, not stuck.
      repo.shouldThrowOnDetect = false;
      await Future.delayed(const Duration(milliseconds: 160));
      await cubit.onCameraFrame(_FakeCameraImage());

      expect(cubit.state, isA<FaceVerificationFaceDetected>());
      await cubit.close();
    });
  });
}
