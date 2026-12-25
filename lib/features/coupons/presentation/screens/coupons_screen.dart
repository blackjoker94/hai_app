import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:hai_app/core/di/injection.dart';
import 'package:hai_app/core/l10n/app_strings.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/styling/app_images.dart';
import 'package:hai_app/core/styling/app_padding.dart';
import 'package:hai_app/core/styling/app_text.dart';
import 'package:hai_app/core/styling/app_text_styles.dart';
import 'package:hai_app/features/coupons/data/repo/coupons_repo_impl.dart';
import 'package:hai_app/features/coupons/domain/entity/coupon_entity.dart';
import 'package:hai_app/features/coupons/presentation/cubit/coupons_cubit.dart';
import 'package:hai_app/features/coupons/presentation/cubit/coupons_state.dart';

class CouponsScreen extends StatelessWidget {
  const CouponsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocProvider(
      create: (_) => getIt<CouponsCubit>()..loadCoupons(),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).cardColor,
          elevation: 0,
          leading: IconButton(
            icon: SvgPicture.asset(
              AppImages.rightArrow,
              width: 24.w,
              height: 24.h,
              colorFilter: ColorFilter.mode(
                Theme.of(context).colorScheme.onSurface,
                BlendMode.srcIn,
              ),
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: AppText.h1(s.couponsTitle, fullWidth: false),
          centerTitle: true,
        ),
        body: BlocConsumer<CouponsCubit, CouponsState>(
          listener: (context, state) {
            if (state is CouponsLoaded && state.feedbackMessage != null) {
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
              CouponsLoading() => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              CouponsError(:final message) => Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.w),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(message, textAlign: TextAlign.center),
                        SizedBox(height: 16.h),
                        ElevatedButton(
                          onPressed: () =>
                              context.read<CouponsCubit>().loadCoupons(),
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
              CouponsLoaded(:final overview, :final redeemingOfferId) =>
                RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => context.read<CouponsCubit>().loadCoupons(),
                  child: ListView(
                    padding: EdgeInsets.all(16.w),
                    children: [
                      _PointsBanner(points: overview.points, s: s),
                      SizedBox(height: 20.h),
                      AppText.h2(s.availableRewards, fullWidth: false),
                      SizedBox(height: 12.h),
                      ...overview.offers.map(
                        (offer) => _OfferTile(
                          offer: offer,
                          userPoints: overview.points,
                          isRedeeming: redeemingOfferId == offer.id,
                          isAnyRedeeming: redeemingOfferId != null,
                          s: s,
                          onRedeem: () =>
                              context.read<CouponsCubit>().redeemOffer(offer),
                        ),
                      ),
                      SizedBox(height: 20.h),
                      AppText.h2(s.myRedeemedCoupons, fullWidth: false),
                      SizedBox(height: 12.h),
                      if (overview.redeemed.isEmpty)
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 16.h),
                          child: Center(
                            child: AppText.x2(
                              s.isEnglish
                                  ? 'No redeemed coupons yet.'
                                  : 'لم تقم باستبدال أي كوبونات بعد.',
                              color: AppColors.x3,
                              fullWidth: false,
                            ),
                          ),
                        )
                      else
                        ...overview.redeemed.map(
                          (coupon) => _RedeemedCouponCard(coupon: coupon, s: s),
                        ),
                    ],
                  ),
                ),
            };
          },
        ),
      ),
    );
  }
}

class _PointsBanner extends StatelessWidget {
  final int points;
  final AppStrings s;

  const _PointsBanner({required this.points, required this.s});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.primary.withValues(alpha: 0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.isEnglish ? 'Available Points' : 'رصيدك الحالي',
                style: AppTextStyles.x2(color: Colors.white),
              ),
              SizedBox(height: 4.h),
              Text(
                '$points ${s.points}',
                style: AppTextStyles.h1(color: Colors.white),
              ),
            ],
          ),
          const Icon(Icons.card_giftcard, color: Colors.white, size: 36),
        ],
      ),
    );
  }
}

class _OfferTile extends StatelessWidget {
  final CouponOffer offer;
  final int userPoints;
  final bool isRedeeming;
  final bool isAnyRedeeming;
  final AppStrings s;
  final VoidCallback onRedeem;

  const _OfferTile({
    required this.offer,
    required this.userPoints,
    required this.isRedeeming,
    required this.isAnyRedeeming,
    required this.s,
    required this.onRedeem,
  });

  @override
  Widget build(BuildContext context) {
    final canAfford = userPoints >= offer.costPoints;
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14.r),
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
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Text(
              offer.discountLabel,
              style: AppTextStyles.h2(color: AppColors.primary)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.isEnglish ? offer.titleEn : offer.titleAr,
                  style: AppTextStyles.x1(
                    color: Theme.of(context).colorScheme.onSurface,
                  ).copyWith(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 4.h),
                Text(
                  '${offer.costPoints} ${s.points}',
                  style: AppTextStyles.x3(color: AppColors.primary),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: (!canAfford || isAnyRedeeming) ? null : onRedeem,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              disabledBackgroundColor: AppColors.x3.withValues(alpha: 0.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
            child: isRedeeming
                ? SizedBox(
                    width: 16.w,
                    height: 16.h,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    s.redeem,
                    style: const TextStyle(color: Colors.white),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RedeemedCouponCard extends StatelessWidget {
  final RedeemedCoupon coupon;
  final AppStrings s;

  const _RedeemedCouponCard({required this.coupon, required this.s});

  String _localizedTitle() {
    if (!s.isEnglish) return coupon.title;
    for (final offer in CouponsRepoImpl.defaultOffers) {
      if (offer.id == coupon.offerId) {
        return offer.titleEn;
      }
    }
    return coupon.title;
  }

  @override
  Widget build(BuildContext context) {
    final exp =
        '${coupon.expiresAt.year}/${coupon.expiresAt.month.toString().padLeft(2, '0')}';

    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          image: const DecorationImage(
            image: AssetImage(AppImages.couponBg),
            fit: BoxFit.fill,
          ),
          borderRadius: BorderRadius.circular(22.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              offset: const Offset(0, 6),
              blurRadius: 8,
            ),
          ],
        ),
        child: Padding(
          padding: AppPadding.symmetricPadding(20, 20),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppText.h1(
                      coupon.discountLabel,
                      color: AppColors.primary,
                      fullWidth: false,
                    ),
                    SizedBox(height: 8.h),
                    AppText.x2(
                      s.isEnglish ? 'Expires $exp' : 'ينتهي في $exp',
                      color: AppColors.h2,
                      fullWidth: false,
                    ),
                  ],
                ),
                SizedBox(width: 16.w),
                DottedBorder(
                  options: CustomPathDottedBorderOptions(
                    padding: EdgeInsets.zero,
                    color: Colors.black,
                    strokeWidth: 2,
                    dashPattern: const [6, 3],
                    customPath: (size) {
                      return Path()
                        ..moveTo(0, 0)
                        ..lineTo(0, size.height);
                    },
                  ),
                  child: const SizedBox(width: 1),
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText.x1(
                        _localizedTitle(),
                        color: AppColors.primary,
                        fullWidth: false,
                      ),
                      SizedBox(height: 8.h),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: coupon.code));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(s.copiedVoucher),
                              backgroundColor: AppColors.success,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                coupon.code,
                                style: AppTextStyles.x2(color: AppColors.h1)
                                    .copyWith(fontWeight: FontWeight.bold),
                              ),
                              SizedBox(width: 6.w),
                              const Icon(
                                Icons.copy_rounded,
                                size: 14,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
