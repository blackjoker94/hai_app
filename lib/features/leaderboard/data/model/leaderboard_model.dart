import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hai_app/features/home/data/models/hero_progress.dart';
import 'package:hai_app/features/leaderboard/domain/entity/leaderboard_entry.dart';

class LeaderboardModel {
  final String userId;
  final String name;
  final int points;
  final String rank;

  const LeaderboardModel({
    required this.userId,
    required this.name,
    required this.points,
    required this.rank,
  });

  factory LeaderboardModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final pts = (data['points'] as num?)?.toInt() ?? 0;
    final rank = data['rank'] as String? ?? HeroProgress.fromPoints(pts).currentRank;
    return LeaderboardModel(
      userId: doc.id,
      name: (data['name'] as String?)?.trim().isNotEmpty == true
          ? data['name'] as String
          : 'مواطن',
      points: pts,
      rank: rank,
    );
  }

  LeaderboardEntry toEntity(int position) => LeaderboardEntry(
        userId: userId,
        name: name,
        points: points,
        rankTitle: rank,
        position: position,
      );
}
