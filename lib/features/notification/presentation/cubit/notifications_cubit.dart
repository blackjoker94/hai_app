import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hai_app/features/notification/domain/entity/notification_item.dart';
import 'package:hai_app/features/notification/domain/repo/notifications_repository.dart';
import 'package:hai_app/features/notification/presentation/cubit/notifications_state.dart';

class NotificationsCubit extends Cubit<NotificationsState> {
  final NotificationsRepository _repo;
  List<NotificationItem> _notifications = [];

  NotificationsCubit(this._repo) : super(const NotificationsLoading()) {
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    emit(const NotificationsLoading());
    final result = await _repo.fetchNotifications();
    if (isClosed) return;

    result.fold(
      (failure) => emit(NotificationsError(failure.message)),
      (items) {
        _notifications = items;
        emit(NotificationsLoaded(List.unmodifiable(_notifications)));
      },
    );
  }

  Future<void> markAllAsRead() async {
    if (_notifications.isEmpty) return;
    _notifications =
        _notifications.map((n) => n.copyWith(isRead: true)).toList();
    emit(NotificationsLoaded(List.unmodifiable(_notifications)));
    await _repo.markAllAsRead(_notifications.map((n) => n.id).toList());
  }

  Future<void> markItemAsRead(String notificationId) async {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index == -1 || _notifications[index].isRead) return;
    _notifications = _notifications.map((n) {
      if (n.id == notificationId) {
        return n.copyWith(isRead: true);
      }
      return n;
    }).toList();
    emit(NotificationsLoaded(List.unmodifiable(_notifications)));
    await _repo.markAsRead(notificationId);
  }
}
