import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hai_app/features/home/data/models/hero_progress.dart';
import 'package:hai_app/features/leaderboard/domain/entity/leaderboard_entry.dart';

class LeaderboardModel {
  final String userId;
  final String name;
  final int points;
  final String rank;
  final String? photoUrl;
  final bool isVerified;

  const LeaderboardModel({
    required this.userId,
    required this.name,
    required this.points,
    required this.rank,
    this.photoUrl,
    this.isVerified = false,
  });

  factory LeaderboardModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final pts = (data['points'] as num?)?.toInt() ?? 0;
    final rank = data['rank'] as String? ?? HeroProgress.fromPoints(pts).currentRank;
    final rawPhoto = (data['photoUrl'] as String?)?.trim();
    return LeaderboardModel(
      userId: doc.id,
      name: (data['name'] as String?)?.trim().isNotEmpty == true
          ? data['name'] as String
          : 'مواطن',
      points: pts,
      rank: rank,
      photoUrl: (rawPhoto != null && rawPhoto.isNotEmpty) ? rawPhoto : null,
      isVerified: data['isVerified'] as bool? ?? false,
    );
  }

  LeaderboardEntry toEntity(int position) => LeaderboardEntry(
        userId: userId,
        name: name,
        points: points,
        rankTitle: rank,
        position: position,
        photoUrl: photoUrl,
        isVerified: isVerified,
      );
}
