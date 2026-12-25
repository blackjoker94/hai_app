import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hai_app/core/di/injection.dart';
import 'package:hai_app/core/helpers/route_names.dart';
import 'package:hai_app/core/l10n/app_strings.dart';
import 'package:hai_app/core/settings/app_settings_cubit.dart';
import 'package:hai_app/core/settings/app_settings_state.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/styling/app_images.dart';
import 'package:hai_app/core/styling/app_padding.dart';
import 'package:hai_app/core/styling/app_text.dart';
import 'package:hai_app/core/widgets/user_avatar.dart';
import 'package:hai_app/core/widgets/verified_badge.dart';
import 'package:hai_app/features/auth/presentation/cubits/auth_cubit/auth_cubit.dart';
import 'package:hai_app/features/auth/presentation/cubits/auth_cubit/auth_state.dart';
import 'package:hai_app/features/home/data/models/hero_progress.dart';
import 'package:hai_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:hai_app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:hai_app/features/profile/presentation/cubit/profile_state.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return BlocProvider(
      create: (context) => getIt<AuthCubit>(),
      child: MultiBlocListener(
        listeners: [
          BlocListener<AuthCubit, AuthState>(
            listener: (context, state) {
              if (state is LogoutSuccess || state is SessionUnauthenticated) {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  RouteNames.welcomeBoard,
                  (route) => false,
                );
              } else if (state is ChangePasswordSuccess) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(s.passwordChanged),
                    backgroundColor: AppColors.success,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              } else if (state is ChangePasswordError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.error),
                    backgroundColor: AppColors.redError,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
          ),
          BlocListener<ProfileCubit, ProfileState>(
            listenWhen: (prev, curr) =>
                prev.photoUrl != curr.photoUrl ||
                prev.userName != curr.userName ||
                prev.userAddress != curr.userAddress ||
                prev.isVerified != curr.isVerified,
            listener: (context, state) {
              context.read<HomeCubit>().loadHomeData(isRefresh: true);
            },
          ),
          BlocListener<ProfileCubit, ProfileState>(
            listenWhen: (prev, curr) =>
                curr.feedbackMessage != null &&
                curr.feedbackMessage != prev.feedbackMessage,
            listener: (context, state) {
              if (state.feedbackMessage != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.feedbackMessage!)),
                );
              }
            },
          ),
        ],
        child: Builder(
          builder: (context) {
            return Scaffold(
              body: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async {
                  await context.read<ProfileCubit>().loadUserData();
                },
                child: ListView(
                  padding: EdgeInsets.only(bottom: 110.h),
                  children: [
                    _buildUserDetailsSection(context, s),
                    _buildDarkModeSection(s),
                    _buildAccountSection(context, s),
                    _buildHelpSection(context, s),
                    _buildLogoutSection(context, s),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDarkModeSection(AppStrings s) {
    return Builder(
      builder: (context) {
        return Padding(
          padding: AppPadding.allPadding(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.h2(
                s.appearance,
                color: Theme.of(context).colorScheme.onSurface,
                fullWidth: false,
              ),
              SizedBox(height: 16.h),
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16.0),
                ),
                width: 343.w,
                height: 60.h,
                child: Center(
                  child: Padding(
                    padding: AppPadding.allPadding(16),
                    child: Row(
                      children: [
                        Padding(
                          padding: AppPadding.bottomPadding(5),
                          child: SvgPicture.asset(
                            AppImages.lamp,
                            width: 16.w,
                            height: 16.h,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        AppText.x1(
                          s.darkMode,
                          color: Theme.of(context).colorScheme.onSurface,
                          fullWidth: false,
                        ),
                        const Spacer(),
                        _buildCustomSwitch(context),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCustomSwitch(BuildContext context) {
    return BlocBuilder<AppSettingsCubit, AppSettingsState>(
      builder: (context, settings) {
        final isActive = settings.isDarkMode;

        return GestureDetector(
          onTap: () {
            context.read<AppSettingsCubit>().toggleDarkMode();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 60.0,
            height: 30.0,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30.0),
              color: isActive ? AppColors.primary : AppColors.background,
            ),
            alignment: isActive ? Alignment.centerRight : Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.all(3.0),
              child: AnimatedAlign(
                alignment: isActive
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  width: 24.0,
                  height: 24.0,
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary, width: 2.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        spreadRadius: 2,
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildUserDetailsSection(BuildContext context, AppStrings s) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.primary.withValues(alpha: 0.6),
                Theme.of(context).scaffoldBackgroundColor,
              ],
              stops: const [0, 0.9],
            ),
          ),
          padding: EdgeInsets.only(top: 32.h, bottom: 28.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  GestureDetector(
                    onTap: state.isUploadingPhoto
                        ? null
                        : () => _showPhotoOptionsSheet(
                              context,
                              context.read<ProfileCubit>(),
                              state,
                              s,
                            ),
                    child: Container(
                      padding: EdgeInsets.all(3.w),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppColors.primary, width: 3.w),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          UserAvatar(
                            photoUrl: state.photoUrl,
                            radius: 40.r,
                          ),
                          if (state.isUploadingPhoto)
                            Container(
                              width: 80.r,
                              height: 80.r,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black.withValues(alpha: 0.45),
                              ),
                              child: const Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 6,
                    right: 0,
                    child: GestureDetector(
                      onTap: state.isUploadingPhoto
                          ? null
                          : () => _showPhotoOptionsSheet(
                                context,
                                context.read<ProfileCubit>(),
                                state,
                                s,
                              ),
                      child: Container(
                        width: 28.r,
                        height: 28.r,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(
                            color: AppColors.primary,
                            width: 2.w,
                          ),
                        ),
                        child: Icon(
                          Icons.camera_alt_rounded,
                          size: 14.r,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppText.h2(
                    state.userName,
                    color: Theme.of(context).colorScheme.onSurface,
                    textAlign: TextAlign.center,
                    fullWidth: false,
                  ),
                  if (state.isVerified) ...[
                    SizedBox(width: 6.w),
                    const VerifiedBadge(size: 18),
                  ],
                  SizedBox(width: 6.w),
                  GestureDetector(
                    onTap: () => _showEditProfileDialog(
                      context,
                      context.read<ProfileCubit>(),
                      state,
                      s,
                    ),
                    child: SvgPicture.asset(
                      AppImages.edit,
                      width: 18.r,
                      height: 18.r,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6.h),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppText.x2(
                    HeroProgress.localizedRank(
                      state.userRank,
                      isEnglish: s.isEnglish,
                    ),
                    color: AppColors.x2,
                    fullWidth: false,
                  ),
                  SizedBox(width: 6.w),
                  Container(width: 1.w, height: 12.h, color: AppColors.x2),
                  SizedBox(width: 6.w),
                  AppText.x2(
                    '${state.points}',
                    color: AppColors.primary,
                    fullWidth: false,
                  ),
                  SizedBox(width: 2.w),
                  AppText.x2(s.points, color: AppColors.x2, fullWidth: false),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAccountSection(BuildContext context, AppStrings s) {
    return Padding(
      padding: AppPadding.allPadding(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.h2(
            s.account,
            color: Theme.of(context).colorScheme.onSurface,
            fullWidth: false,
          ),
          SizedBox(height: 16.h),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16.0),
            ),
            width: 343.w,
            child: Padding(
              padding: AppPadding.allPadding(16),
              child: Column(
                children: [
                  _ProfileRow(
                    iconAsset: AppImages.lang,
                    title: s.language,
                    onTap: () => _showLanguageSheet(context),
                  ),
                  SizedBox(height: 14.h),
                  _ProfileRow(
                    iconAsset: AppImages.discount,
                    title: s.myCoupons,
                    onTap: () async {
                      await Navigator.pushNamed(context, RouteNames.coupons);
                      if (!context.mounted) return;
                      context.read<ProfileCubit>().loadUserData();
                      context.read<HomeCubit>().loadHomeData(isRefresh: true);
                    },
                  ),
                  SizedBox(height: 14.h),
                  _ProfileRow(
                    iconAsset: AppImages.star,
                    title: s.leaderboard,
                    onTap: () {
                      Navigator.pushNamed(context, RouteNames.leaderboard);
                    },
                  ),
                  SizedBox(height: 14.h),
                  _ProfileRow(
                    iconAsset: AppImages.password,
                    iconColor: AppColors.primary,
                    title: s.changePassword,
                    onTap: () => _showChangePasswordDialog(
                      context,
                      context.read<AuthCubit>(),
                      s,
                    ),
                  ),
                  BlocBuilder<ProfileCubit, ProfileState>(
                    buildWhen: (prev, curr) =>
                        prev.isVerified != curr.isVerified,
                    builder: (context, profileState) {
                      if (profileState.isVerified) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: EdgeInsets.only(top: 14.h),
                        child: _ProfileRow(
                          iconData: Icons.verified_user_outlined,
                          title: s.verifyIdentity,
                          onTap: () async {
                            await Navigator.pushNamed(
                              context,
                              RouteNames.idCard,
                            );
                            if (!context.mounted) return;
                            context.read<ProfileCubit>().loadUserData();
                            context
                                .read<HomeCubit>()
                                .loadHomeData(isRefresh: true);
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpSection(BuildContext context, AppStrings s) {
    return Padding(
      padding: AppPadding.allPadding(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.h2(
            s.helpSupport,
            color: Theme.of(context).colorScheme.onSurface,
            fullWidth: false,
          ),
          SizedBox(height: 16.h),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16.0),
            ),
            width: 343.w,
            child: Padding(
              padding: AppPadding.allPadding(16),
              child: Column(
                children: [
                  _ProfileRow(
                    iconAsset: AppImages.messageQuestion,
                    title: s.faq,
                    onTap: () => _showFaqSheet(context, s),
                  ),
                  SizedBox(height: 14.h),
                  _ProfileRow(
                    iconAsset: AppImages.message,
                    title: s.contactSupport,
                    onTap: () =>
                        Navigator.pushNamed(context, RouteNames.chat),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutSection(BuildContext context, AppStrings s) {
    return Padding(
      padding: AppPadding.allPadding(16),
      child: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, authState) {
          final isLoggingOut = authState is LogoutLoading;
          return GestureDetector(
            onTap: isLoggingOut
                ? null
                : () => context.read<AuthCubit>().logout(),
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16.0),
              ),
              width: 343.w,
              height: 60.h,
              child: Center(
                child: Padding(
                  padding: AppPadding.allPadding(16),
                  child: Row(
                    children: [
                      Padding(
                        padding: AppPadding.bottomPadding(5),
                        child: SvgPicture.asset(
                          AppImages.logout,
                          width: 16.w,
                          height: 16.h,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      AppText.x1(
                        s.logout,
                        color: Theme.of(context).colorScheme.onSurface,
                        fullWidth: false,
                      ),
                      const Spacer(),
                      isLoggingOut
                          ? SizedBox(
                              width: 20.w,
                              height: 20.h,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : SvgPicture.asset(
                              AppImages.leftArrow,
                              width: 24.w,
                              height: 24.h,
                            ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showLanguageSheet(BuildContext context) {
    final settingsCubit = context.read<AppSettingsCubit>();
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('العربية'),
              trailing: settingsCubit.state.localeCode == 'ar'
                  ? const Icon(Icons.check, color: AppColors.primary)
                  : null,
              onTap: () {
                settingsCubit.setLocale('ar');
                Navigator.pop(sheetCtx);
              },
            ),
            ListTile(
              title: const Text('English'),
              trailing: settingsCubit.state.localeCode == 'en'
                  ? const Icon(Icons.check, color: AppColors.primary)
                  : null,
              onTap: () {
                settingsCubit.setLocale('en');
                Navigator.pop(sheetCtx);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showPhotoOptionsSheet(
    BuildContext context,
    ProfileCubit cubit,
    ProfileState state,
    AppStrings s,
  ) {
    final hasPhoto = state.photoUrl != null && state.photoUrl!.isNotEmpty;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 12.h),
              child: AppText.h2(
                hasPhoto ? s.changeProfilePhoto : s.addProfilePhoto,
                fullWidth: false,
              ),
            ),
            ListTile(
              leading:
                  const Icon(Icons.photo_library, color: AppColors.primary),
              title: Text(s.chooseFromGallery),
              onTap: () {
                Navigator.pop(sheetCtx);
                cubit.pickAndUploadPhoto(fromCamera: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppColors.primary),
              title: Text(s.takePhoto),
              onTap: () {
                Navigator.pop(sheetCtx);
                cubit.pickAndUploadPhoto(fromCamera: true);
              },
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: Text(
                  s.removePhoto,
                  style: const TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  cubit.removePhoto();
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileDialog(
    BuildContext context,
    ProfileCubit cubit,
    ProfileState state,
    AppStrings s,
  ) {
    final nameController = TextEditingController(text: state.userName);
    final addressController = TextEditingController(text: state.userAddress);

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(s.editProfile),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: s.isEnglish ? 'Name' : 'الاسم',
              ),
            ),
            SizedBox(height: 12.h),
            TextField(
              controller: addressController,
              decoration: InputDecoration(
                labelText: s.isEnglish ? 'Address' : 'العنوان',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              cubit.updateProfile(
                name: nameController.text,
                address: addressController.text,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text(s.save, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ).then((_) {
      nameController.dispose();
      addressController.dispose();
    });
  }

  void _showChangePasswordDialog(
    BuildContext context,
    AuthCubit authCubit,
    AppStrings s,
  ) {
    final oldController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    String? errorText;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (builderCtx, setDialogState) => AlertDialog(
          title: Text(s.changePassword),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: oldController,
                obscureText: true,
                decoration: InputDecoration(labelText: s.oldPassword),
              ),
              SizedBox(height: 10.h),
              TextField(
                controller: newController,
                obscureText: true,
                decoration: InputDecoration(labelText: s.newPassword),
              ),
              SizedBox(height: 10.h),
              TextField(
                controller: confirmController,
                obscureText: true,
                decoration: InputDecoration(labelText: s.confirmPassword),
              ),
              if (errorText != null) ...[
                SizedBox(height: 10.h),
                Text(
                  errorText!,
                  style: TextStyle(
                    color: AppColors.redError,
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(s.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () {
                final oldPass = oldController.text;
                final newPass = newController.text;
                final confirmPass = confirmController.text;
                String? err;
                if (oldPass.isEmpty) {
                  err = s.isEnglish
                      ? 'Please enter your current password'
                      : 'يرجى إدخال كلمة المرور الحالية';
                } else if (newPass.length < 6) {
                  err = s.isEnglish
                      ? 'New password must be at least 6 characters'
                      : 'كلمة المرور الجديدة يجب أن تكون 6 أحرف على الأقل';
                } else if (newPass != confirmPass) {
                  err = s.isEnglish
                      ? 'Passwords do not match'
                      : 'كلمتا المرور غير متطابقتين';
                }
                if (err != null) {
                  setDialogState(() => errorText = err);
                  return;
                }
                Navigator.pop(dialogCtx);
                authCubit.changePassword(
                  oldPassword: oldPass,
                  newPassword: newPass,
                );
              },
              child: Text(s.save, style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    ).then((_) {
      oldController.dispose();
      newController.dispose();
      confirmController.dispose();
    });
  }

  void _showFaqSheet(BuildContext context, AppStrings s) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.h2(s.faq, fullWidth: false),
              SizedBox(height: 12.h),
              Text(
                s.isEnglish
                    ? '• How do I earn points?\nYou earn +25 points for each new report and +10 points when confirming a nearby open issue.\n\n• How do I redeem rewards?\nOpen "My Coupons" to exchange points for vouchers.'
                    : '• كيف أحصل على النقاط؟\nتحصل على 25 نقطة عند إرسال بلاغ جديد، و10 نقاط عند تأكيد مشكلة قائمة بالقرب منك.\n\n• كيف أستبدل نقاطي؟\nمن خلال صفحة "كوبوناتي" يمكنك استبدال النقاط بقسائم خصم وتذاكر.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final String? iconAsset;
  final IconData? iconData;
  final Color? iconColor;
  final String title;
  final VoidCallback onTap;

  const _ProfileRow({
    this.iconAsset,
    this.iconData,
    this.iconColor,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Row(
        children: [
          Padding(
            padding: AppPadding.bottomPadding(3),
            child: iconData != null
                ? Icon(
                    iconData,
                    size: 18.r,
                    color: iconColor ?? AppColors.primary,
                  )
                : SvgPicture.asset(
                    iconAsset!,
                    width: 16.w,
                    height: 16.h,
                    colorFilter: iconColor != null
                        ? ColorFilter.mode(iconColor!, BlendMode.srcIn)
                        : null,
                  ),
          ),
          SizedBox(width: 12.w),
          AppText.x1(
            title,
            color: Theme.of(context).colorScheme.onSurface,
            fullWidth: false,
          ),
          const Spacer(),
          SvgPicture.asset(
            AppImages.leftArrow,
            width: 24.w,
            height: 24.h,
          ),
        ],
      ),
    );
  }
}
