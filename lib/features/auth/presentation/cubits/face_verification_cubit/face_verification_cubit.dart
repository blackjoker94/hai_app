// lib/features/auth/presentation/cubits/face_verification_cubit/face_verification_cubit.dart

import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import 'package:hai_app/core/services/face_detection_models.dart';
import 'package:hai_app/features/auth/data/repo/face_verification_repository.dart';

part 'face_verification_state.dart';

@injectable
class FaceVerificationCubit extends Cubit<FaceVerificationState> {
  final FaceVerificationRepository _repository;

  // Frame-rate throttle — we don't need to run ML Kit at 30 fps.
  static const int _frameIntervalMs = 150;
  int _lastFrameTimestamp = 0;
  bool _isProcessing = false;
  bool _isIdReady = false;

  bool get isIdReady => _isIdReady;

  FaceVerificationCubit(this._repository) : super(FaceVerificationInitial());

  // ── Stage 1: ID card (SelfieScreen calls this in initState) ───────────────

  /// Extracts and stores the face embedding from the confirmed ID card image.
  /// Runs as a background task while the user reads the selfie instructions.
  Future<void> processIdCard(File idCardFile) async {
    _isIdReady = false;
    emit(FaceVerificationIdProcessing());

    final (failure, success) = await _repository.processIdCard(idCardFile);

    if (isClosed) return;

    if (failure != null) {
      debugPrint('[FaceVerificationCubit] ❌ ID processing: ${failure.message}');
      emit(FaceVerificationError(failure.message));
    } else if (success == true) {
      _isIdReady = true;
      debugPrint('[FaceVerificationCubit] ✅ ID embedding ready');
      emit(FaceVerificationIdReady());
    }
  }

  // ── Stage 2: Live camera detection (SelfieCameraScreen calls this) ─────────

  bool get _isLockedForLiveDetection =>
      state is FaceVerificationCapturing ||
      state is FaceVerificationPhotoCaptured ||
      state is FaceVerificationComparing ||
      state is FaceVerificationMatchSuccess ||
      state is FaceVerificationMatchFailed;

  /// Called every frame from the camera image stream.
  /// Silently dropped when:
  ///   • the frame rate limiter hasn't elapsed
  ///   • the detector is already busy (_isProcessing)
  ///   • the cubit is in a state that doesn't need live detection
  Future<void> onCameraFrame(CameraImage frame) async {
    // Stop processing once a photo is captured or the comparison has started.
    if (_isLockedForLiveDetection) {
      return;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    if (_isProcessing || (now - _lastFrameTimestamp) < _frameIntervalMs) return;

    _isProcessing = true;
    _lastFrameTimestamp = now;

    try {
      debugPrint(
        '[FaceVerificationCubit] Frame '
        '${frame.width}×${frame.height} '
        'planes: ${frame.planes.length}',
      );

      final (failure, face) = await _repository.detectLiveFace(frame);

      if (isClosed || _isLockedForLiveDetection) return;

      if (failure != null) {
        if (failure.type == FaceVerificationFailureType.noFace) {
          if (state is! FaceVerificationInitial) {
            emit(FaceVerificationInitial());
          }
          return;
        }
        debugPrint('[FaceVerificationCubit] ❌ ${failure.message}');
        emit(FaceVerificationError(failure.message));
      } else if (face != null) {
        debugPrint(
          '[FaceVerificationCubit] ✅ Face '
          'trackingId:${face.trackingId} '
          'eyesOpen:${face.areEyesOpen()} '
          'smiling:${face.smilingProbability?.toStringAsFixed(2)}',
        );
        emit(FaceVerificationFaceDetected(face));
      } else {
        emit(FaceVerificationInitial());
      }
    } finally {
      _isProcessing = false;
    }
  }

  /// Called immediately when the shutter button is tapped, BEFORE
  /// the async takePicture() call, so no frames are processed during
  /// the hardware shutter delay.
  void onCapturing() => emit(FaceVerificationCapturing());

  /// Called by SelfieCameraScreen after takePicture() succeeds.
  void onPhotoCaptured(XFile photo) {
    debugPrint('[FaceVerificationCubit] 📸 Photo → ${photo.path}');
    emit(FaceVerificationPhotoCaptured(photo));
  }

  /// Called when the user taps "Retake" — resets to initial so the
  /// live stream resumes detection.
  void onRetake() {
    debugPrint('[FaceVerificationCubit] 🔄 Retake');
    emit(FaceVerificationInitial());
  }

  // ── Stage 3: Comparison (SelfieScreen calls this after selfie confirmed) ───

  /// Compares [selfie] against the ID embedding stored in Stage 1.
  /// Emits [FaceVerificationMatchSuccess] when score ≥ 75 %,
  ///       [FaceVerificationMatchFailed] otherwise.
  Future<void> performComparison(XFile selfie) async {
    emit(FaceVerificationComparing());

    final (failure, score) = await _repository.compareSelfie(
      File(selfie.path),
    );

    if (isClosed) return;

    if (failure != null) {
      debugPrint('[FaceVerificationCubit] ❌ Comparison: ${failure.message}');
      emit(FaceVerificationError(failure.message));
    } else if (score != null) {
      debugPrint(
        '[FaceVerificationCubit] Score: ${score.toStringAsFixed(1)} %',
      );
      if (score >= 75.0) {
        emit(FaceVerificationMatchSuccess(score));
      } else {
        emit(FaceVerificationMatchFailed(score));
      }
    }
  }

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  Future<void> close() {
    // Always wipe the ID embedding when the flow ends — success, failure,
    // or back-navigation — so it can't bleed into the next session.
    _isIdReady = false;
    _repository.clearSession();
    return super.close();
  }
}