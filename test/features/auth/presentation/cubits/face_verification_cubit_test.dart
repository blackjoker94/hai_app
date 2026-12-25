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
  FaceVerificationFailure? failureToReturn;
  FaceVerificationFailure? idCardFailureToReturn;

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
    if (failureToReturn != null) {
      return (failureToReturn, null);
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
    if (idCardFailureToReturn != null) {
      return (idCardFailureToReturn, false);
    }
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

    test('emits FaceVerificationInitial instead of error when no face is in frame', () async {
      final repo = _FakeFaceVerificationRepository();
      final cubit = FaceVerificationCubit(repo);

      await cubit.onCameraFrame(_FakeCameraImage());
      expect(cubit.state, isA<FaceVerificationFaceDetected>());

      repo.failureToReturn = FaceVerificationFailure.noFace();
      await Future.delayed(const Duration(milliseconds: 160));
      await cubit.onCameraFrame(_FakeCameraImage());

      expect(cubit.state, isA<FaceVerificationInitial>());
      await cubit.close();
    });

    test('emits FaceVerificationError when multiple faces are detected', () async {
      final repo = _FakeFaceVerificationRepository()
        ..failureToReturn = FaceVerificationFailure.multipleFaces();
      final cubit = FaceVerificationCubit(repo);

      await cubit.onCameraFrame(_FakeCameraImage());

      expect(cubit.state, isA<FaceVerificationError>());
      await cubit.close();
    });

    test('tracks isIdReady accurately across failed and successful processIdCard calls', () async {
      final repo = _FakeFaceVerificationRepository()
        ..idCardFailureToReturn = FaceVerificationFailure.noFace();
      final cubit = FaceVerificationCubit(repo);

      await cubit.processIdCard(File('id_card.jpg'));
      expect(cubit.isIdReady, isFalse);
      expect(cubit.state, isA<FaceVerificationError>());

      repo.idCardFailureToReturn = null;
      await cubit.processIdCard(File('id_card.jpg'));
      expect(cubit.isIdReady, isTrue);
      expect(cubit.state, isA<FaceVerificationIdReady>());
      await cubit.close();
    });
  });
}
