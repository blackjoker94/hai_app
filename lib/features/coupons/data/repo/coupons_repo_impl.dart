import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/core/network/errors/error_mapper.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/features/coupons/domain/entity/coupon_entity.dart';
import 'package:hai_app/features/coupons/domain/repo/coupons_repository.dart';
import 'package:hai_app/features/home/data/models/hero_progress.dart';

class CouponsRepoImpl implements CouponsRepository {
  static const List<CouponOffer> defaultOffers = [
    CouponOffer(
      id: 'metro_22',
      titleAr: 'تذكرة مترو بقيمة 22 جنيه',
      titleEn: 'Metro Ticket Voucher (22 EGP)',
      discountLabel: '50%',
      costPoints: 50,
      validityMonths: 3,
    ),
    CouponOffer(
      id: 'monorail_35',
      titleAr: 'تذكرة مونوريل بقيمة 35 جنيه',
      titleEn: 'Monorail Ticket Voucher (35 EGP)',
      discountLabel: '40%',
      costPoints: 100,
      validityMonths: 3,
    ),
    CouponOffer(
      id: 'grocery_100',
      titleAr: 'قسيمة تموين غذائي بقيمة 100 جنيه',
      titleEn: 'Food Supply Voucher (100 EGP)',
      discountLabel: '25%',
      costPoints: 200,
      validityMonths: 6,
    ),
  ];

  final FirebaseFirestore _firestore;
  final FirebaseAuthService _authService;
  final FlutterSecureStorage _storage;

  CouponsRepoImpl(
    this._firestore,
    this._authService,
    this._storage,
  );

  @override
  Future<ApiResult<CouponsOverview>> getCouponsOverview() async {
    try {
      final uid = _authService.currentUserId;
      if (uid == null) {
        return const ApiFailure(
          UnauthorizedFailure('يجب تسجيل الدخول لعرض الكوبونات'),
        );
      }

      final userDoc = await _firestore.collection('users').doc(uid).get();
      final points = (userDoc.data()?['points'] as num?)?.toInt() ?? 0;
      await _storage.write(key: 'user_points', value: points.toString());

      final couponsSnap = await _firestore
          .collection('users')
          .doc(uid)
          .collection('coupons')
          .orderBy('redeemedAt', descending: true)
          .get();

      final redeemed = couponsSnap.docs.map(_mapCouponDoc).toList();

      return ApiSuccess(
        CouponsOverview(
          points: points,
          offers: defaultOffers,
          redeemed: redeemed,
        ),
      );
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } catch (e) {
      return ApiFailure(ServerFailure('تعذّر تحميل الكوبونات: $e'));
    }
  }

  @override
  Future<ApiResult<CouponsOverview>> redeemCoupon(CouponOffer offer) async {
    try {
      final uid = _authService.currentUserId;
      if (uid == null) {
        return const ApiFailure(
          UnauthorizedFailure('يجب تسجيل الدخول لاستبدال الكوبون'),
        );
      }

      final userRef = _firestore.collection('users').doc(uid);
      final userDoc = await userRef.get();
      final userData = userDoc.data() ?? {};
      final currentPoints = (userData['points'] as num?)?.toInt() ?? 0;
      final userName = (userData['name'] as String?) ??
          await _storage.read(key: 'user_name') ??
          'مواطن';

      if (currentPoints < offer.costPoints) {
        return const ApiFailure(
          ServerFailure('نقاطك الحالية غير كافية لهذا الكوبون'),
        );
      }

      final newPoints = currentPoints - offer.costPoints;
      final now = DateTime.now();
      final expiresAt = DateTime(
        now.year,
        now.month + offer.validityMonths,
        now.day,
      );
      final code = _generateCode();
      final couponRef = userRef.collection('coupons').doc();

      final batch = _firestore.batch();
      batch.update(userRef, {'points': newPoints});
      batch.set(couponRef, {
        'offerId': offer.id,
        'title': offer.titleAr,
        'discountLabel': offer.discountLabel,
        'costPoints': offer.costPoints,
        'code': code,
        'redeemedAt': Timestamp.fromDate(now),
        'expiresAt': Timestamp.fromDate(expiresAt),
      });

      await batch.commit();
      try {
        final photoUrl = (userData['photoUrl'] as String?)?.trim();
        await _firestore.collection('leaderboard').doc(uid).set(
          {
            'name': userName,
            'points': newPoints,
            'rank': HeroProgress.fromPoints(newPoints).currentRank,
            if (photoUrl != null && photoUrl.isNotEmpty) 'photoUrl': photoUrl,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      } catch (_) {
        // Best-effort leaderboard sync
      }
      await _storage.write(key: 'user_points', value: newPoints.toString());

      return await getCouponsOverview();
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } catch (e) {
      return ApiFailure(ServerFailure('فشل استبدال الكوبون: $e'));
    }
  }

  RedeemedCoupon _mapCouponDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final redeemedTs = data['redeemedAt'];
    final expiresTs = data['expiresAt'];

    return RedeemedCoupon(
      id: doc.id,
      offerId: data['offerId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      discountLabel: data['discountLabel'] as String? ?? '',
      costPoints: (data['costPoints'] as num?)?.toInt() ?? 0,
      code: data['code'] as String? ?? '',
      redeemedAt:
          redeemedTs is Timestamp ? redeemedTs.toDate() : DateTime.now(),
      expiresAt:
          expiresTs is Timestamp ? expiresTs.toDate() : DateTime.now(),
    );
  }

  String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random.secure();
    String chunk() => List.generate(
          4,
          (_) => chars[rand.nextInt(chars.length)],
        ).join();
    return 'HAI-${chunk()}-${chunk()}';
  }
}
