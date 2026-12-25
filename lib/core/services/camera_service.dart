// lib/services/camera_service.dart
import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';


@lazySingleton
class CameraService with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  CameraLensDirection _desiredLens = CameraLensDirection.back;
  bool _resumedReinitPending = false;
  bool _observerRegistered = false;
  Future<void>? _initFuture;
  VoidCallback? onControllerChanged;

  Future<void> initialize({
    CameraLensDirection lens = CameraLensDirection.back,
    ResolutionPreset preset = ResolutionPreset.medium,
    bool enableAudio = false,
    ImageFormatGroup format = ImageFormatGroup.yuv420,
  }) async {
    if (_initFuture != null) {
      await _initFuture;
      return;
    }

    final future = _doInitialize(
      lens: lens,
      preset: preset,
      enableAudio: enableAudio,
      format: format,
    );
    _initFuture = future;
    try {
      await future;
    } finally {
      _initFuture = null;
    }
  }

  Future<void> _doInitialize({
    CameraLensDirection lens = CameraLensDirection.back,
    ResolutionPreset preset = ResolutionPreset.medium,
    bool enableAudio = false,
    ImageFormatGroup format = ImageFormatGroup.yuv420,
  }) async {
    if (!_observerRegistered) {
      WidgetsBinding.instance.addObserver(this);
      _observerRegistered = true;
    }
    _desiredLens = lens;

    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        throw CameraException('no_camera', 'No cameras available on this device');
      }

      final selected = _cameras.firstWhere(
        (c) => c.lensDirection == lens,
        orElse: () => _cameras.first,
      );

      final controller = CameraController(
        selected,
        preset,
        enableAudio: enableAudio,
        imageFormatGroup: format,
      );

      await controller.initialize();
      _controller = controller;
      onControllerChanged?.call();
    // ignore: unused_catch_clause
    } on CameraException catch (e) {
      // Common reasons: permission denied, camera in use by another app, etc.
      await _safeDispose();
      rethrow;
    } catch (_) {
      await _safeDispose();
      rethrow;
    }
  }

  CameraController? get controller => _controller;

  Future<XFile?> takePicture() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) {
      throw CameraException('not_initialized', 'Camera not initialized');
    }
    if (c.value.isTakingPicture) {
      // Already capturing; you can also wait or throw based on app logic
      return null;
    }
    try {
      return await c.takePicture();
    } on CameraException {
      rethrow;
    }
  }


  Future<void> reinitialize({
    CameraLensDirection? lens,
    ResolutionPreset preset = ResolutionPreset.medium,
    bool enableAudio = false,
    ImageFormatGroup format = ImageFormatGroup.yuv420,
  }) async {
    await _safeDispose();
    await initialize(
      lens: lens ?? _desiredLens,
      preset: preset,
      enableAudio: enableAudio,
      format: format,
    );
  }

  /// Lifecycle hook: dispose camera on pause, re-init on resume
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_resumedReinitPending) {
        // Attempt re-init with previous desired settings
        // Ignore errors here; let UI trigger manual re-try if needed
        _resumedReinitPending = false;
        initialize(lens: _desiredLens).catchError((_) {});
      }
      return;
    }

    final c = _controller;
    if (c == null) return;

    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      // Free camera for other apps / OS
      _safeDispose();
      _resumedReinitPending = true;
    }
  }

  Future<void> dispose() async {
    onControllerChanged = null;
    if (_observerRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _observerRegistered = false;
    }
    _resumedReinitPending = false;
    await _safeDispose();
    _cameras = const [];
  }

  Future<void> _safeDispose() async {
    final c = _controller;
    _controller = null;
    try {
      await c?.dispose();
    } catch (_) {
      // ignore
    }
    if (c != null) {
      onControllerChanged?.call();
    }
  }
}
