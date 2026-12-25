// lib/features/home/presentation/home_screen.dart

import 'package:easy_stepper/easy_stepper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hai_app/core/helpers/route_names.dart';
import 'package:hai_app/core/l10n/app_strings.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/styling/app_images.dart';
import 'package:hai_app/core/styling/app_padding.dart';
import 'package:hai_app/core/styling/app_text.dart';
import 'package:hai_app/core/styling/app_text_styles.dart';
import 'package:hai_app/core/widgets/user_avatar.dart';
import 'package:hai_app/core/widgets/verified_badge.dart';
import 'package:hai_app/features/home/data/models/city_news.dart';
import 'package:hai_app/features/home/data/models/hero_progress.dart';
import 'package:hai_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:hai_app/features/home/presentation/cubit/home_state.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      body: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          if (state.status == HomeStatus.loading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          if (state.status == HomeStatus.failure) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    s.isEnglish ? 'Something went wrong' : 'حدث خطأ ما',
                    style: AppTextStyles.h2(color: onSurface),
                  ),
                  SizedBox(height: 16.h),
                  ElevatedButton(
                    onPressed: () => context.read<HomeCubit>().loadHomeData(),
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
            );
          }
          if (state.status == HomeStatus.success && state.hero != null) {
            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () =>
                  context.read<HomeCubit>().loadHomeData(isRefresh: true),
              child: ListView(
                padding: EdgeInsets.only(bottom: 110.h),
                children: [
                  _buildHeaderSection(context, state),
                  _buildHeroProgressSection(context, state.hero!),
                  _buildReportsSection(context, state),
                  _buildCityNewsSection(context, state.news),
                ],
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildHeaderSection(BuildContext context, HomeState state) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          UserAvatar(
            photoUrl: state.userPhotoUrl,
            radius: 30,
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: AppText.h2(
                        '${s.welcome} ${state.userName}',
                        fullWidth: false,
                      ),
                    ),
                    if (state.isVerified) ...[
                      SizedBox(width: 6.w),
                      const VerifiedBadge(size: 18),
                    ],
                  ],
                ),
                AppText.x2(
                  state.userAddress,
                  color: AppColors.primary,
                  fullWidth: false,
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () async {
              await Navigator.pushNamed(context, RouteNames.issueMap);
              if (!context.mounted) return;
              context.read<HomeCubit>().loadHomeData(isRefresh: true);
            },
            child: Container(
              width: 36.w,
              height: 36.h,
              decoration: BoxDecoration(
                color: theme.cardColor,
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.2),
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.map_outlined,
                size: 20.r,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          GestureDetector(
            onTap: () {
              Navigator.pushNamed(context, RouteNames.notifications);
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 36.w,
                  height: 36.h,
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.2),
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: SvgPicture.asset(
                    AppImages.notifications,
                    fit: BoxFit.scaleDown,
                    colorFilter: ColorFilter.mode(
                      theme.colorScheme.onSurface,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
                if (state.unreadNotificationsCount > 0)
                  PositionedDirectional(
                    top: -4,
                    end: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.redError,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: theme.scaffoldBackgroundColor,
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        state.unreadNotificationsCount > 9
                            ? '9+'
                            : '${state.unreadNotificationsCount}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroProgressSection(BuildContext context, HeroProgress hero) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.dividerColor.withValues(alpha: 0.15),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primary.withValues(alpha: 0.4),
              theme.cardColor,
            ],
            stops: const [0, 0.5],
          ),
        ),
        padding: AppPadding.symmetricPadding(12, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: s.isEnglish ? 'You have ' : 'لديك ',
                              style: AppTextStyles.h1(color: onSurface),
                            ),
                            TextSpan(
                              text: '${hero.points}',
                              style: AppTextStyles.h1(color: AppColors.primary),
                            ),
                            TextSpan(
                              text: s.isEnglish ? ' pts' : ' نقطة',
                              style: AppTextStyles.h1(color: onSurface),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 8.h),
                      AppText.x1(
                        s.isEnglish
                            ? 'Rank: ${HeroProgress.localizedRank(hero.currentRank, isEnglish: true)}'
                            : 'الحالة الحالية: ${hero.currentRank}',
                        color: AppColors.primary,
                        fullWidth: false,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Flexible(
                  flex: 5,
                  child: Padding(
                    padding: AppPadding.verticalPadding(4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: AppText.x1(
                            hero.pointsToNextRank == 0
                                ? (s.isEnglish
                                    ? 'Top rank reached: ${HeroProgress.localizedRank(hero.currentRank, isEnglish: true)}'
                                    : 'وصلت لأعلى رتبة: ${hero.currentRank}')
                                : (s.isEnglish
                                    ? '${hero.pointsToNextRank} pts left\nto reach ${HeroProgress.localizedRank(hero.nextRank, isEnglish: true)}'
                                    : 'أنت على بعد ${hero.pointsToNextRank} \nنقطة لتصبح ${hero.nextRank}'),
                            color: AppColors.primary,
                            fullWidth: false,
                            textAlign: TextAlign.end,
                          ),
                        ),
                        SizedBox(width: 4.w),
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(
                            context,
                            RouteNames.leaderboard,
                          ),
                          child: Image.asset(AppImages.crown),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 5.h),
            _buildHeroProgressStepper(context, hero.activeStepIndex),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroProgressStepper(BuildContext context, int activeStep) {
    final s = AppStrings.of(context);
    final inactiveColor =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45);

    return EasyStepper(
      activeStep: activeStep,
      showLoadingAnimation: false,
      steps: [
        EasyStep(
          customStep: _glowIcon(
            child: SvgPicture.asset(
              activeStep >= 0 ? AppImages.reachedLeaf : AppImages.hero,
              width: 30.w,
              height: 30.h,
            ),
            isReached: activeStep >= 0,
            isCurrent: activeStep == 0,
          ),
          customTitle: AppText.x2(
            s.isEnglish ? 'Beginner' : 'مبتدئ',
            color: activeStep >= 0 ? AppColors.primary : inactiveColor,
            fullWidth: false,
          ),
        ),
        EasyStep(
          customStep: _glowIcon(
            child: SvgPicture.asset(
              AppImages.star,
              width: 30.w,
              height: 30.h,
              colorFilter: ColorFilter.mode(
                activeStep >= 1 ? AppColors.primary : inactiveColor,
                BlendMode.srcIn,
              ),
            ),
            isReached: activeStep >= 1,
            isCurrent: activeStep == 1,
          ),
          customTitle: AppText.x2(
            s.isEnglish ? 'Helper' : 'مساعد',
            color: activeStep >= 1 ? AppColors.primary : inactiveColor,
            fullWidth: false,
          ),
        ),
        EasyStep(
          customStep: _glowIcon(
            child: SvgPicture.asset(
              activeStep >= 2 ? AppImages.reachedHero : AppImages.hero,
              width: 30.w,
              height: 30.h,
            ),
            isReached: activeStep >= 2,
            isCurrent: activeStep == 2,
          ),
          customTitle: AppText.x2(
            s.isEnglish ? 'Hero' : 'بطل',
            color: activeStep >= 2 ? AppColors.primary : inactiveColor,
            fullWidth: false,
          ),
        ),
        EasyStep(
          customStep: _glowIcon(
            child: SvgPicture.asset(
              activeStep >= 3 ? AppImages.reachedHero : AppImages.hero,
              width: 30.w,
              height: 30.h,
            ),
            isReached: activeStep >= 3,
            isCurrent: activeStep == 3,
          ),
          customTitle: AppText.x2(
            s.isEnglish ? 'Legend' : 'الكبير',
            color: activeStep >= 3 ? AppColors.primary : inactiveColor,
            fullWidth: false,
          ),
        ),
      ],
      lineStyle: const LineStyle(
        lineType: LineType.normal,
        unreachedLineType: LineType.normal,
        lineLength: 50,
        lineThickness: 2,
        defaultLineColor: AppColors.x3,
        activeLineColor: AppColors.x3,
        finishedLineColor: AppColors.primary,
      ),
      enableStepTapping: false,
      onStepReached: null,
      showTitle: true,
      showStepBorder: false,
      stepShape: StepShape.rRectangle,
      stepRadius: 20,
      activeStepIconColor: AppColors.primary,
      activeStepTextColor: AppColors.primary,
      finishedStepTextColor: AppColors.primary,
      finishedStepBackgroundColor: Colors.transparent,
      unreachedStepIconColor: Colors.transparent,
      stepAnimationCurve: Curves.easeInOut,
      stepAnimationDuration: const Duration(milliseconds: 300),
      alignment: Alignment.center,
    );
  }

  Widget _glowIcon({
    required Widget child,
    required bool isReached,
    required bool isCurrent,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      width: 36.w,
      height: 36.h,
      decoration: const BoxDecoration(shape: BoxShape.circle),
      child: Center(child: child),
    );
  }


  Widget _buildReportsSection(BuildContext context, HomeState state) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.pushNamed(context, RouteNames.myReports),
            child: SizedBox(
              width: double.infinity,
              child: Row(
                children: [
                  AppText.h2(s.yourReports, fullWidth: false),
                  const Spacer(),
                  SvgPicture.asset(
                    AppImages.leftArrow,
                    width: 24.w,
                    height: 24.h,
                    colorFilter: ColorFilter.mode(onSurface, BlendMode.srcIn),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16.h),

          if (state.reportsError != null) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.red.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.wifi_off_rounded,
                    color: Colors.red.withValues(alpha: 0.6),
                    size: 32.r,
                  ),
                  SizedBox(height: 8.h),
                  AppText.x2(
                    s.isEnglish
                        ? 'Failed to load reports'
                        : 'تعذّر تحميل البلاغات',
                    fullWidth: false,
                  ),
                  SizedBox(height: 8.h),
                  GestureDetector(
                    onTap: () =>
                        context.read<HomeCubit>().loadHomeData(isRefresh: true),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: AppText.x2(
                        s.retry,
                        color: Colors.white,
                        fullWidth: false,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (state.reports.isEmpty) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: AppText.x2(
                  s.isEnglish
                      ? 'No reports submitted yet'
                      : 'لا توجد بلاغات حتى الآن',
                  fullWidth: false,
                ),
              ),
            ),
          ] else ...[
            ...state.reports.map(
              (report) => _buildReportCard(
                context: context,
                title: report.localizedTitle(s.isEnglish),
                subtitle: report.localizedStatus(s.isEnglish),
                description: report.localizedTicketNumber(s.isEnglish),
                onTap: () => Navigator.pushNamed(
                  context,
                  RouteNames.reportDetails,
                  arguments: report,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReportCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String description,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;

    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: AppPadding.bottomPadding(16),
        child: Container(
          width: 343.w,
          height: 80.h,
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.15),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Padding(
                padding: AppPadding.symmetricPadding(12, 17),
                child: SvgPicture.asset(
                  AppImages.report,
                  width: 20,
                  height: 45,
                  colorFilter: ColorFilter.mode(onSurface, BlendMode.srcIn),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.x1(color: onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    AppText.x3(subtitle, fullWidth: false),
                    AppText.x3(
                      description,
                      color: AppColors.primary,
                      fullWidth: false,
                    ),
                  ],
                ),
              ),
              SvgPicture.asset(
                AppImages.leftArrow,
                colorFilter: ColorFilter.mode(onSurface, BlendMode.srcIn),
              ),
              SizedBox(width: 12.w),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCityNewsSection(BuildContext context, List<CityNews> newsList) {
    if (newsList.isEmpty) return const SizedBox.shrink();
    final s = AppStrings.of(context);
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppText.h2(s.cityNews, fullWidth: false),
              const Spacer(),
              SvgPicture.asset(
                AppImages.leftArrow,
                width: 24.w,
                height: 24.h,
                colorFilter: ColorFilter.mode(onSurface, BlendMode.srcIn),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          SizedBox(
            height: 175.h,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: newsList.length,
              itemBuilder: (context, index) {
                final news = newsList[index];
                return _buildCityNewsCard(
                  context: context,
                  news: news,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCityNewsCard({
    required BuildContext context,
    required CityNews news,
  }) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;

    return GestureDetector(
      onTap: () => _showCityNewsDetailsSheet(context, news),
      child: Container(
        width: 250.w,
        margin: const EdgeInsetsDirectional.only(end: 16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.dividerColor.withValues(alpha: 0.15),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadiusDirectional.only(
                topStart: Radius.circular(10),
                bottomStart: Radius.circular(10),
              ),
              child: news.imageUrl.startsWith('http')
                  ? Image.network(
                      news.imageUrl,
                      width: 108.w,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Image.asset(
                        AppImages.cityImage,
                        width: 108.w,
                        height: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    )
                  : Image.asset(
                      news.imageUrl,
                      width: 108.w,
                      height: double.infinity,
                      fit: BoxFit.cover,
                    ),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Padding(
                padding: AppPadding.verticalPadding(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    AppText.x1(news.title, fullWidth: false),
                    SizedBox(height: 4.h),
                    Expanded(
                      child: Text(
                        news.description,
                        style: AppTextStyles.x2(
                          color: onSurface.withValues(alpha: 0.72),
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Container(
                      width: 104.w,
                      height: 25.h,
                      decoration: BoxDecoration(
                        color: theme.scaffoldBackgroundColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: theme.dividerColor.withValues(alpha: 0.15),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: AppText.x1(
                          s.isEnglish ? 'Read more' : 'قراءه المزيد',
                          color: AppColors.primary,
                          fullWidth: false,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCityNewsDetailsSheet(BuildContext context, CityNews news) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14.r),
                  child: news.imageUrl.startsWith('http')
                      ? Image.network(
                          news.imageUrl,
                          width: double.infinity,
                          height: 180.h,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Image.asset(
                            AppImages.cityImage,
                            width: double.infinity,
                            height: 180.h,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Image.asset(
                          news.imageUrl,
                          width: double.infinity,
                          height: 180.h,
                          fit: BoxFit.cover,
                        ),
                ),
                SizedBox(height: 16.h),
                Text(
                  news.title,
                  style: AppTextStyles.h2(color: onSurface)
                      .copyWith(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 10.h),
                Text(
                  news.description,
                  style: AppTextStyles.x1(
                    color: onSurface.withValues(alpha: 0.8),
                  ).copyWith(height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}