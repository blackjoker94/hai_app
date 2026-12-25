import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hai_app/core/di/injection.dart';
import 'package:hai_app/core/l10n/app_strings.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/styling/app_text.dart';
import 'package:hai_app/core/styling/app_text_styles.dart';
import 'package:hai_app/core/widgets/user_avatar.dart';
import 'package:hai_app/core/widgets/verified_badge.dart';
import 'package:hai_app/features/home/data/models/hero_progress.dart';
import 'package:hai_app/features/leaderboard/domain/entity/leaderboard_entry.dart';
import 'package:hai_app/features/leaderboard/presentation/cubit/leaderboard_cubit.dart';
import 'package:hai_app/features/leaderboard/presentation/cubit/leaderboard_state.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final currentUid = getIt.isRegistered<FirebaseAuthService>()
        ? getIt<FirebaseAuthService>().currentUserId
        : null;

    return BlocProvider(
      create: (_) => getIt<LeaderboardCubit>()..loadLeaderboard(),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).cardColor,
          elevation: 0,
          centerTitle: true,
          title: AppText.h1(s.leaderboard, fullWidth: false),
        ),
        body: BlocBuilder<LeaderboardCubit, LeaderboardState>(
          builder: (context, state) {
            return switch (state) {
              LeaderboardInitial() || LeaderboardLoading() => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              LeaderboardError(:final message) => Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.w),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(message, textAlign: TextAlign.center),
                        SizedBox(height: 16.h),
                        ElevatedButton(
                          onPressed: () => context
                              .read<LeaderboardCubit>()
                              .loadLeaderboard(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                          ),
                          child: Text(
                            s.retry,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              LeaderboardLoaded(:final entries) => entries.isEmpty
                  ? Center(
                      child: AppText.h2(
                        s.isEnglish
                            ? 'No heroes ranked yet'
                            : 'لا يوجد متصدرون حتى الآن',
                        color: AppColors.x3,
                        fullWidth: false,
                      ),
                    )
                  : RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () =>
                          context.read<LeaderboardCubit>().loadLeaderboard(),
                      child: ListView.builder(
                        padding: EdgeInsets.all(16.w),
                        itemCount: entries.length,
                        itemBuilder: (context, index) => _LeaderboardTile(
                          entry: entries[index],
                          isCurrentUser: entries[index].userId == currentUid,
                          pointsLabel: s.points,
                          isEnglish: s.isEnglish,
                        ),
                      ),
                    ),
            };
          },
        ),
      ),
    );
  }
}

class _LeaderboardTile extends StatelessWidget {
  final LeaderboardEntry entry;
  final bool isCurrentUser;
  final String pointsLabel;
  final bool isEnglish;

  const _LeaderboardTile({
    required this.entry,
    required this.isCurrentUser,
    required this.pointsLabel,
    required this.isEnglish,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = switch (entry.position) {
      1 => const Color(0xFFFFB800),
      2 => const Color(0xFF9E9E9E),
      3 => const Color(0xFFCD7F32),
      _ => AppColors.primary.withValues(alpha: 0.15),
    };

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? AppColors.primary.withValues(alpha: 0.12)
            : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: isCurrentUser ? AppColors.primary : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18.r,
            backgroundColor: badgeColor,
            child: Text(
              '${entry.position}',
              style: TextStyle(
                color: entry.position <= 3 ? Colors.white : AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SizedBox(width: 10.w),
          UserAvatar(
            photoUrl: entry.photoUrl,
            radius: 18.r,
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.name,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.x1(
                          color: Theme.of(context).colorScheme.onSurface,
                        ).copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (entry.isVerified) ...[
                      SizedBox(width: 4.w),
                      const VerifiedBadge(size: 16),
                    ],
                  ],
                ),
                Text(
                  HeroProgress.localizedRank(
                    entry.rankTitle,
                    isEnglish: isEnglish,
                  ),
                  style: AppTextStyles.x3(color: AppColors.x3),
                ),
              ],
            ),
          ),
          Text(
            '${entry.points} $pointsLabel',
            style: AppTextStyles.x1(color: AppColors.primary)
                .copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
