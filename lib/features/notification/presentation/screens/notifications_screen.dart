import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hai_app/core/di/injection.dart';
import 'package:hai_app/core/l10n/app_strings.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/styling/app_images.dart';
import 'package:hai_app/core/styling/app_padding.dart';
import 'package:hai_app/core/styling/app_text.dart';
import 'package:hai_app/core/styling/app_text_styles.dart';
import 'package:hai_app/features/notification/domain/entity/notification_item.dart';
import 'package:hai_app/features/notification/presentation/cubit/notifications_cubit.dart';
import 'package:hai_app/features/notification/presentation/cubit/notifications_state.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocProvider(
      create: (_) => getIt<NotificationsCubit>(),
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: _buildAppBar(context, s),
        body: Column(
          children: [
            SizedBox(height: 16.h),
            _buildActionHeader(s),
            SizedBox(height: 16.h),
            Expanded(
              child: BlocBuilder<NotificationsCubit, NotificationsState>(
                builder: (context, state) {
                  return switch (state) {
                    NotificationsLoading() => const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    NotificationsError(:final message) => Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              message,
                              style: AppTextStyles.x1(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            SizedBox(height: 12.h),
                            ElevatedButton(
                              onPressed: () => context
                                  .read<NotificationsCubit>()
                                  .loadNotifications(),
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
                    NotificationsLoaded(:final notifications) =>
                      notifications.isEmpty
                          ? Center(
                              child: AppText.h2(
                                s.noNotifications,
                                color: AppColors.x3,
                                fullWidth: false,
                              ),
                            )
                          : RefreshIndicator(
                              color: AppColors.primary,
                              onRefresh: () => context
                                  .read<NotificationsCubit>()
                                  .loadNotifications(),
                              child: ListView.separated(
                                padding: AppPadding.symmetricPadding(16, 0),
                                itemCount: notifications.length,
                                separatorBuilder: (_, __) =>
                                    SizedBox(height: 24.h),
                                itemBuilder: (context, index) =>
                                    _buildNotificationItem(
                                  context,
                                  notifications[index],
                                ),
                              ),
                            ),
                  };
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, AppStrings s) {
    return AppBar(
      toolbarHeight: 90,
      backgroundColor: Theme.of(context).cardColor,
      elevation: 0,
      centerTitle: true,
      leadingWidth: 70.w,
      leading: Center(
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 40.w,
            height: 40.h,
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: Colors.black.withValues(alpha: 0.05),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: SvgPicture.asset(
              AppImages.rightArrow,
              width: 20.w,
              colorFilter: ColorFilter.mode(
                Theme.of(context).colorScheme.onSurface,
                BlendMode.srcIn,
              ),
            ),
          ),
        ),
      ),
      title: AppText.h1(s.notificationsTitle, fullWidth: false),
    );
  }

  Widget _buildActionHeader(AppStrings s) {
    return Builder(
      builder: (context) {
        return Padding(
          padding: AppPadding.horizontalPadding(24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(s.all, style: AppTextStyles.x2(color: AppColors.x1)),
              GestureDetector(
                onTap: () {
                  context.read<NotificationsCubit>().markAllAsRead();
                },
                child: Text(
                  s.markAllRead,
                  style: AppTextStyles.x2(
                    color: AppColors.primary,
                  ).copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNotificationItem(BuildContext context, NotificationItem item) {
    return InkWell(
      onTap: () {
        context.read<NotificationsCubit>().markItemAsRead(item.id);
      },
      overlayColor: WidgetStateProperty.all(Colors.transparent),
      child: Padding(
        padding: AppPadding.horizontalPadding(24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: Container(
                width: 8.w,
                height: 8.h,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: item.isRead ? AppColors.x3 : AppColors.primary,
                ),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                item.text,
                style: AppTextStyles.x2(
                  color: item.isRead
                      ? Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6)
                      : Theme.of(context).colorScheme.onSurface,
                ).copyWith(
                  height: 1.5,
                  fontWeight:
                      item.isRead ? FontWeight.normal : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
