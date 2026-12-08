import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/features/coupons/domain/entity/coupon_entity.dart';

abstract class CouponsRepository {
  Future<ApiResult<CouponsOverview>> getCouponsOverview();
  Future<ApiResult<CouponsOverview>> redeemCoupon(CouponOffer offer);
}
