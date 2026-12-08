import 'package:hai_app/features/leaderboard/domain/entity/leaderboard_entry.dart';

sealed class LeaderboardState {
  const LeaderboardState();
}

class LeaderboardInitial extends LeaderboardState {
  const LeaderboardInitial();
}

class LeaderboardLoading extends LeaderboardState {
  const LeaderboardLoading();
}

class LeaderboardLoaded extends LeaderboardState {
  final List<LeaderboardEntry> entries;

  const LeaderboardLoaded(this.entries);
}

class LeaderboardError extends LeaderboardState {
  final String message;

  const LeaderboardError(this.message);
}
