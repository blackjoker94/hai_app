import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/features/leaderboard/domain/entity/leaderboard_entry.dart';
import 'package:hai_app/features/leaderboard/domain/repo/leaderboard_repository.dart';
import 'package:hai_app/features/leaderboard/presentation/cubit/leaderboard_cubit.dart';
import 'package:hai_app/features/leaderboard/presentation/cubit/leaderboard_state.dart';

class _FakeLeaderboardRepo implements LeaderboardRepository {
  bool shouldFail = false;

  @override
  Future<ApiResult<List<LeaderboardEntry>>> fetchLeaderboard({
    int limit = 20,
  }) async {
    if (shouldFail) {
      return const ApiFailure(ServerFailure('فشل التحميل'));
    }
    return const ApiSuccess([
      LeaderboardEntry(
        userId: 'u1',
        name: 'أحمد',
        points: 250,
        rankTitle: 'بطل',
        position: 1,
      ),
      LeaderboardEntry(
        userId: 'u2',
        name: 'سارة',
        points: 120,
        rankTitle: 'مساعد',
        position: 2,
      ),
    ]);
  }

  @override
  Future<void> syncUserEntry({
    required String userId,
    required String name,
    required int points,
    String? photoUrl,
  }) async {}
}

void main() {
  group('LeaderboardCubit', () {
    test('emits LeaderboardLoaded with ranked entries on success', () async {
      final cubit = LeaderboardCubit(_FakeLeaderboardRepo());
      await cubit.loadLeaderboard();

      expect(cubit.state, isA<LeaderboardLoaded>());
      final loaded = cubit.state as LeaderboardLoaded;
      expect(loaded.entries.length, 2);
      expect(loaded.entries.first.position, 1);
      await cubit.close();
    });

    test('emits LeaderboardError on failure', () async {
      final repo = _FakeLeaderboardRepo()..shouldFail = true;
      final cubit = LeaderboardCubit(repo);
      await cubit.loadLeaderboard();

      expect(cubit.state, isA<LeaderboardError>());
      expect((cubit.state as LeaderboardError).message, 'فشل التحميل');
      await cubit.close();
    });
  });
}
