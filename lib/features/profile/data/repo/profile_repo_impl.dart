import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/core/network/errors/error_mapper.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/core/services/cloudinary_service.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/features/home/data/models/hero_progress.dart';
import 'package:hai_app/features/profile/domain/entity/profile_data.dart';
import 'package:hai_app/features/profile/domain/repo/profile_repository.dart';

class ProfileRepoImpl implements ProfileRepository {
  final FlutterSecureStorage _storage;
  final FirebaseFirestore _firestore;
  final FirebaseAuthService _authService;
  final CloudinaryService? _cloudinaryService;

  ProfileRepoImpl(
    this._storage,
    this._firestore,
    this._authService,
    this._cloudinaryService,
  );

  @override
  Future<ApiResult<ProfileData>> loadProfile() async {
    var userName = await _storage.read(key: 'user_name') ?? 'المستخدم';
    var userAddress = await _storage.read(key: 'user_address') ?? '';
    var pointsStr = await _storage.read(key: 'user_points') ?? '0';
    var points = int.tryParse(pointsStr) ?? 0;
    var photoUrl = _normalizePhotoUrl(await _storage.read(key: 'user_photo_url'));
    var isVerified = (await _storage.read(key: 'is_verified')) == 'true';
    final localVerified = isVerified;

    final uid = _authService.currentUserId;
    if (uid != null) {
      try {
        final userDoc = await _firestore.collection('users').doc(uid).get();
        final data = userDoc.data();
        if (data != null) {
          points = (data['points'] as num?)?.toInt() ?? points;
          userName = data['name'] as String? ?? userName;
          userAddress = data['address'] as String? ?? userAddress;
          photoUrl = _normalizePhotoUrl(data['photoUrl'] as String?);
          var remoteVerified = data['isVerified'] as bool? ?? false;
          if (localVerified && !remoteVerified) {
            try {
              await _firestore.collection('users').doc(uid).update({
                'isVerified': true,
                'updatedAt': FieldValue.serverTimestamp(),
              });
              remoteVerified = true;
            } catch (_) {}
          }
          isVerified = remoteVerified || localVerified;
          await _storage.write(key: 'user_points', value: points.toString());
          await _storage.write(key: 'user_name', value: userName);
          await _storage.write(key: 'user_address', value: userAddress);
          await _storage.write(key: 'is_verified', value: isVerified.toString());
          if (photoUrl != null) {
            await _storage.write(key: 'user_photo_url', value: photoUrl);
          } else {
            await _storage.delete(key: 'user_photo_url');
          }
        }
      } catch (_) {
        // Return cached profile data when offline or sync fails.
      }
    }

    final hero = HeroProgress.fromPoints(points);
    return ApiSuccess(
      ProfileData(
        userName: userName,
        userAddress: userAddress,
        userRank: hero.currentRank,
        points: points,
        photoUrl: photoUrl,
        isVerified: isVerified,
      ),
    );
  }

