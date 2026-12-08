import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hai_app/core/di/injection.dart';
import 'package:hai_app/core/helpers/route_names.dart';
import 'package:hai_app/core/l10n/app_strings.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/styling/app_images.dart';
import 'package:hai_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:hai_app/features/home/presentation/screens/home_screen.dart';
import 'package:hai_app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:hai_app/features/profile/presentation/screens/profile_screen.dart';

class HomeRoot extends StatefulWidget {
  const HomeRoot({super.key});

  @override
  State<HomeRoot> createState() => _HomeRootState();
}

class _HomeRootState extends State<HomeRoot> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [HomeScreen(), ProfileScreen()];

  void _onTabSelected(BuildContext context, int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
    if (index == 0) {
      context.read<HomeCubit>().loadHomeData(isRefresh: true);
    } else if (index == 1) {
      context.read<ProfileCubit>().loadUserData();
    }
  }

  Future<void> _onCenterPressed(BuildContext context) async {
    await Navigator.pushNamed(context, RouteNames.posts);
    if (!context.mounted) return;
    context.read<HomeCubit>().loadHomeData(isRefresh: true);
    context.read<ProfileCubit>().loadUserData();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<HomeCubit>()),
        BlocProvider(create: (_) => getIt<ProfileCubit>()),
      ],
      child: Builder(
        builder: (context) => Scaffold(
          body: IndexedStack(index: _currentIndex, children: _pages),
          bottomNavigationBar: _CustomBottomNavBar(
            currentIndex: _currentIndex,
            onHomeTap: () => _onTabSelected(context, 0),
            onProfileTap: () => _onTabSelected(context, 1),
            onCenterTap: () => _onCenterPressed(context),
          ),
          extendBody: true,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        ),
      ),
    );
  }
}

class _CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final VoidCallback onHomeTap;
  final VoidCallback onProfileTap;
  final VoidCallback onCenterTap;

  const _CustomBottomNavBar({
    required this.currentIndex,
    required this.onHomeTap,
    required this.onProfileTap,
    required this.onCenterTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;

    return SafeArea(
      top: false,
      child: Padding(
        // only horizontal padding, no extra bottom so bar goes lower
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: SizedBox(
          height: 90.h,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // Rounded bar background
              Container(
                height: 68.h,
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(24.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                padding: EdgeInsets.symmetric(horizontal: 18.w),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Home
                    InkWell(
                      onTap: onHomeTap,
                      borderRadius: BorderRadius.circular(18.r),
                      child: _SideNavItem(
                        icon: SvgPicture.asset(
                          AppImages.home,
                          width: 20.w,
                          height: 20.h,
                          colorFilter: ColorFilter.mode(
                            currentIndex == 0 ? AppColors.primary : onSurface,
                            BlendMode.srcIn,
                          ),
                        ),
                        label: s.home,
                        isSelected: currentIndex == 0,
                      ),
                    ),
                    SizedBox(width: 80.w), // space for center pill
                    // Profile
                    InkWell(
                      onTap: onProfileTap,
                      borderRadius: BorderRadius.circular(18.r),
                      child: _SideNavItem(
                        icon: SvgPicture.asset(
                          AppImages.profile,
                          width: 20.w,
                          height: 20.h,
                          colorFilter: ColorFilter.mode(
                            currentIndex == 1 ? AppColors.primary : onSurface,
                            BlendMode.srcIn,
                          ),
                        ),
                        label: s.profile,
                        isSelected: currentIndex == 1,
                      ),
                    ),
                  ],
                ),
              ),

              // Center orange pill button
              Positioned(
                top: 10.h, // adjust this to move it up/down
                child: GestureDetector(
                  onTap: onCenterTap,
                  child: _CenterNavButton(
                    primary: AppColors.primary,
                    isActive: true,
                    label: s.report,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  final Widget icon;
  final String label;
  final bool isSelected;

  const _SideNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color color =
        isSelected ? AppColors.primary : theme.colorScheme.onSurface;

    return Container(
      width: 100.w,
      height: 56.h,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // small top indicator
          Container(
            height: 3.h,
            width: 24.w,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(2.r),
            ),
          ),
          SizedBox(height: 6.h),
          icon,
          SizedBox(height: 4.h),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 9.sp,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _CenterNavButton extends StatelessWidget {
  final Color primary;
  final bool isActive;
  final String label;

  const _CenterNavButton({
    required this.primary,
    required this.isActive,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120.w,
      height: 72.h,
      decoration: BoxDecoration(
        // base orange + shadow
        color: primary,
        borderRadius: BorderRadius.circular(26.r),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
        // white-lines + shapes background image
        image: const DecorationImage(
          image: AssetImage(AppImages.navCenterBg),
          fit: BoxFit.cover,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.camera_alt, color: Colors.white),
          SizedBox(height: 4.h),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}


