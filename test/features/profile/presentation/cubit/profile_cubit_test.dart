import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/core/services/image_service.dart';
import 'package:hai_app/features/profile/domain/entity/profile_data.dart';
import 'package:hai_app/features/profile/domain/repo/profile_repository.dart';
import 'package:hai_app/features/profile/presentation/cubit/profile_cubit.dart';

class _FakeProfileRepo implements ProfileRepository {
  ProfileData profile = const ProfileData(
    userName: 'أحمد',
    userAddress: 'مدينة نصر',
    userRank: 'مساعد',
    points: 100,
    photoUrl: 'https://example.com/old.jpg',
  );
  bool shouldFailUpdate = false;
  bool shouldFailUpload = false;
  bool shouldFailRemove = false;
  String? lastUploadedPath;

  @override
  Future<ApiResult<ProfileData>> loadProfile() async => ApiSuccess(profile);

  @override
  Future<ApiResult<ProfileData>> updateProfile({
    required String name,
    required String address,
  }) async {
    if (shouldFailUpdate) {
      return const ApiFailure(ServerFailure('فشل التحديث'));
    }
    profile = ProfileData(
      userName: name,
      userAddress: address,
      userRank: profile.userRank,
      points: profile.points,
      photoUrl: profile.photoUrl,
    );
    return ApiSuccess(profile);
  }

  @override
  Future<ApiResult<String>> uploadProfilePhoto(String imagePath) async {
    lastUploadedPath = imagePath;
    if (shouldFailUpload) {
      return const ApiFailure(ServerFailure('فشل رفع الصورة'));
    }
    const url = 'https://example.com/new.jpg';
    profile = ProfileData(
      userName: profile.userName,
      userAddress: profile.userAddress,
      userRank: profile.userRank,
      points: profile.points,
      photoUrl: url,
    );
    return const ApiSuccess(url);
  }

  @override
  Future<ApiResult<void>> removeProfilePhoto() async {
    if (shouldFailRemove) {
      return const ApiFailure(ServerFailure('فشل الحذف'));
    }
    profile = ProfileData(
      userName: profile.userName,
      userAddress: profile.userAddress,
      userRank: profile.userRank,
      points: profile.points,
      photoUrl: null,
    );
    return const ApiSuccess(null);
  }
}

class _FakeImageService extends ImageService {
  File? nextFile;

  @override
  Future<File?> pickImage({
    bool fromCamera = false,
    int? imageQuality = 100,
  }) async {
    return nextFile;
  }
}

void main() {
  group('ProfileCubit', () {
    test('loadUserData populates profile fields including photoUrl', () async {
      final repo = _FakeProfileRepo();
      final cubit = ProfileCubit.withRepository(
        repo,
        _FakeImageService(),
        autoLoad: false,
      );

      await cubit.loadUserData();

      expect(cubit.state.userName, 'أحمد');
      expect(cubit.state.userAddress, 'مدينة نصر');
      expect(cubit.state.points, 100);
      expect(cubit.state.userRank, 'مساعد');
      expect(cubit.state.photoUrl, 'https://example.com/old.jpg');
      await cubit.close();
    });

    test('updateProfile emits validation error when name is empty', () async {
      final cubit = ProfileCubit.withRepository(
        _FakeProfileRepo(),
        _FakeImageService(),
        autoLoad: false,
      );

      await cubit.updateProfile(name: '   ', address: 'القاهرة');

      expect(cubit.state.feedbackMessage, 'يرجى إدخال الاسم');
      expect(cubit.state.isSaving, isFalse);
      await cubit.close();
    });

    test('updateProfile updates name and address on success', () async {
      final cubit = ProfileCubit.withRepository(
        _FakeProfileRepo(),
        _FakeImageService(),
        autoLoad: false,
      );

      await cubit.updateProfile(name: 'يوسف', address: 'المعادي');

      expect(cubit.state.userName, 'يوسف');
      expect(cubit.state.userAddress, 'المعادي');
      expect(cubit.state.isSaving, isFalse);
      expect(cubit.state.feedbackMessage, 'تم تحديث البيانات بنجاح');
      await cubit.close();
    });

    test('pickAndUploadPhoto uploads image and updates photoUrl', () async {
      final repo = _FakeProfileRepo();
      final imageService = _FakeImageService()
        ..nextFile = File('test_avatar.jpg');
      final cubit = ProfileCubit.withRepository(
        repo,
        imageService,
        autoLoad: false,
      );
      await cubit.loadUserData();

      await cubit.pickAndUploadPhoto(fromCamera: false);

      expect(repo.lastUploadedPath, 'test_avatar.jpg');
      expect(cubit.state.photoUrl, 'https://example.com/new.jpg');
      expect(cubit.state.isUploadingPhoto, isFalse);
      await cubit.close();
    });

    test('pickAndUploadPhoto does nothing when picker returns null', () async {
      final repo = _FakeProfileRepo();
      final imageService = _FakeImageService()..nextFile = null;
      final cubit = ProfileCubit.withRepository(
        repo,
        imageService,
        autoLoad: false,
      );
      await cubit.loadUserData();

      await cubit.pickAndUploadPhoto(fromCamera: true);

      expect(repo.lastUploadedPath, isNull);
      expect(cubit.state.photoUrl, 'https://example.com/old.jpg');
      expect(cubit.state.isUploadingPhoto, isFalse);
      await cubit.close();
    });

    test('pickAndUploadPhoto preserves existing photoUrl on failure', () async {
      final repo = _FakeProfileRepo()..shouldFailUpload = true;
      final imageService = _FakeImageService()
        ..nextFile = File('test_avatar.jpg');
      final cubit = ProfileCubit.withRepository(
        repo,
        imageService,
        autoLoad: false,
      );
      await cubit.loadUserData();

      await cubit.pickAndUploadPhoto(fromCamera: false);

      expect(cubit.state.photoUrl, 'https://example.com/old.jpg');
      expect(cubit.state.isUploadingPhoto, isFalse);
      expect(cubit.state.feedbackMessage, 'فشل رفع الصورة');
      await cubit.close();
    });

    test('removePhoto clears photoUrl on success', () async {
      final repo = _FakeProfileRepo();
      final cubit = ProfileCubit.withRepository(
        repo,
        _FakeImageService(),
        autoLoad: false,
      );
      await cubit.loadUserData();

      await cubit.removePhoto();

      expect(cubit.state.photoUrl, isNull);
      expect(cubit.state.isUploadingPhoto, isFalse);
      expect(cubit.state.feedbackMessage, 'تم حذف الصورة الشخصية');
      await cubit.close();
    });

    test('removePhoto preserves photoUrl on failure', () async {
      final repo = _FakeProfileRepo()..shouldFailRemove = true;
      final cubit = ProfileCubit.withRepository(
        repo,
        _FakeImageService(),
        autoLoad: false,
      );
      await cubit.loadUserData();

      await cubit.removePhoto();

      expect(cubit.state.photoUrl, 'https://example.com/old.jpg');
      expect(cubit.state.isUploadingPhoto, isFalse);
      expect(cubit.state.feedbackMessage, 'فشل الحذف');
      await cubit.close();
    });
  });
}
