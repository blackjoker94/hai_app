import 'dart:io';
import 'package:hai_app/core/services/report_triage_service.dart';
import 'package:hai_app/features/post/data/models/post_model.dart';
import 'package:hai_app/features/post/data/models/prediction_result.dart';
import 'package:hai_app/features/post/data/repo/post_repo.dart';

enum LocationBlockReason {
  serviceOff,
  permissionDenied,
  permissionPermanentlyDenied,
}

abstract class PostState {}

class PostInitial extends PostState {}

class PostLocationDisabled extends PostState {
  final LocationBlockReason reason;
  PostLocationDisabled({required this.reason});
}

class PostClassifying extends PostState {
  final File image;
  PostClassifying(this.image);
}

class PostClassified extends PostState {
  final File image;
  final PredictionResult prediction;
  final ReportTriageResult? triage;
  PostClassified({
    required this.image,
    required this.prediction,
    this.triage,
  });
}

class PostClassificationFailed extends PostState {
  final File? image;
  PostClassificationFailed({this.image});
}

class PostFetchingLocation extends PostState {
  final File image;
  final PredictionResult prediction;
  final ReportTriageResult? triage;
  PostFetchingLocation({
    required this.image,
    required this.prediction,
    this.triage,
  });
}

class PostLocationFetched extends PostState {
  final File image;
  final PredictionResult prediction;
  final double lat;
  final double lng;
  final String district;
  final ReportTriageResult? triage;
  final NearbyDuplicateIssue? nearbyDuplicate;

  PostLocationFetched({
    required this.image,
    required this.prediction,
    required this.lat,
    required this.lng,
    this.district = 'القاهرة',
    this.triage,
    this.nearbyDuplicate,
  });
}

class PostLoading extends PostState {}

class PostSuccess extends PostState {
  final PostModel post;
  final String reportLabel;
  PostSuccess(this.post, {required this.reportLabel});
}

class PostDuplicateConfirmed extends PostState {
  final String reportLabel;
  final int updatedPoints;
  PostDuplicateConfirmed({
    required this.reportLabel,
    required this.updatedPoints,
  });
}

class PostQueuedOffline extends PostState {
  final int pendingCount;
  PostQueuedOffline(this.pendingCount);
}

class PostError extends PostState {
  final String message;
  PostError(this.message);
}
