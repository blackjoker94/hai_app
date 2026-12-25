import 'package:hai_app/features/map/domain/entity/map_issue.dart';

sealed class IssueMapState {
  const IssueMapState();
}

class IssueMapLoading extends IssueMapState {
  const IssueMapLoading();
}

class IssueMapLoaded extends IssueMapState {
  final List<MapIssue> allIssues;
  final String selectedCategory;
  final String selectedSeverity;
  final String? upvotingIssueId;
  final String? feedbackMessage;
  final bool isErrorFeedback;
  final double? userLat;
  final double? userLng;

  const IssueMapLoaded({
    required this.allIssues,
    this.selectedCategory = 'all',
    this.selectedSeverity = 'all',
    this.upvotingIssueId,
    this.feedbackMessage,
    this.isErrorFeedback = false,
    this.userLat,
    this.userLng,
  });

  List<MapIssue> get filteredIssues {
    return allIssues.where((issue) {
      final matchesCategory = selectedCategory == 'all' ||
          issue.category.trim().toLowerCase() == selectedCategory;
      final matchesSeverity = selectedSeverity == 'all' ||
          issue.severity.trim().toLowerCase() == selectedSeverity;
      return matchesCategory && matchesSeverity;
    }).toList();
  }

  IssueMapLoaded copyWith({
    List<MapIssue>? allIssues,
    String? selectedCategory,
    String? selectedSeverity,
    String? upvotingIssueId,
    bool clearUpvoting = false,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? isErrorFeedback,
    double? userLat,
    double? userLng,
  }) {
    return IssueMapLoaded(
      allIssues: allIssues ?? this.allIssues,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedSeverity: selectedSeverity ?? this.selectedSeverity,
      upvotingIssueId:
          clearUpvoting ? null : (upvotingIssueId ?? this.upvotingIssueId),
      feedbackMessage:
          clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
      isErrorFeedback: isErrorFeedback ?? this.isErrorFeedback,
      userLat: userLat ?? this.userLat,
      userLng: userLng ?? this.userLng,
    );
  }
}

class IssueMapError extends IssueMapState {
  final String message;

  const IssueMapError(this.message);
}