  @override
  Future<ApiResult<ProfileData>> updateProfile({
    required String name,
    required String address,
  }) async {
    final trimmedName = name.trim();
    final trimmedAddress = address.trim();
    if (trimmedName.isEmpty) {
      return const ApiFailure(ServerFailure('يرجى إدخال الاسم'));
    }
    if (trimmedName.length > 100) {
      return const ApiFailure(
        ServerFailure('الاسم يجب ألا يتجاوز 100 حرف'),
      );
    }
    if (trimmedAddress.length > 300) {
      return const ApiFailure(
        ServerFailure('العنوان يجب ألا يتجاوز 300 حرف'),
      );
    }

    try {
      final uid = _authService.currentUserId;
      if (uid == null) {
        return const ApiFailure(
          UnauthorizedFailure('يجب تسجيل الدخول لتعديل البيانات'),
        );
      }
      var points =
          int.tryParse(await _storage.read(key: 'user_points') ?? '0') ?? 0;
      var photoUrl =
          _normalizePhotoUrl(await _storage.read(key: 'user_photo_url'));
      var isVerified = (await _storage.read(key: 'is_verified')) == 'true';
      final localVerified = isVerified;
      var remoteVerified = false;

      final userRef = _firestore.collection('users').doc(uid);
      await userRef.update({
        'name': trimmedName,
        'address': trimmedAddress,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      try {
        final userDoc = await userRef.get();
        final data = userDoc.data();
        if (data != null) {
          points = (data['points'] as num?)?.toInt() ?? points;
          photoUrl = _normalizePhotoUrl(data['photoUrl'] as String?);
          remoteVerified = data['isVerified'] as bool? ?? false;
          if (localVerified && !remoteVerified) {
            try {
              await userRef.update({
                'isVerified': true,
                'updatedAt': FieldValue.serverTimestamp(),
              });
              remoteVerified = true;
            } catch (_) {}
          }
          isVerified = remoteVerified || localVerified;
        }
      } catch (_) {}

      await _syncLeaderboard(
        uid: uid,
        name: trimmedName,
        points: points,
        photoUrl: photoUrl,
        isVerified: remoteVerified ? true : null,
      );

      await _storage.write(key: 'user_name', value: trimmedName);
      await _storage.write(key: 'user_address', value: trimmedAddress);
      await _storage.write(key: 'is_verified', value: isVerified.toString());

      return ApiSuccess(
        ProfileData(
          userName: trimmedName,
          userAddress: trimmedAddress,
          userRank: HeroProgress.fromPoints(points).currentRank,
          points: points,
          photoUrl: photoUrl,
          isVerified: isVerified,
        ),
      );
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } on Failure catch (f) {
      return ApiFailure(f);
    } catch (_) {
      return const ApiFailure(
        ServerFailure('تعذّر تحديث البيانات، يرجى المحاولة لاحقًا'),
      );
    }
  }

  @override
  Future<ApiResult<String>> uploadProfilePhoto(String imagePath) async {
    final uid = _authService.currentUserId;
    if (uid == null) {
      return const ApiFailure(
        UnauthorizedFailure('يجب تسجيل الدخول لتحديث الصورة الشخصية'),
      );
    }
    final cloudinary = _cloudinaryService;
    if (cloudinary == null) {
      return const ApiFailure(
        ServerFailure('خدمة رفع الصور غير متاحة حاليًا'),
      );
    }

    try {
      final url = await cloudinary.uploadImage(File(imagePath));
      final userRef = _firestore.collection('users').doc(uid);
      await userRef.update({
        'photoUrl': url,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final userDoc = await userRef.get();
      final data = userDoc.data();
      final points = (data?['points'] as num?)?.toInt() ??
          int.tryParse(await _storage.read(key: 'user_points') ?? '0') ??
          0;
      final name = (data?['name'] as String?)?.trim() ??
          await _storage.read(key: 'user_name') ??
          'مواطن';

      await _syncLeaderboard(
        uid: uid,
        name: name,
        points: points,
        photoUrl: url,
      );

      await _storage.write(key: 'user_photo_url', value: url);
      return ApiSuccess(url);
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } on Failure catch (f) {
      return ApiFailure(f);
    } catch (_) {
      return const ApiFailure(
        ServerFailure('تعذّر تحديث الصورة الشخصية، يرجى المحاولة لاحقًا'),
      );
    }
  }

  @override
  Future<ApiResult<void>> removeProfilePhoto() async {
    final uid = _authService.currentUserId;
    if (uid == null) {
      return const ApiFailure(
        UnauthorizedFailure('يجب تسجيل الدخول لحذف الصورة الشخصية'),
      );
    }

    try {
      final userRef = _firestore.collection('users').doc(uid);
      await userRef.update({
        'photoUrl': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final userDoc = await userRef.get();
      final data = userDoc.data();
      final points = (data?['points'] as num?)?.toInt() ??
          int.tryParse(await _storage.read(key: 'user_points') ?? '0') ??
          0;
      final name = (data?['name'] as String?)?.trim() ??
          await _storage.read(key: 'user_name') ??
          'مواطن';

      await _syncLeaderboard(
        uid: uid,
        name: name,
        points: points,
        photoUrl: '',
      );

      await _storage.delete(key: 'user_photo_url');
      return const ApiSuccess(null);
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } on Failure catch (f) {
      return ApiFailure(f);
    } catch (_) {
      return const ApiFailure(
        ServerFailure('تعذّر حذف الصورة الشخصية، يرجى المحاولة لاحقًا'),
      );
    }
  }

  @override
  Future<ApiResult<void>> markVerified() async {
    await _storage.write(key: 'is_verified', value: 'true');
    final uid = _authService.currentUserId;
    if (uid != null) {
      var userUpdated = false;
      final userRef = _firestore.collection('users').doc(uid);
      try {
        await userRef.update({
          'isVerified': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        userUpdated = true;
      } catch (_) {
        // Best-effort sync; succeeds locally even if offline or rules pending.
      }
      if (userUpdated) {
        var name = await _storage.read(key: 'user_name') ?? 'مواطن';
        var points =
            int.tryParse(await _storage.read(key: 'user_points') ?? '0') ?? 0;
        var photoUrl =
            _normalizePhotoUrl(await _storage.read(key: 'user_photo_url'));
        try {
          final userDoc = await userRef.get();
          final data = userDoc.data();
          if (data != null) {
            name = (data['name'] as String?)?.trim() ?? name;
            points = (data['points'] as num?)?.toInt() ?? points;
            photoUrl = _normalizePhotoUrl(data['photoUrl'] as String?) ??
                photoUrl;
          }
        } catch (_) {}
        await _syncLeaderboard(
          uid: uid,
          name: name,
          points: points,
          photoUrl: photoUrl,
          isVerified: true,
        );
      }
    }
    return const ApiSuccess(null);
  }

  Future<void> _syncLeaderboard({
    required String uid,
    required String name,
    required int points,
    String? photoUrl,
    bool? isVerified,
  }) async {
    try {
      await _firestore.collection('leaderboard').doc(uid).set(
        {
          'name': name.trim().isEmpty ? 'مواطن' : name.trim(),
          'points': points < 0 ? 0 : points,
          'rank': HeroProgress.fromPoints(points).currentRank,
          'photoUrl': photoUrl ?? '',
          if (isVerified != null) 'isVerified': isVerified,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (_) {
      // Best-effort leaderboard sync
    }
  }

  String? _normalizePhotoUrl(String? raw) {
    final trimmed = raw?.trim();
    return (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
  }
}
