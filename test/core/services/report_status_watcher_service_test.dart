import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/core/services/notification_service.dart';
import 'package:hai_app/core/services/report_status_watcher_service.dart';
import 'package:hai_app/features/home/data/models/report_model.dart';
import 'package:hai_app/features/notification/data/repo/notifications_repo_impl.dart';
import 'package:hai_app/features/report/data/remote/report_remote.dart';
import 'package:hive_flutter/hive_flutter.dart';

class _FakeFirestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthService implements FirebaseAuthService {
  @override
  String? get currentUserId => 'u1';

  @override
  Stream<User?> get authStateChanges => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingNotifications extends LocalNotificationService {
  final List<(String, String)> shown = [];
  Completer<void>? gate;

  @override
  Future<void> showNotification({
    required String title,
    required String body,
  }) async {
    shown.add((title, body));
    if (gate != null) {
      await gate!.future;
    }
  }
}

class _FakePostsRemote implements PostsRemoteDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBox implements Box<dynamic> {
  final Map<dynamic, dynamic> store = {};

  @override
  dynamic get(dynamic key, {dynamic defaultValue}) =>
      store.containsKey(key) ? store[key] : defaultValue;

  @override
  Future<void> put(dynamic key, dynamic value) async {
    store[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('processReportsSnapshot counts unread items and alerts on status change', () async {
    final notifications = _RecordingNotifications();
    final box = _FakeBox();
    final service = ReportStatusWatcherService(
      _FakeFirestore(),
      _FakeAuthService(),
      notifications,
      box: box,
    );

    const initial = Report(
      id: 'r1',
      rawTitle: 'trash',
      imageUrl: '',
      status: 'قيد المراجعه',
      createdAt: '2026-09-01T10:00:00Z',
    );
    final unread1 = await service.processReportsSnapshot([initial]);
    expect(unread1, 1);
    expect(service.unreadCount.value, 1);
    expect(notifications.shown, isEmpty);

    const updated = Report(
      id: 'r1',
      rawTitle: 'trash',
      imageUrl: '',
      status: 'تم التصليح',
      createdAt: '2026-09-01T10:00:00Z',
    );
    final unread2 = await service.processReportsSnapshot([updated]);
    expect(unread2, 1);
    expect(notifications.shown.length, 1);
    expect(notifications.shown.first.$2, contains('تم التصليح'));

    await box.put('read_notification_ids', ['r1_تم التصليح']);
    final unread3 = await service.processReportsSnapshot([updated]);
    expect(unread3, 0);
    expect(service.unreadCount.value, 0);

    await service.dispose();
  });

  test('markAsRead decrements unreadCount only once for the same notification id', () async {
    final notifications = _RecordingNotifications();
    final box = _FakeBox();
    final watcher = ReportStatusWatcherService(
      _FakeFirestore(),
      _FakeAuthService(),
      notifications,
      box: box,
    );
    watcher.unreadCount.value = 2;

    final repo = NotificationsRepoImpl(
      _FakePostsRemote(),
      notifications,
      box: box,
      statusWatcher: watcher,
    );

    await repo.markAsRead('r1_تم التصليح');
    expect(watcher.unreadCount.value, 1);

    await repo.markAsRead('r1_تم التصليح');
    expect(watcher.unreadCount.value, 1);

    await watcher.dispose();
  });

  test('overlapping processReportsSnapshot calls emit only one notification', () async {
    final gate = Completer<void>();
    final notifications = _RecordingNotifications()..gate = gate;
    final box = _FakeBox();
    final service = ReportStatusWatcherService(
      _FakeFirestore(),
      _FakeAuthService(),
      notifications,
      box: box,
    );

    const initial = Report(
      id: 'r1',
      rawTitle: 'trash',
      imageUrl: '',
      status: 'قيد المراجعه',
      createdAt: '2026-09-01T10:00:00Z',
    );
    await service.processReportsSnapshot([initial]);

    const updated = Report(
      id: 'r1',
      rawTitle: 'trash',
      imageUrl: '',
      status: 'تم التصليح',
      createdAt: '2026-09-01T10:00:00Z',
    );

    final f1 = service.processReportsSnapshot([updated]);
    final f2 = service.processReportsSnapshot([updated]);
    gate.complete();
    await Future.wait([f1, f2]);

    expect(notifications.shown.length, 1);
    await service.dispose();
  });
}
