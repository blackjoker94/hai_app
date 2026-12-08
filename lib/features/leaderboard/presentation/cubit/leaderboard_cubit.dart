import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hai_app/features/leaderboard/domain/repo/leaderboard_repository.dart';
import 'package:hai_app/features/leaderboard/presentation/cubit/leaderboard_state.dart';

class LeaderboardCubit extends Cubit<LeaderboardState> {
  final LeaderboardRepository _repo;

  LeaderboardCubit(this._repo) : super(const LeaderboardInitial());

  Future<void> loadLeaderboard({int limit = 20}) async {
    emit(const LeaderboardLoading());
    final result = await _repo.fetchLeaderboard(limit: limit);
    if (isClosed) return;

    result.fold(
      (failure) => emit(LeaderboardError(failure.message)),
      (entries) => emit(LeaderboardLoaded(entries)),
    );
  }
}
