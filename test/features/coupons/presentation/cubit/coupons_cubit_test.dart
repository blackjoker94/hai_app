import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/features/coupons/domain/entity/coupon_entity.dart';
import 'package:hai_app/features/coupons/domain/repo/coupons_repository.dart';
import 'package:hai_app/features/coupons/presentation/cubit/coupons_cubit.dart';
import 'package:hai_app/features/coupons/presentation/cubit/coupons_state.dart';

class _FakeCouponsRepo implements CouponsRepository {
  int points;
  int redeemCallCount = 0;
  Completer<ApiResult<CouponsOverview>>? pendingRedeem;
  final List<RedeemedCoupon> redeemed = [];

  _FakeCouponsRepo({this.points = 100});

  static const offer = CouponOffer(
    id: 'metro_22',
    titleAr: 'تذكرة مترو',
    titleEn: 'Metro Ticket',
    discountLabel: '50%',
    costPoints: 50,
    validityMonths: 3,
  );

  @override
  Future<ApiResult<CouponsOverview>> getCouponsOverview() async {
    return ApiSuccess(
      CouponsOverview(
        points: points,
        offers: const [offer],
        redeemed: List.from(redeemed),
      ),
    );
  }

  @override
  Future<ApiResult<CouponsOverview>> redeemCoupon(CouponOffer offer) async {
    redeemCallCount++;
    if (pendingRedeem != null) {
      return pendingRedeem!.future;
    }
    if (points < offer.costPoints) {
      return const ApiFailure(ServerFailure('نقاطك غير كافية'));
    }
    points -= offer.costPoints;
    redeemed.add(
      RedeemedCoupon(
        id: 'c1',
        offerId: offer.id,
        title: offer.titleAr,
        discountLabel: offer.discountLabel,
        costPoints: offer.costPoints,
        code: 'HAI-1234-ABCD',
        redeemedAt: DateTime(2026, 1, 1),
        expiresAt: DateTime(2026, 4, 1),
      ),
    );
    return getCouponsOverview();
  }
}

void main() {
  group('CouponsCubit', () {
    test('redeems coupon and deducts points when balance is sufficient', () async {
      final cubit = CouponsCubit(_FakeCouponsRepo(points: 100));
      await cubit.loadCoupons();
      await cubit.redeemOffer(_FakeCouponsRepo.offer);

      expect(cubit.state, isA<CouponsLoaded>());
      final loaded = cubit.state as CouponsLoaded;
      expect(loaded.overview.points, 50);
      expect(loaded.overview.redeemed.length, 1);
      expect(loaded.isErrorFeedback, isFalse);
      await cubit.close();
    });

    test('blocks redemption with error feedback when points are insufficient', () async {
      final cubit = CouponsCubit(_FakeCouponsRepo(points: 20));
      await cubit.loadCoupons();
      await cubit.redeemOffer(_FakeCouponsRepo.offer);

      expect(cubit.state, isA<CouponsLoaded>());
      final loaded = cubit.state as CouponsLoaded;
      expect(loaded.overview.points, 20);
      expect(loaded.overview.redeemed, isEmpty);
      expect(loaded.isErrorFeedback, isTrue);
      await cubit.close();
    });

    test('ignores concurrent redeemOffer calls while redemption is in flight', () async {
      final repo = _FakeCouponsRepo(points: 100);
      final completer = Completer<ApiResult<CouponsOverview>>();
      repo.pendingRedeem = completer;

      final cubit = CouponsCubit(repo);
      await cubit.loadCoupons();

      final first = cubit.redeemOffer(_FakeCouponsRepo.offer);
      final second = cubit.redeemOffer(_FakeCouponsRepo.offer);

      expect(repo.redeemCallCount, 1);

      repo.pendingRedeem = null;
      repo.points = 50;
      completer.complete(await repo.getCouponsOverview());
      await Future.wait([first, second]);

      expect(repo.redeemCallCount, 1);
      expect((cubit.state as CouponsLoaded).overview.points, 50);
      await cubit.close();
    });
  });
}
