import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hai_app/features/coupons/domain/entity/coupon_entity.dart';
import 'package:hai_app/features/coupons/domain/repo/coupons_repository.dart';
import 'package:hai_app/features/coupons/presentation/cubit/coupons_state.dart';

class CouponsCubit extends Cubit<CouponsState> {
  final CouponsRepository _repo;

  CouponsCubit(this._repo) : super(const CouponsLoading());

  Future<void> loadCoupons() async {
    emit(const CouponsLoading());
    final result = await _repo.getCouponsOverview();
    if (isClosed) return;

    result.fold(
      (failure) => emit(CouponsError(failure.message)),
      (overview) => emit(CouponsLoaded(overview)),
    );
  }

  Future<void> redeemOffer(CouponOffer offer) async {
    final currentState = state;
    if (currentState is! CouponsLoaded) return;
    if (currentState.redeemingOfferId != null) return;

    if (currentState.overview.points < offer.costPoints) {
      emit(
        CouponsLoaded(
          currentState.overview,
          feedbackMessage: 'نقاطك الحالية غير كافية لهذا الكوبون',
          isErrorFeedback: true,
        ),
      );
      return;
    }

    emit(
      CouponsLoaded(
        currentState.overview,
        redeemingOfferId: offer.id,
      ),
    );

    final result = await _repo.redeemCoupon(offer);
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        CouponsLoaded(
          currentState.overview,
          feedbackMessage: failure.message,
          isErrorFeedback: true,
        ),
      ),
      (updatedOverview) => emit(
        CouponsLoaded(
          updatedOverview,
          feedbackMessage: 'تم استبدال الكوبون بنجاح!',
          isErrorFeedback: false,
        ),
      ),
    );
  }
}
