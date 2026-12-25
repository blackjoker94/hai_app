import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hai_app/core/di/injection.dart';
import 'package:hai_app/core/l10n/app_strings.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/styling/app_text.dart';
import 'package:hai_app/core/styling/app_text_styles.dart';
import 'package:hai_app/features/map/domain/entity/map_issue.dart';
import 'package:hai_app/features/map/presentation/cubit/issue_map_cubit.dart';
import 'package:hai_app/features/map/presentation/cubit/issue_map_state.dart';
import 'package:latlong2/latlong.dart';

class IssueMapScreen extends StatelessWidget {
  const IssueMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<IssueMapCubit>()..loadIssues(),
      child: const _IssueMapView(),
    );
  }
}

class _IssueMapView extends StatefulWidget {
  const _IssueMapView();

  @override
  State<_IssueMapView> createState() => _IssueMapViewState();
}

class _IssueMapViewState extends State<_IssueMapView> {
  static const LatLng _cairoFallback = LatLng(30.0444, 31.2357);
  final MapController _mapController = MapController();

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Color _severityColor(String severity) {
    return switch (severity.trim().toLowerCase()) {
      'critical' => AppColors.redError,
      'low' => AppColors.success,
      _ => Colors.orange,
    };
  }

  IconData _categoryIcon(String category) {
    return switch (category.trim().toLowerCase()) {
      'flood' => Icons.water_drop_rounded,
      'road' => Icons.warning_amber_rounded,
      'trash' => Icons.delete_outline_rounded,
      _ => Icons.location_on_rounded,
    };
  }

