import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/core/services/geo_service.dart';
import 'package:hai_app/features/map/domain/entity/map_issue.dart';
import 'package:hai_app/features/map/domain/repo/issue_map_repository.dart';
import 'package:hai_app/features/map/presentation/cubit/issue_map_state.dart';

class IssueMapCubit extends Cubit<IssueMapState> {
  final IssueMapRepository _repo;
  final GeoService? _geoService;
  final FirebaseAuthService? _authService;

  IssueMapCubit(
    this._repo, {
    GeoService? geoService,
    FirebaseAuthService? authService,
  })  : _geoService = geoService,
        _authService = authService,
        super(const IssueMapLoading());

  Future<void> loadIssues() async {
    emit(const IssueMapLoading());

    double? userLat;
    double? userLng;
    try {
      final pos = await _geoService?.getLastKnownPosition();
      userLat = pos?.latitude;
      userLng = pos?.longitude;
    } catch (_) {
      // Best-effort location lookup for centering the map.
    }

    final result = await _repo.fetchActiveIssues();
    if (isClosed) return;

    result.fold(
      (failure) => emit(IssueMapError(failure.message)),
      (issues) => emit(
        IssueMapLoaded(
          allIssues: issues,
          userLat: userLat,
          userLng: userLng,
        ),
      ),
    );
  }

  void setCategoryFilter(String category) {
    final current = state;
    if (current is! IssueMapLoaded) return;
    emit(
      current.copyWith(
        selectedCategory: category.trim().toLowerCase(),
        clearFeedback: true,
      ),
    );
  }

  void setSeverityFilter(String severity) {
    final current = state;
    if (current is! IssueMapLoaded) return;
    emit(
      current.copyWith(
        selectedSeverity: severity.trim().toLowerCase(),
        clearFeedback: true,
      ),
    );
  }

  Future<void> upvoteIssue(MapIssue issue) async {
    final current = state;
    if (current is! IssueMapLoaded || current.upvotingIssueId != null) return;

    final currentUid = _authService?.currentUserId;
    if (currentUid != null && issue.hasUserUpvoted(currentUid)) {
      emit(
        current.copyWith(
          feedbackMessage: 'لقد أكدت هذه المشكلة مسبقًا',
          isErrorFeedback: true,
        ),
      );
      return;
    }

    emit(
      current.copyWith(
        upvotingIssueId: issue.id,
        clearFeedback: true,
      ),
    );

    final result = await _repo.upvoteIssue(issue.id);
    if (isClosed) return;

    final latest = state;
    if (latest is! IssueMapLoaded) return;

    result.fold(
      (failure) => emit(
        latest.copyWith(
          clearUpvoting: true,
          feedbackMessage: failure.message,
          isErrorFeedback: true,
        ),
      ),
      (_) {
        final updatedIssues = latest.allIssues.map((item) {
          if (item.id != issue.id) return item;
          final nextUpvotedBy = <String>[
            ...item.upvotedBy,
            if (currentUid != null && !item.upvotedBy.contains(currentUid))
              currentUid,
          ];
          return item.copyWith(
            upvotes: item.upvotes + 1,
            upvotedBy: nextUpvotedBy,
          );
        }).toList();

        emit(
          latest.copyWith(
            allIssues: updatedIssues,
            clearUpvoting: true,
            feedbackMessage: 'تم تأكيد المشكلة بنجاح (+10 نقاط)',
            isErrorFeedback: false,
          ),
        );
      },
    );
  }
}
