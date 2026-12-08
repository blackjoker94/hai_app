import 'package:equatable/equatable.dart';

class LeaderboardEntry extends Equatable {
  final String userId;
  final String name;
  final int points;
  final String rankTitle;
  final int position;

  const LeaderboardEntry({
    required this.userId,
    required this.name,
    required this.points,
    required this.rankTitle,
    required this.position,
  });

  @override
  List<Object?> get props => [userId, name, points, rankTitle, position];
}
