import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/core/services/notification_service.dart';
import 'package:hai_app/features/home/data/models/report_model.dart';
import 'package:hive_flutter/hive_flutter.dart';

class ReportStatusWatcherService {
  static const _seenStatusesKey = 'seen_report_statuses';
  static const _readIdsKey = 'read_notification_ids';

  final FirebaseFirestore _firestore;
  final FirebaseAuthService _authService;
  final LocalNotificationService _localNotifications;
  final Box? _box;

  final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);
  StreamSubscription<dynamic>? _authSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _postsSubscription;

  ReportStatusWatcherService(
    this._firestore,
    this._authService,
    this._localNotifications, {
    Box? box,
  }) : _box = box ?? (Hive.isBoxOpen('cached') ? Hive.box('cached') : null);

  void startListening() {
    _authSubscription ??= _authService.authStateChanges.listen((user) {
      if (user == null) {
        _cancelPostsSubscription();
        clearUnreadCount();
      } else {
        _subscribeToUserPosts(user.uid);
      }
    });

    final uid = _authService.currentUserId;
    if (uid != null && _postsSubscription == null) {
      _subscribeToUserPosts(uid);
    }
  }

  void _subscribeToUserPosts(String uid) {
    _cancelPostsSubscription();
    _postsSubscription = _firestore
        .collection('posts')
        .where('creatorId', isEqualTo: uid)
        .snapshots()
        .listen(
      (snapshot) {
        final reports = snapshot.docs.map(Report.fromFirestore).toList();
        unawaited(processReportsSnapshot(reports));
      },
      onError: (Object error) {
        debugPrint('[ReportStatusWatcherService] Snapshot error: $error');
      },
    );
  }

  @visibleForTesting
  Future<int> processReportsSnapshot(List<Report> reports) async {
    final seenRaw = _box?.get(_seenStatusesKey);
    final seenStatuses = seenRaw is Map
        ? Map<String, String>.from(
            seenRaw.map((k, v) => MapEntry(k.toString(), v.toString())),
          )
        : <String, String>{};

    final readRaw = _box?.get(_readIdsKey);
    final readIds = readRaw is List
        ? readRaw.map((e) => e.toString()).toSet()
        : <String>{};

    final updatedStatuses = <String, String>{...seenStatuses};
    final pendingAlerts = <(String, String)>[];
    var unread = 0;

    for (final report in reports) {
      final previousStatus = seenStatuses[report.id];
      if (previousStatus != null && previousStatus != report.status) {
        pendingAlerts.add((
          'تحديث حالة البلاغ',
          '${report.displayTitle}: ${report.status}',
        ));
      }
      updatedStatuses[report.id] = report.status;

      final notifId = '${report.id}_${report.status}';
      if (!readIds.contains(notifId)) {
        unread++;
      }
    }

    await _box?.put(_seenStatusesKey, updatedStatuses);
    unreadCount.value = unread;
    for (final alert in pendingAlerts) {
      await _localNotifications.showNotification(
        title: alert.$1,
        body: alert.$2,
      );
    }
    return unread;
  }

  void refreshUnreadCount(List<String> notificationIds) {
    final readRaw = _box?.get(_readIdsKey);
    final readIds = readRaw is List
        ? readRaw.map((e) => e.toString()).toSet()
        : <String>{};
    unreadCount.value =
        notificationIds.where((id) => !readIds.contains(id)).length;
  }

  void clearUnreadCount() {
    unreadCount.value = 0;
  }

  void _cancelPostsSubscription() {
    unawaited(_postsSubscription?.cancel());
    _postsSubscription = null;
  }

  Future<void> dispose() async {
    await _authSubscription?.cancel();
    _authSubscription = null;
    await _postsSubscription?.cancel();
    _postsSubscription = null;
    unreadCount.dispose();
  }
}
