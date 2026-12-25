// lib/features/auth/data/repo/auth_repo.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hai_app/core/network/errors/error_mapper.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/features/auth/data/model/user.dart';
import 'package:hai_app/features/home/data/models/hero_progress.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class AuthRepo {
  final FirebaseAuthService _authService;
  final FirebaseFirestore _firestore;
  final FlutterSecureStorage _storage;

  AuthRepo(this._authService, this._firestore, this._storage);

  Future<bool> isLoggedIn() async {
    return _authService.isLoggedIn;
  }

  Future<User> login(String email, String password) async {
    final trimmedEmail = email.trim();
    try {
      final credential = await _authService.signInWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );

      final uid = credential.user?.uid;
      if (uid == null) {
        throw const ServerFailure('فشل تسجيل الدخول، يرجى المحاولة مرة أخرى');
      }

      final doc = await _firestore.collection('users').doc(uid).get();
      final data = doc.data();

      final User user;
      if (doc.exists && data != null) {
        user = User.fromFirestore(data, uid);
      } else {
        // Auto-provision profile for console-created accounts (e.g., admin or testing)
        final rawDefaultName = (credential.user?.displayName?.isNotEmpty == true)
            ? credential.user!.displayName!
            : trimmedEmail.split('@').first;
        final safeName = _clamp(
          rawDefaultName.trim().isNotEmpty ? rawDefaultName.trim() : 'مستخدم',
          100,
        );
        // Firestore rules deny client self-provisioning with isAdmin: true;
        // admin roles must be assigned server-side.
        const isAdmin = false;
        user = User(
          userId: uid,
          isAdmin: isAdmin,
          name: safeName,
          nationalId: '00000000000000',
          address: 'القاهرة',
          email: _clamp(trimmedEmail, 254),
          points: 0,
        );
        await _firestore.collection('users').doc(uid).set({
          ...user.toFirestore(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      await _saveSession(user: user);
      await _syncLeaderboard(user);
      return user;
    } on FirebaseException catch (e) {
      throw mapFirebaseException(e);
    } catch (e) {
      if (e is Failure) rethrow;
      throw ServerFailure(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<User> register({
    required String name,
    required String email,
    required String password,
    required String address,
    required String nationalId,
  }) async {
    final trimmedName = _clamp(name.trim(), 100);
    final trimmedEmail = _clamp(email.trim(), 254);
    final trimmedAddress = _clamp(address.trim(), 300);
    final trimmedNationalId = _clamp(nationalId.trim(), 30);

    try {
      final credential = await _authService.signUpWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );

      final uid = credential.user?.uid;
      if (uid == null) {
        throw const ServerFailure('فشل إنشاء الحساب، يرجى المحاولة مرة أخرى');
      }

      final user = User(
        userId: uid,
        isAdmin: false,
        name: trimmedName,
        nationalId: trimmedNationalId,
        address: trimmedAddress,
        email: trimmedEmail,
        points: 0,
      );

      final userData = {
        ...user.toFirestore(),
        'createdAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('users').doc(uid).set(userData);
      await _saveSession(user: user);
      await _syncLeaderboard(user);

      return user;
    } on FirebaseException catch (e) {
      throw mapFirebaseException(e);
    } catch (e) {
      if (e is Failure) rethrow;
      throw ServerFailure(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _authService.sendPasswordResetEmail(email);
    } catch (e) {
      if (e is Failure) rethrow;
      throw ServerFailure(e.toString().replaceAll('Exception: ', ''));
    }
  }

  String _clamp(String value, int maxLen) =>
      value.length <= maxLen ? value : value.substring(0, maxLen);

  Future<void> _syncLeaderboard(User user) async {
    try {
      await _firestore.collection('leaderboard').doc(user.userId).set({
        'name': user.name,
        'points': user.points,
        'rank': HeroProgress.fromPoints(user.points).currentRank,
        'photoUrl': user.photoUrl ?? '',
        'isVerified': user.isVerified,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Best-effort sync
    }
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      await _authService.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );
    } catch (e) {
      if (e is Failure) rethrow;
      throw ServerFailure(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> logout() async {
    await _authService.signOut();
    await _storage.deleteAll();
    if (Hive.isBoxOpen('cached')) {
      final box = Hive.box('cached');
      await box.delete('seen_report_statuses');
      await box.delete('read_notification_ids');
    }
  }

  // ── PRIVATE HELPER ─────────────────────────────────────────────────────────

  Future<void> _saveSession({required User user}) async {
    await _storage.write(key: 'user_id', value: user.userId);
    await _storage.write(key: 'user_name', value: user.name);
    await _storage.write(key: 'user_email', value: user.email);
    await _storage.write(key: 'user_address', value: user.address);
    await _storage.write(key: 'user_national_id', value: user.nationalId);
    await _storage.write(key: 'user_points', value: user.points.toString());
    await _storage.write(key: 'is_admin', value: user.isAdmin.toString());
    await _storage.write(key: 'is_verified', value: user.isVerified.toString());
    if (user.photoUrl != null && user.photoUrl!.isNotEmpty) {
      await _storage.write(key: 'user_photo_url', value: user.photoUrl);
    } else {
      await _storage.delete(key: 'user_photo_url');
    }
  }
}
