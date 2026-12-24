import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hai_app/features/home/data/models/hero_progress.dart';
import 'package:hai_app/features/leaderboard/data/model/leaderboard_model.dart';

class LeaderboardRemoteDataSource {
  final FirebaseFirestore _firestore;

  LeaderboardRemoteDataSource(this._firestore);

  Future<List<LeaderboardModel>> fetchTop({int limit = 20}) async {
    final snapshot = await _firestore
        .collection('leaderboard')
        .orderBy('points', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs.map(LeaderboardModel.fromFirestore).toList();
  }

  Future<void> upsertUser({
    required String userId,
    required String name,
    required int points,
    String? photoUrl,
  }) async {
    final rank = HeroProgress.fromPoints(points).currentRank;
    await _firestore.collection('leaderboard').doc(userId).set({
      'name': name.trim().isEmpty ? 'مواطن' : name.trim(),
      'points': points < 0 ? 0 : points,
      'rank': rank,
      if (photoUrl != null) 'photoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
