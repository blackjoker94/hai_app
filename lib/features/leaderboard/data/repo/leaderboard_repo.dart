import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/core/network/errors/error_mapper.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/features/leaderboard/data/remote/leaderboard_remote.dart';
import 'package:hai_app/features/leaderboard/domain/entity/leaderboard_entry.dart';
import 'package:hai_app/features/leaderboard/domain/repo/leaderboard_repository.dart';

class LeaderboardRepoImpl implements LeaderboardRepository {
  final LeaderboardRemoteDataSource _remote;

  LeaderboardRepoImpl(this._remote);

  @override
  Future<ApiResult<List<LeaderboardEntry>>> fetchLeaderboard({
    int limit = 20,
  }) async {
    try {
      final models = await _remote.fetchTop(limit: limit);
      final entries = <LeaderboardEntry>[
        for (int i = 0; i < models.length; i++) models[i].toEntity(i + 1),
      ];
      return ApiSuccess(entries);
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } catch (e) {
      return ApiFailure(ServerFailure('تعذّر تحميل لوحة المتصدرين: $e'));
    }
  }

  @override
  Future<void> syncUserEntry({
    required String userId,
    required String name,
    required int points,
    String? photoUrl,
  }) async {
    try {
      await _remote.upsertUser(
        userId: userId,
        name: name,
        points: points,
        photoUrl: photoUrl,
      );
    } catch (_) {
      // Best-effort sync; do not fail core flows if leaderboard sync fails offline.
    }
  }
}
