import 'package:equatable/equatable.dart';

class NotificationItem extends Equatable {
  final String id;
  final String text;
  final bool isRead;
  final DateTime createdAt;

  const NotificationItem({
    required this.id,
    required this.text,
    required this.isRead,
    required this.createdAt,
  });

  NotificationItem copyWith({
    String? id,
    String? text,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      text: text ?? this.text,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [id, text, isRead, createdAt];
}
