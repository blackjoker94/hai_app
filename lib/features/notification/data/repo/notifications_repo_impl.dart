import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/core/services/notification_service.dart';
import 'package:hai_app/core/services/report_status_watcher_service.dart';
import 'package:hai_app/features/home/data/models/report_model.dart';
import 'package:hai_app/features/notification/domain/entity/notification_item.dart';
import 'package:hai_app/features/notification/domain/repo/notifications_repository.dart';
import 'package:hai_app/features/report/data/remote/report_remote.dart';
import 'package:hive_flutter/hive_flutter.dart';

class NotificationsRepoImpl implements NotificationsRepository {
  static const _seenStatusesKey = 'seen_report_statuses';
  static const _readIdsKey = 'read_notification_ids';

  final PostsRemoteDataSource _postsDataSource;
  final LocalNotificationService _localNotifications;
  final ReportStatusWatcherService? _statusWatcher;
  final Box? _box;

  NotificationsRepoImpl(
    this._postsDataSource,
    this._localNotifications, {
    Box? box,
    ReportStatusWatcherService? statusWatcher,
  })  : _statusWatcher = statusWatcher,
        _box = box ?? (Hive.isBoxOpen('cached') ? Hive.box('cached') : null);

  @override
  Future<ApiResult<List<NotificationItem>>> fetchNotifications() async {
    try {
      final reports = await _postsDataSource.fetchUserPosts();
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

      final items = <NotificationItem>[];
      final updatedStatuses = <String, String>{...seenStatuses};
      final pendingAlerts = <(String, String)>[];

      for (final report in reports) {
        final notifId = '${report.id}_${report.status}';
        final previousStatus = seenStatuses[report.id];

        if (previousStatus != null && previousStatus != report.status) {
          pendingAlerts.add((
            'تحديث حالة البلاغ',
            '${report.displayTitle}: ${report.status}',
          ));
        }

        updatedStatuses[report.id] = report.status;
        final createdAt = DateTime.tryParse(report.createdAt) ?? DateTime.now();

        items.add(
          NotificationItem(
            id: notifId,
            text: _buildMessage(report),
            isRead: readIds.contains(notifId),
            createdAt: createdAt,
          ),
        );
      }

      await _box?.put(_seenStatusesKey, updatedStatuses);
      _statusWatcher?.refreshUnreadCount(items.map((e) => e.id).toList());
      for (final alert in pendingAlerts) {
        await _localNotifications.showNotification(
          title: alert.$1,
          body: alert.$2,
        );
      }
      return ApiSuccess(items);
    } on Failure catch (f) {
      return ApiFailure(f);
    } catch (e) {
      return ApiFailure(ServerFailure(e.toString()));
    }
  }

  @override
  Future<void> markAsRead(String id) async {
    final readRaw = _box?.get(_readIdsKey);
    final readIds = readRaw is List
        ? readRaw.map((e) => e.toString()).toSet()
        : <String>{};
    final added = readIds.add(id);
    if (!added) return;
    await _box?.put(_readIdsKey, readIds.toList());
    final currentUnread = _statusWatcher?.unreadCount.value ?? 0;
    if (currentUnread > 0) {
      _statusWatcher?.unreadCount.value = currentUnread - 1;
    }
  }

  @override
  Future<void> markAllAsRead(List<String> ids) async {
    final readRaw = _box?.get(_readIdsKey);
    final readIds = readRaw is List
        ? readRaw.map((e) => e.toString()).toSet()
        : <String>{};
    readIds.addAll(ids);
    await _box?.put(_readIdsKey, readIds.toList());
    _statusWatcher?.clearUnreadCount();
  }

  String _buildMessage(Report report) {
    final shortId = report.id.length >= 6
        ? report.id.substring(report.id.length - 6)
        : report.id;
    if (report.isCompleted) {
      return 'مبروك 🥳 تم الانتهاء من بلاغ "${report.displayTitle}" (#$shortId) بنجاح.';
    }
    if (report.status.trim() == 'تحت التصليح') {
      return 'شكوى رقم $shortId: فريق الصيانة يعمل الآن على "${report.displayTitle}".';
    }
    return 'شكوى رقم $shortId: تم استلام بلاغ "${report.displayTitle}" وهو ${report.status}.';
  }
}
