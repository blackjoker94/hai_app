import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/core/services/classification_service.dart';
import 'package:hai_app/core/services/connectivity_service.dart';
import 'package:hai_app/core/services/geocoding_service.dart';
import 'package:hai_app/core/services/geo_service.dart';
import 'package:hai_app/core/services/image_service.dart';
import 'package:hai_app/core/services/report_triage_service.dart';
import 'package:hai_app/features/post/data/local/offline_report_queue.dart';
import 'package:hai_app/features/post/data/models/prediction_result.dart';
import 'package:hai_app/features/post/data/repo/post_repo.dart';
import 'package:hai_app/features/post/presentation/cubit/post_cubit/post_state.dart';
import 'package:injectable/injectable.dart';

@injectable
class PostCubit extends Cubit<PostState> {
  final PostRepo _repo;
  final ImageService _imageService;
  final GeoService _geoService;
  final ClassificationService _classifier;
  final GeocodingService? _geocodingService;
  final ReportTriageService _triageService;
  final ConnectivityService? _connectivityService;
  final OfflineReportQueue? _offlineQueue;

  File? _pickedImage;
  PredictionResult? _aiPrediction;
  PredictionResult? _activePrediction;
  String _description = '';
  double? _lat;
  double? _lng;
  String _district = 'القاهرة';
  NearbyDuplicateIssue? _nearbyDuplicate;

  PostCubit(
    this._repo,
    this._imageService,
    this._geoService,
    this._classifier, {
    GeocodingService? geocodingService,
    ReportTriageService? triageService,
    ConnectivityService? connectivityService,
    OfflineReportQueue? offlineQueue,
  })  : _geocodingService = geocodingService,
        _triageService = triageService ?? ReportTriageService(),
        _connectivityService = connectivityService,
        _offlineQueue = offlineQueue,
        super(PostInitial());

