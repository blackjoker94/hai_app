import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hai_app/core/services/connectivity_service.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/core/services/notification_service.dart';
import 'package:hai_app/features/post/data/local/offline_report_queue.dart';
import 'package:hai_app/features/post/data/repo/post_repo.dart';

class OfflineSyncService {
  final ConnectivityService _connectivity;
  final OfflineReportQueue _queue;
  final PostRepo _postRepo;
  final LocalNotificationService _notifications;
  final FirebaseAuthService? _authService;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  StreamSubscription<dynamic>? _authSubscription;
  bool _isSyncing = false;

  OfflineSyncService(
    this._connectivity,
    this._queue,
    this._postRepo,
    this._notifications, [
    this._authService,
  ]);

  void startListening() {
    _subscription ??= _connectivity.onConnectionChange.listen((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online) {
        syncPendingReports();
      }
    });
    _authSubscription ??= _authService?.authStateChanges.listen((user) {
      if (user != null) {
        syncPendingReports();
      }
    });
    syncPendingReports();
  }

  Future<int> syncPendingReports() async {
    if (_isSyncing) return 0;
    if (_authService != null && !_authService.isLoggedIn) return 0;
    final currentUid = _authService?.currentUserId;

    final pending = _queue.getPending();
    if (pending.isEmpty) return 0;

    final hasInternet = await _connectivity.hasConnection();
    if (!hasInternet) return 0;

    _isSyncing = true;
    int syncedCount = 0;
    try {
      for (final draft in pending) {
        if (draft.ownerUid != null &&
            currentUid != null &&
            draft.ownerUid != currentUid) {
          continue;
        }
        final file = File(draft.imagePath);
        if (!await file.exists()) {
          await _queue.remove(draft);
          continue;
        }
        try {
          await _postRepo.createPost(
            image: file,
            lat: draft.lat,
            lng: draft.lng,
            title: draft.title,
            district: draft.district,
            description: draft.description,
            severity: draft.severity,
            department: draft.department,
            aiFeedback: draft.aiFeedback,
          );
          await _queue.remove(draft);
          syncedCount++;
        } catch (_) {
          // Stop on first transient failure and retry on next connectivity change.
          break;
        }
      }

      if (syncedCount > 0) {
        await _notifications.showNotification(
          title: 'تمت مزامنة البلاغات',
          body: 'تم إرسال $syncedCount بلاغ محفوظ بنجاح.',
        );
      }
      return syncedCount;
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
    await _authSubscription?.cancel();
    _authSubscription = null;
  }
}
