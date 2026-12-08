import 'package:hai_app/features/coupons/domain/entity/coupon_entity.dart';

sealed class CouponsState {
  const CouponsState();
}

class CouponsLoading extends CouponsState {
  const CouponsLoading();
}

class CouponsLoaded extends CouponsState {
  final CouponsOverview overview;
  final String? redeemingOfferId;
  final String? feedbackMessage;
  final bool isErrorFeedback;

  const CouponsLoaded(
    this.overview, {
    this.redeemingOfferId,
    this.feedbackMessage,
    this.isErrorFeedback = false,
  });
}

class CouponsError extends CouponsState {
  final String message;

  const CouponsError(this.message);
}