  void _showIssueSheet(BuildContext context, MapIssue issue) {
    final s = AppStrings.of(context);
    final cubit = context.read<IssueMapCubit>();
    final currentUid = getIt.isRegistered<FirebaseAuthService>()
        ? getIt<FirebaseAuthService>().currentUserId
        : null;
    final alreadyUpvoted = issue.hasUserUpvoted(currentUid);
    final sevColor = _severityColor(issue.severity);

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => BlocProvider.value(
        value: cubit,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: BlocBuilder<IssueMapCubit, IssueMapState>(
              builder: (_, state) {
                final latest = state is IssueMapLoaded
                    ? state.allIssues.firstWhere(
                        (i) => i.id == issue.id,
                        orElse: () => issue,
                      )
                    : issue;
                final isUpvoting = state is IssueMapLoaded &&
                    state.upvotingIssueId == issue.id;
                final confirmed =
                    alreadyUpvoted || latest.hasUserUpvoted(currentUid);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(10.w),
                          decoration: BoxDecoration(
                            color: sevColor.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _categoryIcon(latest.category),
                            color: sevColor,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                latest.localizedCategory(s.isEnglish),
                                style: AppTextStyles.h2(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ).copyWith(fontWeight: FontWeight.bold),
                              ),
                              if (latest.district.isNotEmpty)
                                Text(
                                  latest.district,
                                  style: AppTextStyles.x2(
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white70
                                        : AppColors.x1,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: sevColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            latest.localizedSeverity(s.isEnglish),
                            style: AppTextStyles.x3(color: sevColor)
                                .copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 14.h),
                    Text(
                      s.isEnglish
                          ? '${latest.upvotes} confirmations'
                          : '${latest.upvotes} تأكيد من المواطنين',
                      style: AppTextStyles.x2(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 16.h),
                    SizedBox(
                      width: double.infinity,
                      height: 46.h,
                      child: ElevatedButton.icon(
                        onPressed: (confirmed || isUpvoting)
                            ? null
                            : () async {
                                await cubit.upvoteIssue(latest);
                                if (sheetCtx.mounted) {
                                  Navigator.of(sheetCtx).pop();
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          disabledBackgroundColor:
                              AppColors.x3.withValues(alpha: 0.3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        icon: isUpvoting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.thumb_up_alt_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                        label: Text(
                          confirmed ? s.alreadyConfirmed : s.upvoteExisting,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.cardColor,
        elevation: 0,
        centerTitle: true,
        title: AppText.h2(s.issueMap, fullWidth: false),
        actions: [
          BlocBuilder<IssueMapCubit, IssueMapState>(
            builder: (context, state) {
              final hasUserPos = state is IssueMapLoaded &&
                  state.userLat != null &&
                  state.userLng != null;
              return IconButton(
                tooltip: s.centerOnMe,
                icon: Icon(
                  Icons.my_location_rounded,
                  color: hasUserPos ? AppColors.primary : AppColors.x3,
                ),
                onPressed: hasUserPos
                    ? () => _mapController.move(
                          LatLng(state.userLat!, state.userLng!),
                          14.5,
                        )
                    : null,
              );
            },
          ),
          IconButton(
            tooltip: s.retry,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<IssueMapCubit>().loadIssues(),
          ),
        ],
      ),
      body: BlocConsumer<IssueMapCubit, IssueMapState>(
        listenWhen: (prev, curr) =>
            curr is IssueMapLoaded &&
            curr.feedbackMessage != null &&
            (prev is! IssueMapLoaded ||
                prev.feedbackMessage != curr.feedbackMessage),
        listener: (context, state) {
          if (state is IssueMapLoaded && state.feedbackMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.feedbackMessage!),
                backgroundColor:
                    state.isErrorFeedback ? Colors.red : AppColors.success,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (context, state) {
          return switch (state) {
            IssueMapLoading() => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            IssueMapError(:final message) => Center(
                child: Padding(
                  padding: EdgeInsets.all(24.w),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(message, textAlign: TextAlign.center),
                      SizedBox(height: 16.h),
                      ElevatedButton(
                        onPressed: () =>
                            context.read<IssueMapCubit>().loadIssues(),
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
            IssueMapLoaded() => _buildMapBody(context, state, s),
          };
        },
      ),
    );
  }

  Widget _buildMapBody(
    BuildContext context,
    IssueMapLoaded state,
    AppStrings s,
  ) {
    final cubit = context.read<IssueMapCubit>();
    final issues = state.filteredIssues;
    final initialCenter = state.userLat != null && state.userLng != null
        ? LatLng(state.userLat!, state.userLng!)
        : (issues.isNotEmpty
            ? LatLng(issues.first.lat, issues.first.lng)
            : _cairoFallback);

    final markers = <Marker>[
      for (final issue in issues)
        Marker(
          point: LatLng(issue.lat, issue.lng),
          width: 42,
          height: 42,
          child: GestureDetector(
            onTap: () => _showIssueSheet(context, issue),
            child: Container(
              decoration: BoxDecoration(
                color: _severityColor(issue.severity),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                _categoryIcon(issue.category),
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
      if (state.userLat != null && state.userLng != null)
        Marker(
          point: LatLng(state.userLat!, state.userLng!),
          width: 22,
          height: 22,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blueAccent,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
          ),
        ),
    ];

    return Column(
      children: [
        Container(
          color: Theme.of(context).cardColor,
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chip(
                      label: s.allSeverities,
                      selected: state.selectedCategory == 'all',
                      onTap: () => cubit.setCategoryFilter('all'),
                    ),
                    _chip(
                      label: s.isEnglish ? 'Trash' : 'قمامة',
                      selected: state.selectedCategory == 'trash',
                      onTap: () => cubit.setCategoryFilter('trash'),
                    ),
                    _chip(
                      label: s.isEnglish ? 'Flooding' : 'فيضان',
                      selected: state.selectedCategory == 'flood',
                      onTap: () => cubit.setCategoryFilter('flood'),
                    ),
                    _chip(
                      label: s.isEnglish ? 'Road' : 'طرق',
                      selected: state.selectedCategory == 'road',
                      onTap: () => cubit.setCategoryFilter('road'),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 6.h),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chip(
                      label: s.allSeverities,
                      selected: state.selectedSeverity == 'all',
                      onTap: () => cubit.setSeverityFilter('all'),
                    ),
                    _chip(
                      label: s.critical,
                      selected: state.selectedSeverity == 'critical',
                      color: AppColors.redError,
                      onTap: () => cubit.setSeverityFilter('critical'),
                    ),
                    _chip(
                      label: s.medium,
                      selected: state.selectedSeverity == 'medium',
                      color: Colors.orange,
                      onTap: () => cubit.setSeverityFilter('medium'),
                    ),
                    _chip(
                      label: s.low,
                      selected: state.selectedSeverity == 'low',
                      color: AppColors.success,
                      onTap: () => cubit.setSeverityFilter('low'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: initialCenter,
                  initialZoom: 12.5,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.hai_app',
                  ),
                  MarkerLayer(markers: markers),
                ],
              ),
              if (issues.isEmpty)
                Positioned(
                  bottom: 24.h,
                  left: 20.w,
                  right: 20.w,
                  child: Container(
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(12.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Text(
                      s.noActiveIssuesOnMap,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Color? color,
  }) {
    final activeColor = color ?? AppColors.primary;
    return Padding(
      padding: EdgeInsetsDirectional.only(end: 6.w),
      child: ChoiceChip(
        label: Text(label, style: TextStyle(fontSize: 12.sp)),
        selected: selected,
        selectedColor: activeColor.withValues(alpha: 0.2),
        onSelected: (_) => onTap(),
      ),
    );
  }
}
