import 'package:equatable/equatable.dart';

class CouponOffer extends Equatable {
  final String id;
  final String titleAr;
  final String titleEn;
  final String discountLabel;
  final int costPoints;
  final int validityMonths;

  const CouponOffer({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.discountLabel,
    required this.costPoints,
    required this.validityMonths,
  });

  @override
  List<Object?> get props =>
      [id, titleAr, titleEn, discountLabel, costPoints, validityMonths];
}

class RedeemedCoupon extends Equatable {
  final String id;
  final String offerId;
  final String title;
  final String discountLabel;
  final int costPoints;
  final String code;
  final DateTime redeemedAt;
  final DateTime expiresAt;

  const RedeemedCoupon({
    required this.id,
    required this.offerId,
    required this.title,
    required this.discountLabel,
    required this.costPoints,
    required this.code,
    required this.redeemedAt,
    required this.expiresAt,
  });

  @override
  List<Object?> get props => [
        id,
        offerId,
        title,
        discountLabel,
        costPoints,
        code,
        redeemedAt,
        expiresAt,
      ];
}

class CouponsOverview extends Equatable {
  final int points;
  final List<CouponOffer> offers;
  final List<RedeemedCoupon> redeemed;

  const CouponsOverview({
    required this.points,
    required this.offers,
    required this.redeemed,
  });

  @override
  List<Object?> get props => [points, offers, redeemed];
}
