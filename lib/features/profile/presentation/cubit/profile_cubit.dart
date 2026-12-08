import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/features/home/data/models/hero_progress.dart';
import 'package:injectable/injectable.dart';
import 'profile_state.dart';

@injectable
class ProfileCubit extends Cubit<ProfileState> {
  final FlutterSecureStorage _storage;
  final FirebaseFirestore _firestore;
  final FirebaseAuthService _authService;

  ProfileCubit(
    this._storage,
    this._firestore,
    this._authService,
  ) : super(const ProfileState()) {
    loadUserData();
  }

  Future<void> loadUserData() async {
    var userName = await _storage.read(key: 'user_name') ?? 'المستخدم';
    if (isClosed) return;
    var userAddress = await _storage.read(key: 'user_address') ?? '';
    if (isClosed) return;
    var pointsStr = await _storage.read(key: 'user_points') ?? '0';
    if (isClosed) return;
    var points = int.tryParse(pointsStr) ?? 0;

    final uid = _authService.currentUserId;
    if (uid != null) {
      try {
        final userDoc = await _firestore.collection('users').doc(uid).get();
        if (isClosed) return;
        final data = userDoc.data();
        if (data != null) {
          points = (data['points'] as num?)?.toInt() ?? points;
          userName = data['name'] as String? ?? userName;
          userAddress = data['address'] as String? ?? userAddress;
          await _storage.write(key: 'user_points', value: points.toString());
          await _storage.write(key: 'user_name', value: userName);
          await _storage.write(key: 'user_address', value: userAddress);
        }
      } catch (_) {}
    }

    if (isClosed) return;
    final hero = HeroProgress.fromPoints(points);

    emit(state.copyWith(
      userName: userName,
      userAddress: userAddress,
      userRank: hero.currentRank,
      points: points,
      clearFeedback: true,
    ));
  }

  Future<void> updateProfile({
    required String name,
    required String address,
  }) async {
    final trimmedName = name.trim();
    final trimmedAddress = address.trim();
    if (trimmedName.isEmpty) {
      emit(state.copyWith(feedbackMessage: 'يرجى إدخال الاسم'));
      return;
    }

    emit(state.copyWith(isSaving: true, clearFeedback: true));
    try {
      final uid = _authService.currentUserId;
      if (uid != null) {
        await _firestore.collection('users').doc(uid).update({
          'name': trimmedName,
          'address': trimmedAddress,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        try {
          await _firestore.collection('leaderboard').doc(uid).set({
            'name': trimmedName,
            'points': state.points,
            'rank': state.userRank,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (_) {
          // Best-effort leaderboard sync
        }
      }

      await _storage.write(key: 'user_name', value: trimmedName);
      await _storage.write(key: 'user_address', value: trimmedAddress);
      if (isClosed) return;

      emit(state.copyWith(
        userName: trimmedName,
        userAddress: trimmedAddress,
        isSaving: false,
        feedbackMessage: 'تم تحديث البيانات بنجاح',
      ));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(
        isSaving: false,
        feedbackMessage: 'تعذّر تحديث البيانات، يرجى المحاولة لاحقًا',
      ));
    }
  }
}
