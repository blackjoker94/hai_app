// lib/features/home/presentation/my_reports/my_reports_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hai_app/core/di/injection.dart';
import 'package:hai_app/core/helpers/route_names.dart';
import 'package:hai_app/core/l10n/app_strings.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/styling/app_images.dart';
import 'package:hai_app/core/styling/app_padding.dart';
import 'package:hai_app/core/styling/app_text.dart';
import 'package:hai_app/core/styling/app_text_styles.dart';
import 'package:hai_app/features/home/data/models/report_model.dart';
import 'package:hai_app/features/report/presentation/cubit/report_cubit.dart';
import 'package:hai_app/features/report/presentation/cubit/report_state.dart';


class MyReportsScreen extends StatelessWidget {
  const MyReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ReportsCubit>(),
      child: const _MyReportsView(),
    );
  }
}

class _MyReportsView extends StatefulWidget {
  const _MyReportsView();

  @override
  State<_MyReportsView> createState() => _MyReportsViewState();
}

class _MyReportsViewState extends State<_MyReportsView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        toolbarHeight: 90,
        backgroundColor: theme.cardColor,
        elevation: 0,
        centerTitle: true,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Padding(
            padding: EdgeInsets.all(12.w),
            child: SvgPicture.asset(
              AppImages.rightArrow,
              colorFilter: ColorFilter.mode(
                onSurface,
                BlendMode.srcIn,
              ),
            ),
          ),
        ),
        title: AppText.h1(s.myReports, fullWidth: false),
      ),
      body: BlocBuilder<ReportsCubit, ReportsState>(
        builder: (context, state) {
          if (state.status == ReportsStatus.loading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (state.status == ReportsStatus.failure) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppText.h2(
                    s.isEnglish
                        ? 'Failed to load reports'
                        : 'حدث خطأ أثناء التحميل',
                  ),
                  SizedBox(height: 16.h),
                  ElevatedButton(
                    onPressed: () => context.read<ReportsCubit>().loadReports(),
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

          return Column(
            children: [
              SizedBox(height: 16.h),
              _buildFilterTabs(context, state.selectedFilterIndex),
              SizedBox(height: 12.h),
              _buildSearchAndSeverity(context, state.selectedSeverity),
              SizedBox(height: 12.h),
              Expanded(child: _buildReportsList(context, state)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchAndSeverity(
    BuildContext context,
    String selectedSeverity,
  ) {
    final s = AppStrings.of(context);
    final cubit = context.read<ReportsCubit>();
    final theme = Theme.of(context);
    return Padding(
      padding: AppPadding.horizontalPadding(16),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: cubit.setSearchQuery,
            decoration: InputDecoration(
              hintText: s.searchReportsHint,
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: theme.cardColor,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 14.w,
                vertical: 10.h,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          SizedBox(height: 8.h),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _severityChip(
                  label: s.allSeverities,
                  value: 'all',
                  selected: selectedSeverity == 'all',
                  color: AppColors.primary,
                  onTap: () => cubit.setSeverityFilter('all'),
                ),
                _severityChip(
                  label: s.critical,
                  value: 'critical',
                  selected: selectedSeverity == 'critical',
                  color: AppColors.redError,
                  onTap: () => cubit.setSeverityFilter('critical'),
                ),
                _severityChip(
                  label: s.medium,
                  value: 'medium',
                  selected: selectedSeverity == 'medium',
                  color: Colors.orange,
                  onTap: () => cubit.setSeverityFilter('medium'),
                ),
                _severityChip(
                  label: s.low,
                  value: 'low',
                  selected: selectedSeverity == 'low',
                  color: AppColors.success,
                  onTap: () => cubit.setSeverityFilter('low'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _severityChip({
    required String label,
    required String value,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: EdgeInsetsDirectional.only(end: 8.w),
      child: ChoiceChip(
        label: Text(label, style: TextStyle(fontSize: 12.sp)),
        selected: selected,
        selectedColor: color.withValues(alpha: 0.2),
        onSelected: (_) => onTap(),
      ),
    );
  }

  // ── Filter tabs ─────────────────────────────────────────────────────────────

  Widget _buildFilterTabs(BuildContext context, int selectedIndex) {
    final s = AppStrings.of(context);
    return Padding(
      padding: AppPadding.horizontalPadding(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _filterButton(context, s.all, 0, selectedIndex),
          SizedBox(width: 12.w),
          _filterButton(context, s.ongoing, 1, selectedIndex),
          SizedBox(width: 12.w),
          _filterButton(context, s.completed, 2, selectedIndex),
        ],
      ),
    );
  }

  Widget _filterButton(
      BuildContext context, String label, int index, int selected) {
    final bool isSelected = selected == index;
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () => context.read<ReportsCubit>().setFilter(index),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : theme.cardColor,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          label,
          style: AppTextStyles.x2().copyWith(
            color: isSelected
                ? Colors.white
                : theme.colorScheme.onSurface.withValues(alpha: 0.72),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  // ── Reports list ─────────────────────────────────────────────────────────────

  Widget _buildReportsList(BuildContext context, ReportsState state) {
    final reports = state.filteredReports;
    final s = AppStrings.of(context);

    if (reports.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => context.read<ReportsCubit>().loadReports(),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: constraints.maxHeight,
              child: Center(
                child: AppText.h2(
                  s.isEnglish ? 'No reports found' : 'لا توجد بلاغات',
                ),
              ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => context.read<ReportsCubit>().loadReports(),
      child: ListView.builder(
        padding: AppPadding.allPadding(16),
        itemCount: reports.length,
        itemBuilder: (_, index) => _buildReportCard(context, reports[index]),
      ),
    );
  }

  // ── Single card ───────────────────────────────────────────────────────────────

  Widget _buildReportCard(BuildContext context, Report report) {
    final bool isCompleted = report.isCompleted;
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final s = AppStrings.of(context);

    // Color & progress value based on status
    final Color statusColor = isCompleted ? AppColors.success : Colors.orange;
    final double progressValue = isCompleted
        ? 1.0
        : (report.status.trim() == 'تحت التصليح' ? 0.66 : 0.33);
    final hasImageUrl = report.imageUrl.trim().isNotEmpty;

    final String descriptionText = report.description.isNotEmpty
        ? report.description
        : (s.isEnglish
            ? 'Your report has been forwarded to the relevant team and will be handled promptly.'
            : 'تم ارسال مشكلتك للجهه المختصه الان و سيتم معالجتها و التحرك فورا');

    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        RouteNames.reportDetails,
        arguments: report,
      ),
      child: Container(
        margin: EdgeInsets.only(bottom: 16.h),
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Date ──
            Text(
              report.formattedDate,
              style: AppTextStyles.x3(color: onSurface.withValues(alpha: 0.65)),
            ),
            SizedBox(height: 8.h),

            // ── Title ──
            AppText.h2(report.localizedTitle(s.isEnglish), color: onSurface),
            SizedBox(height: 4.h),

            // ── Ticket number ──
            AppText.x3(
              report.localizedTicketNumber(s.isEnglish),
              color: AppColors.primary,
              fullWidth: false,
            ),
            SizedBox(height: 12.h),

            // ── Image + Description ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: hasImageUrl
                      ? Image.network(
                          report.imageUrl,
                          width: 120.w,
                          height: 60.h,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 120.w,
                            height: 60.h,
                            color: theme.dividerColor.withValues(alpha: 0.2),
                            child: Icon(
                              Icons.image_not_supported,
                              color: onSurface.withValues(alpha: 0.5),
                              size: 28.r,
                            ),
                          ),
                        )
                      : Container(
                          width: 120.w,
                          height: 60.h,
                          color: theme.dividerColor.withValues(alpha: 0.2),
                          child: Icon(
                            Icons.image_not_supported,
                            color: onSurface.withValues(alpha: 0.5),
                            size: 28.r,
                          ),
                        ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    descriptionText,
                    style: AppTextStyles.x3(
                      color: onSurface.withValues(alpha: 0.8),
                    ).copyWith(height: 1.4),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

          SizedBox(height: 16.h),

          // ── Status label ──
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                report.localizedStatus(s.isEnglish),
                style: AppTextStyles.x2().copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          SizedBox(height: 8.h),

          // ── Progress bar ──
          ClipRRect(
            borderRadius: BorderRadius.circular(4.r),
            child: LinearProgressIndicator(
              value: progressValue,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              minHeight: 6.h,
            ),
          ),
        ],
      ),
    ),
    );
  }
}