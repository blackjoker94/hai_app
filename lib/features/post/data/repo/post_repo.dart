import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hai_app/core/network/errors/error_mapper.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/core/services/cloudinary_service.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/features/home/data/models/hero_progress.dart';
import 'package:hai_app/features/post/data/models/post_model.dart';
import 'package:injectable/injectable.dart';

class NearbyDuplicateIssue {
  final String id;
  final String category;
  final String title;
  final String district;
  final int upvotes;
  final double distanceMeters;

  const NearbyDuplicateIssue({
    required this.id,
    required this.category,
    required this.title,
    required this.district,
    required this.upvotes,
    required this.distanceMeters,
  });
}

@lazySingleton
class PostRepo {
  final FirebaseFirestore _firestore;
  final FirebaseAuthService _authService;
  final FlutterSecureStorage _storage;
  final CloudinaryService _cloudinaryService;

  PostRepo(
    this._firestore,
    this._authService,
    this._storage,
    this._cloudinaryService,
  );

  Future<PostModel> createPost({
    required File image,
    required double lat,
    required double lng,
    required String title,
    String district = 'القاهرة',
    String description = '',
    String severity = 'medium',
    String department = '',
    Map<String, dynamic>? aiFeedback,
  }) async {
    try {
      final user = _authService.currentUser;
      final userId = user?.uid;
      if (userId == null) {
        throw const ServerFailure('يجب تسجيل الدخول لإنشاء بلاغ');
      }

      // 1. Upload image to Cloudinary
      final imageUrl = await _cloudinaryService.uploadImage(image);

      // 2. Fetch user name
      final userName = await _storage.read(key: 'user_name') ??
          user?.displayName ??
          'مواطن';
      final userRef = _firestore.collection('users').doc(userId);

      // 3. Atomic Batch Write: Post + Active Issue + User Points
      final batch = _firestore.batch();
      final postDocRef = _firestore.collection('posts').doc();
      final activeIssueRef =
          _firestore.collection('active_issues').doc(postDocRef.id);

      final safeTitle = _clamp(
        title.trim().isEmpty ? 'trash' : title.trim(),
        50,
      );
      final safeDistrict = _clamp(
        district.trim().isEmpty ? 'القاهرة' : district.trim(),
        100,
      );
      final safeDescription = _clamp(description.trim(), 500);
      final safeDepartment = _clamp(department.trim(), 100);
      final safeCreatorName = _clamp(
        userName.trim().isEmpty ? 'مواطن' : userName.trim(),
        100,
      );

      final postData = <String, dynamic>{
        'title': safeTitle,
        'imageUrl': imageUrl,
        'location': {
          'lat': lat,
          'long': lng,
        },
        'district': safeDistrict,
        'status': 'قيد المراجعه',
        'severity': severity,
        'upvotes': 1,
        'creatorId': userId,
        'creatorName': safeCreatorName,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (safeDescription.isNotEmpty) {
        postData['description'] = safeDescription;
      }
      if (safeDepartment.isNotEmpty) {
        postData['department'] = safeDepartment;
      }
      if (aiFeedback != null) {
        postData['aiFeedback'] = aiFeedback;
      }

      batch.set(postDocRef, postData);
      batch.set(activeIssueRef, {
        'category': safeTitle,
        'title': safeTitle,
        'district': safeDistrict,
        'lat': lat,
        'long': lng,
        'status': 'قيد المراجعه',
        'severity': severity,
        'upvotes': 1,
        'upvotedBy': [userId],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.update(userRef, {'points': FieldValue.increment(25)});

      await batch.commit();

      // 4. Fetch authoritative points from Firestore to prevent drift
      final userDoc = await userRef.get();
      final actualPoints = (userDoc.data()?['points'] as num?)?.toInt() ?? 25;
      final photoUrl = (userDoc.data()?['photoUrl'] as String?)?.trim();

      // 5. Update cached points in secure storage & best-effort leaderboard sync
      await _storage.write(key: 'user_points', value: actualPoints.toString());
      await _syncLeaderboard(
        userId: userId,
        name: safeCreatorName,
        points: actualPoints,
        photoUrl: photoUrl,
      );

      return PostModel(
        id: postDocRef.id,
        imageUrl: imageUrl,
        lat: lat,
        lng: lng,
        creatorId: userId,
        userPoints: actualPoints,
        creatorName: safeCreatorName,
      );
    } on FirebaseException catch (e) {
      throw mapFirebaseException(e);
    } catch (e) {
      if (e is Failure) rethrow;
      throw ServerFailure(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<NearbyDuplicateIssue?> findNearbyDuplicate({
    required double lat,
    required double lng,
    required String category,
    double radiusMeters = 100,
  }) async {
    try {
      final uid = _authService.currentUserId;
      final snapshot = await _firestore
          .collection('active_issues')
          .where('category', isEqualTo: category.toLowerCase())
          .get();

      NearbyDuplicateIssue? closest;
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final status = (data['status'] as String? ?? '').trim();
        if (status == 'تم التصليح' || status == 'تم حل المشكلة يا بطل') {
          continue;
        }
        final upvotedBy = (data['upvotedBy'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [];
        if (uid != null && upvotedBy.contains(uid)) {
          continue;
        }

        final issueLat = (data['lat'] as num?)?.toDouble();
        final issueLng = (data['long'] as num?)?.toDouble();
        if (issueLat == null || issueLng == null) continue;

        final distance = Geolocator.distanceBetween(
          lat,
          lng,
          issueLat,
          issueLng,
        );
        if (distance <= radiusMeters &&
            (closest == null || distance < closest.distanceMeters)) {
          closest = NearbyDuplicateIssue(
            id: doc.id,
            category: data['category'] as String? ?? category,
            title: data['title'] as String? ?? category,
            district: data['district'] as String? ?? '',
            upvotes: (data['upvotes'] as num?)?.toInt() ?? 1,
            distanceMeters: distance,
          );
        }
      }
      return closest;
    } catch (_) {
      return null;
    }
  }

  Future<int> upvoteIssue(String issueId) async {
    try {
      final user = _authService.currentUser;
      final userId = user?.uid;
      if (userId == null) {
        throw const ServerFailure('يجب تسجيل الدخول لتأكيد المشكلة');
      }

      final userName = await _storage.read(key: 'user_name') ??
          user?.displayName ??
          'مواطن';
      final userRef = _firestore.collection('users').doc(userId);
      final userDoc = await userRef.get();
      final currentPoints = (userDoc.data()?['points'] as num?)?.toInt() ?? 0;
      final nextPoints = currentPoints + 10;

      final issueRef = _firestore.collection('active_issues').doc(issueId);

      final batch = _firestore.batch();
      batch.update(issueRef, {
        'upvotes': FieldValue.increment(1),
        'upvotedBy': FieldValue.arrayUnion([userId]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.update(userRef, {'points': FieldValue.increment(10)});

      await batch.commit();
      final updatedDoc = await userRef.get();
      final actualPoints =
          (updatedDoc.data()?['points'] as num?)?.toInt() ?? nextPoints;
      final photoUrl = (updatedDoc.data()?['photoUrl'] as String?)?.trim();
      await _storage.write(key: 'user_points', value: actualPoints.toString());
      await _syncLeaderboard(
        userId: userId,
        name: _clamp(userName.trim().isEmpty ? 'مواطن' : userName.trim(), 100),
        points: actualPoints,
        photoUrl: photoUrl,
      );
      return actualPoints;
    } on FirebaseException catch (e) {
      throw mapFirebaseException(e);
    } catch (e) {
      if (e is Failure) rethrow;
      throw ServerFailure(e.toString().replaceAll('Exception: ', ''));
    }
  }

  String _clamp(String value, int maxLen) =>
      value.length <= maxLen ? value : value.substring(0, maxLen);

  Future<void> _syncLeaderboard({
    required String userId,
    required String name,
    required int points,
    String? photoUrl,
  }) async {
    try {
      await _firestore.collection('leaderboard').doc(userId).set(
        {
          'name': name,
          'points': points,
          'rank': HeroProgress.fromPoints(points).currentRank,
          'photoUrl': photoUrl ?? '',
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (_) {
      // Best-effort leaderboard sync
    }
  }
}
