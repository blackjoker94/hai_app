import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/services/connectivity_service.dart';
import 'package:hai_app/core/services/file_service.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/core/services/notification_service.dart';
import 'package:hai_app/core/services/offline_sync_service.dart';
import 'package:hai_app/features/post/data/local/offline_report_draft.dart';
import 'package:hai_app/features/post/data/local/offline_report_queue.dart';
import 'package:hai_app/features/post/data/models/post_model.dart';
import 'package:hai_app/features/post/data/repo/post_repo.dart';

class _FakeConnectivityService extends ConnectivityService {
  bool online = true;

  @override
  Future<bool> hasConnection() async => online;
}

class _FakeAuthService implements FirebaseAuthService {
  String? uid;

  _FakeAuthService(this.uid);

  @override
  bool get isLoggedIn => uid != null;

  @override
  String? get currentUserId => uid;

  @override
  Stream<User?> get authStateChanges => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePostRepo implements PostRepo {
  final List<String> uploadedTitles = [];

  @override
  Future<PostModel> createPost({
    required File image,
    required double lat,
    required double lng,
    required String title,
    String district = 'القاهرة',
    String description = '',
    String severity = 'medium',
    String department = '',
    Map<String, dynamic>? aiFeedback,
  }) async {
    uploadedTitles.add(title);
    return PostModel(
      id: 'post_${uploadedTitles.length}',
      imageUrl: 'https://example.com/a.jpg',
      lat: lat,
      lng: lng,
      creatorId: 'u1',
      userPoints: 25,
      creatorName: 'Test',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeOfflineReportQueue extends OfflineReportQueue {
  final List<OfflineReportDraft> drafts;
  final List<String> removedIds = [];

  _FakeOfflineReportQueue(this.drafts) : super(FileService());

  @override
  List<OfflineReportDraft> getPending() => List.from(drafts);

  @override
  Future<void> remove(OfflineReportDraft draft) async {
    drafts.removeWhere((d) => d.id == draft.id);
    removedIds.add(draft.id);
  }
}

class _NoopNotifications extends LocalNotificationService {
  @override
  Future<void> showNotification({
    required String title,
    required String body,
  }) async {}
}

void main() {
  late Directory tempDir;
  late File tempFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hai_offline_sync_test_');
    tempFile = File('${tempDir.path}/sample.jpg');
    await tempFile.writeAsBytes(const [1, 2, 3]);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  OfflineReportDraft makeDraft({
    required String id,
    required String title,
    required String? ownerUid,
  }) {
    return OfflineReportDraft(
      id: id,
      imagePath: tempFile.path,
      lat: 30.0444,
      lng: 31.2357,
      title: title,
      district: 'المعادي',
      description: '',
      severity: 'medium',
      department: 'هيئة النظافة',
      ownerUid: ownerUid,
      createdAt: DateTime(2026, 1, 1),
    );
  }

  test('does not upload pending drafts when user is logged out', () async {
    final queue = _FakeOfflineReportQueue([
      makeDraft(id: 'd1', title: 'trash', ownerUid: 'user_a'),
    ]);
    final repo = _FakePostRepo();
    final service = OfflineSyncService(
      _FakeConnectivityService(),
      queue,
      repo,
      _NoopNotifications(),
      _FakeAuthService(null),
    );

    final synced = await service.syncPendingReports();

    expect(synced, 0);
    expect(repo.uploadedTitles, isEmpty);
    expect(queue.removedIds, isEmpty);
  });

  test('skips drafts belonging to another user and syncs current user drafts', () async {
    final queue = _FakeOfflineReportQueue([
      makeDraft(id: 'd_other', title: 'road', ownerUid: 'user_b'),
      makeDraft(id: 'd_mine', title: 'flood', ownerUid: 'user_a'),
    ]);
    final repo = _FakePostRepo();
    final service = OfflineSyncService(
      _FakeConnectivityService(),
      queue,
      repo,
      _NoopNotifications(),
      _FakeAuthService('user_a'),
    );

    final synced = await service.syncPendingReports();

    expect(synced, 1);
    expect(repo.uploadedTitles, ['flood']);
    expect(queue.removedIds, ['d_mine']);
    expect(queue.drafts.map((d) => d.id), ['d_other']);
  });
}
