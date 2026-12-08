import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/features/notification/domain/entity/notification_item.dart';

abstract class NotificationsRepository {
  Future<ApiResult<List<NotificationItem>>> fetchNotifications();
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead(List<String> ids);
}
