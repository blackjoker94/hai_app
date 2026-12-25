import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/features/map/domain/entity/map_issue.dart';
import 'package:hai_app/features/map/domain/repo/issue_map_repository.dart';
import 'package:hai_app/features/map/presentation/cubit/issue_map_cubit.dart';
import 'package:hai_app/features/map/presentation/cubit/issue_map_state.dart';

class _FakeIssueMapRepo implements IssueMapRepository {
  List<MapIssue> issues;
  int upvoteCalls = 0;
  Completer<ApiResult<int>>? pendingUpvote;

  _FakeIssueMapRepo(this.issues);

  @override
  Future<ApiResult<List<MapIssue>>> fetchActiveIssues() async {
    return ApiSuccess(List.from(issues));
  }

  @override
  Future<ApiResult<int>> upvoteIssue(String issueId) async {
    upvoteCalls++;
    if (pendingUpvote != null) {
      return pendingUpvote!.future;
    }
    return const ApiSuccess(35);
  }
}

class _FakeAuthService implements FirebaseAuthService {
  final String? uid;

  _FakeAuthService(this.uid);

  @override
  String? get currentUserId => uid;

  @override
  bool get isLoggedIn => uid != null;

  @override
  Stream<User?> get authStateChanges => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const trashIssue = MapIssue(
    id: 'i1',
    category: 'trash',
    title: 'trash',
    district: 'المعادي',
    lat: 30.0,
    lng: 31.2,
    status: 'قيد المراجعه',
    severity: 'low',
    upvotes: 1,
    upvotedBy: ['other'],
  );
  const floodIssue = MapIssue(
    id: 'i2',
    category: 'flood',
    title: 'flood',
    district: 'مدينة نصر',
    lat: 30.05,
    lng: 31.3,
    status: 'تحت التصليح',
    severity: 'critical',
    upvotes: 3,
    upvotedBy: ['u1'],
  );

  test('loads active issues into IssueMapLoaded', () async {
    final cubit = IssueMapCubit(
      _FakeIssueMapRepo([trashIssue, floodIssue]),
      authService: _FakeAuthService('u1'),
    );

    await cubit.loadIssues();

    expect(cubit.state, isA<IssueMapLoaded>());
    expect((cubit.state as IssueMapLoaded).allIssues.length, 2);
    await cubit.close();
  });

  test('filters issues by category and severity', () async {
    final cubit = IssueMapCubit(
      _FakeIssueMapRepo([trashIssue, floodIssue]),
      authService: _FakeAuthService('u1'),
    );
    await cubit.loadIssues();

    cubit.setCategoryFilter('trash');
    expect(
      (cubit.state as IssueMapLoaded).filteredIssues.map((e) => e.id),
      ['i1'],
    );

    cubit.setSeverityFilter('critical');
    expect((cubit.state as IssueMapLoaded).filteredIssues, isEmpty);

    cubit.setCategoryFilter('all');
    expect(
      (cubit.state as IssueMapLoaded).filteredIssues.map((e) => e.id),
      ['i2'],
    );
    await cubit.close();
  });

  test('upvotes issue once and appends current user id', () async {
    final repo = _FakeIssueMapRepo([trashIssue]);
    final cubit = IssueMapCubit(repo, authService: _FakeAuthService('u1'));
    await cubit.loadIssues();

    await cubit.upvoteIssue(trashIssue);

    final loaded = cubit.state as IssueMapLoaded;
    expect(repo.upvoteCalls, 1);
    expect(loaded.allIssues.first.upvotes, 2);
    expect(loaded.allIssues.first.hasUserUpvoted('u1'), isTrue);
    expect(loaded.isErrorFeedback, isFalse);
    await cubit.close();
  });

  test('blocks duplicate upvote by same user with error feedback', () async {
    final repo = _FakeIssueMapRepo([floodIssue]);
    final cubit = IssueMapCubit(repo, authService: _FakeAuthService('u1'));
    await cubit.loadIssues();

    await cubit.upvoteIssue(floodIssue);

    final loaded = cubit.state as IssueMapLoaded;
    expect(repo.upvoteCalls, 0);
    expect(loaded.isErrorFeedback, isTrue);
    await cubit.close();
  });

  test('preserves filter change made while upvoteIssue is awaiting', () async {
    final completer = Completer<ApiResult<int>>();
    final repo = _FakeIssueMapRepo([trashIssue, floodIssue])
      ..pendingUpvote = completer;
    final cubit = IssueMapCubit(repo, authService: _FakeAuthService('u1'));
    await cubit.loadIssues();

    final upvoteFuture = cubit.upvoteIssue(trashIssue);
    cubit.setCategoryFilter('flood');
    completer.complete(const ApiSuccess(35));
    await upvoteFuture;

    final loaded = cubit.state as IssueMapLoaded;
    expect(loaded.selectedCategory, 'flood');
    expect(
      loaded.allIssues.firstWhere((e) => e.id == 'i1').upvotes,
      2,
    );
    await cubit.close();
  });
}