  Future<void> checkLocationOnEntry() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (isClosed) return;
    if (!serviceEnabled) {
      emit(PostLocationDisabled(reason: LocationBlockReason.serviceOff));
      return;
    }
    var permission = await Geolocator.checkPermission();
    if (isClosed) return;
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (isClosed) return;
    }
    if (permission == LocationPermission.deniedForever) {
      emit(PostLocationDisabled(
          reason: LocationBlockReason.permissionPermanentlyDenied));
      return;
    }
    if (permission == LocationPermission.denied) {
      emit(PostLocationDisabled(reason: LocationBlockReason.permissionDenied));
      return;
    }
    emit(PostInitial());
  }

  Future<void> pickImage({bool fromCamera = false}) async {
    final file = await _imageService.pickImage(
      fromCamera: fromCamera,
      imageQuality: 85,
    );
    if (isClosed || file == null) return;

    _pickedImage = file;
    _aiPrediction = null;
    _activePrediction = null;
    _lat = null;
    _lng = null;
    _district = 'القاهرة';
    _nearbyDuplicate = null;

    emit(PostClassifying(file));
    final prediction = await _classifier.classify(file);
    if (isClosed) return;

    if (prediction == null) {
      emit(PostClassificationFailed(image: file));
      return;
    }

    _aiPrediction = prediction;
    _activePrediction = prediction;
    final triage = _triageService.evaluate(
      category: prediction.label,
      confidence: prediction.confidence,
      description: _description,
    );

    emit(PostClassified(image: file, prediction: prediction, triage: triage));
  }

  Future<void> selectManualCategory(String category) async {
    final image = _pickedImage;
    if (image == null) return;

    final previousLabel = _activePrediction?.label;
    final normalized = category.trim().toLowerCase();
    final idx = switch (normalized) {
      'flood' => 0,
      'road' => 2,
      'trash' => 3,
      _ => 1,
    };

    final updated = PredictionResult(
      index: idx,
      label: normalized,
      confidence: _aiPrediction?.confidence ?? 1.0,
      isManualOverride: true,
    );
    _activePrediction = updated;

    final triage = _triageService.evaluate(
      category: updated.label,
      confidence: updated.confidence,
      description: _description,
    );

    if (_lat != null && _lng != null) {
      if (previousLabel != normalized) {
        _nearbyDuplicate = null;
      }
      emit(
        PostLocationFetched(
          image: image,
          prediction: updated,
          lat: _lat!,
          lng: _lng!,
          district: _district,
          triage: triage,
          nearbyDuplicate: _nearbyDuplicate,
        ),
      );
      if (previousLabel != normalized) {
        final refreshedDuplicate = await _repo.findNearbyDuplicate(
          lat: _lat!,
          lng: _lng!,
          category: normalized,
        );
        if (isClosed || _activePrediction?.label != normalized) return;
        _nearbyDuplicate = refreshedDuplicate;
        emit(
          PostLocationFetched(
            image: image,
            prediction: updated,
            lat: _lat!,
            lng: _lng!,
            district: _district,
            triage: triage,
            nearbyDuplicate: refreshedDuplicate,
          ),
        );
      }
    } else {
      emit(PostClassified(image: image, prediction: updated, triage: triage));
    }
  }

  void updateDescription(String text) {
    _description = text;
    final image = _pickedImage;
    final prediction = _activePrediction;
    if (image == null || prediction == null) return;

    final triage = _triageService.evaluate(
      category: prediction.label,
      confidence: prediction.confidence,
      description: _description,
    );

    if (_lat != null && _lng != null) {
      emit(
        PostLocationFetched(
          image: image,
          prediction: prediction,
          lat: _lat!,
          lng: _lng!,
          district: _district,
          triage: triage,
          nearbyDuplicate: _nearbyDuplicate,
        ),
      );
    } else if (state is PostClassified) {
      emit(
        PostClassified(image: image, prediction: prediction, triage: triage),
      );
    }
  }

  Future<void> fetchLocation() async {
    final image = _pickedImage;
    final prediction = _activePrediction;

    if (image == null || prediction == null) return;

    final triage = _triageService.evaluate(
      category: prediction.label,
      confidence: prediction.confidence,
      description: _description,
    );

    emit(
      PostFetchingLocation(
        image: image,
        prediction: prediction,
        triage: triage,
      ),
    );

    final position = await _geoService.getCurrentPosition();
    if (isClosed) return;

    if (position == null) {
      emit(PostError('تعذّر تحديد الموقع. تأكد من تفعيل GPS.'));
      emit(PostClassified(image: image, prediction: prediction, triage: triage));
      return;
    }

    _lat = position.latitude;
    _lng = position.longitude;

    if (_geocodingService != null) {
      _district = await _geocodingService.reverseGeocodeDistrict(
        lat: _lat!,
        lng: _lng!,
      );
      if (isClosed) return;
    }

    _nearbyDuplicate = await _repo.findNearbyDuplicate(
      lat: _lat!,
      lng: _lng!,
      category: prediction.label,
    );
    if (isClosed) return;

    emit(
      PostLocationFetched(
        image: image,
        prediction: prediction,
        lat: _lat!,
        lng: _lng!,
        district: _district,
        triage: triage,
        nearbyDuplicate: _nearbyDuplicate,
      ),
    );
  }

  Future<void> confirmDuplicate() async {
    final dup = _nearbyDuplicate;
    final prediction = _activePrediction;
    if (dup == null || prediction == null) return;

    emit(PostLoading());
    try {
      final points = await _repo.upvoteIssue(dup.id);
      if (isClosed) return;
      emit(
        PostDuplicateConfirmed(
          reportLabel: prediction.arabicLabel,
          updatedPoints: points,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(PostError(e is Failure ? e.message : e.toString()));
      if (_pickedImage != null && _lat != null && _lng != null) {
        emit(
          PostLocationFetched(
            image: _pickedImage!,
            prediction: prediction,
            lat: _lat!,
            lng: _lng!,
            district: _district,
            triage: _triageService.evaluate(
              category: prediction.label,
              confidence: prediction.confidence,
              description: _description,
            ),
            nearbyDuplicate: _nearbyDuplicate,
          ),
        );
      }
    }
  }

  Future<void> submit() async {
    final image = _pickedImage;
    final lat = _lat;
    final lng = _lng;

    final currentState = state;
    final prediction = currentState is PostLocationFetched
        ? currentState.prediction
        : _activePrediction;

    if (image == null || lat == null || lng == null || prediction == null) {
      emit(PostError('الصورة والموقع مطلوبان'));
      return;
    }

    final reportLabel = prediction.arabicLabel;
    final reportTitle = prediction.label.toLowerCase();
    final triage = _triageService.evaluate(
      category: reportTitle,
      confidence: prediction.confidence,
      description: _description,
    );
    final aiFeedback = _buildAiFeedback(reportTitle);

    emit(PostLoading());

    final isOnline = _connectivityService == null
        ? true
        : await _connectivityService.hasConnection();
    if (isClosed) return;

    if (!isOnline && _offlineQueue != null) {
      await _queueOffline(
        image: image,
        lat: lat,
        lng: lng,
        title: reportTitle,
        triage: triage,
        aiFeedback: aiFeedback,
      );
      return;
    }

    try {
      final post = await _repo.createPost(
        image: image,
        lat: lat,
        lng: lng,
        title: reportTitle,
        district: _district,
        description: _description,
        severity: triage.severity.name,
        department: triage.departmentAr,
        aiFeedback: aiFeedback,
      );
      if (isClosed) return;
      emit(PostSuccess(post, reportLabel: reportLabel));
    } catch (e, stack) {
      debugPrint('POST ERROR: $e\nSTACK: $stack');
      if (isClosed) return;

      if ((e is NetworkFailure || e is TimeoutFailure) &&
          _offlineQueue != null) {
        await _queueOffline(
          image: image,
          lat: lat,
          lng: lng,
          title: reportTitle,
          triage: triage,
          aiFeedback: aiFeedback,
        );
        return;
      }

      if (e is Failure) {
        emit(PostError(e.message));
      } else {
        emit(PostError(e.toString()));
      }
      // Restore PostLocationFetched so the user keeps their photo & location to retry.
      emit(
        PostLocationFetched(
          image: image,
          prediction: prediction,
          lat: lat,
          lng: lng,
          district: _district,
          triage: triage,
          nearbyDuplicate: _nearbyDuplicate,
        ),
      );
    }
  }

  Future<void> _queueOffline({
    required File image,
    required double lat,
    required double lng,
    required String title,
    required ReportTriageResult triage,
    required Map<String, dynamic>? aiFeedback,
  }) async {
    await _offlineQueue!.enqueue(
      image: image,
      lat: lat,
      lng: lng,
      title: title,
      district: _district,
      description: _description,
      severity: triage.severity.name,
      department: triage.departmentAr,
      aiFeedback: aiFeedback,
    );
    if (isClosed) return;
    emit(PostQueuedOffline(_offlineQueue.pendingCount));
  }

  Map<String, dynamic>? _buildAiFeedback(String selectedLabel) {
    final ai = _aiPrediction;
    if (ai == null && _activePrediction?.isManualOverride == true) {
      return {
        'aiPredictedLabel': 'none',
        'aiConfidence': 0.0,
        'userSelectedLabel': selectedLabel,
        'wasCorrected': true,
      };
    }
    if (ai != null &&
        (_activePrediction?.isManualOverride == true || ai.isBorderline)) {
      return {
        'aiPredictedLabel': ai.label.toLowerCase(),
        'aiConfidence': ai.confidence,
        'userSelectedLabel': selectedLabel,
        'wasCorrected': ai.label.toLowerCase() != selectedLabel,
      };
    }
    return null;
  }

  void reset() {
    _pickedImage = null;
    _aiPrediction = null;
    _activePrediction = null;
    _description = '';
    _lat = null;
    _lng = null;
    _district = 'القاهرة';
    _nearbyDuplicate = null;
    emit(PostInitial());
  }
}
