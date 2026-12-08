import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/features/notification/domain/entity/notification_item.dart';
import 'package:hai_app/features/notification/domain/repo/notifications_repository.dart';
import 'package:hai_app/features/notification/presentation/cubit/notifications_cubit.dart';
import 'package:hai_app/features/notification/presentation/cubit/notifications_state.dart';

class _FakeNotificationsRepo implements NotificationsRepository {
  @override
  Future<ApiResult<List<NotificationItem>>> fetchNotifications() async {
    return ApiSuccess([
      NotificationItem(
        id: 'n1',
        text: 'تحديث ١',
        isRead: false,
        createdAt: DateTime(2026, 1, 1),
      ),
      NotificationItem(
        id: 'n2',
        text: 'تحديث ٢',
        isRead: false,
        createdAt: DateTime(2026, 1, 2),
      ),
    ]);
  }

  @override
  Future<void> markAllAsRead(List<String> ids) async {}

  @override
  Future<void> markAsRead(String id) async {}
}

void main() {
  group('NotificationsCubit', () {
    test('loads notifications and supports marking one and all as read', () async {
      final cubit = NotificationsCubit(_FakeNotificationsRepo());
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state, isA<NotificationsLoaded>());
      final loaded1 = cubit.state as NotificationsLoaded;
      expect(loaded1.notifications.length, 2);
      expect(loaded1.notifications.every((n) => !n.isRead), isTrue);

      await cubit.markItemAsRead('n1');
      final loaded2 = cubit.state as NotificationsLoaded;
      expect(loaded2.notifications.firstWhere((n) => n.id == 'n1').isRead, isTrue);
      expect(loaded2.notifications.firstWhere((n) => n.id == 'n2').isRead, isFalse);

      await cubit.markAllAsRead();
      final loaded3 = cubit.state as NotificationsLoaded;
      expect(loaded3.notifications.every((n) => n.isRead), isTrue);
      await cubit.close();
    });
  });
}
