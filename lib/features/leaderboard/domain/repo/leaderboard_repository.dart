import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/features/leaderboard/domain/entity/leaderboard_entry.dart';

abstract class LeaderboardRepository {
  Future<ApiResult<List<LeaderboardEntry>>> fetchLeaderboard({int limit = 20});

  Future<void> syncUserEntry({
    required String userId,
    required String name,
    required int points,
    String? photoUrl,
  });
}
