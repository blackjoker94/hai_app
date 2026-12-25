import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/core/services/image_service.dart';
import 'package:hai_app/features/profile/data/repo/profile_repo_impl.dart';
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
    isVerified: true,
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
      isVerified: profile.isVerified,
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
      isVerified: profile.isVerified,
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
      isVerified: profile.isVerified,
    );
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<void>> markVerified() async {
    profile = ProfileData(
      userName: profile.userName,
      userAddress: profile.userAddress,
      userRank: profile.userRank,
      points: profile.points,
      photoUrl: profile.photoUrl,
      isVerified: true,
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
      expect(cubit.state.isVerified, isTrue);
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

  group('ProfileRepoImpl', () {
    test('loadProfile preserves local isVerified=true when remote is false and update fails', () async {
      final storage = _InMemorySecureStorage({
        'user_name': 'أحمد',
        'user_address': 'مدينة نصر',
        'user_points': '50',
        'is_verified': 'true',
      });
      final docRef = _FakeDocRef(
        data: {
          'name': 'أحمد',
          'address': 'مدينة نصر',
          'points': 50,
          'isVerified': false,
        },
        failUpdate: true,
      );
      final repo = ProfileRepoImpl(
        storage,
        _FakeFirestore({'users': _FakeCollection({ 'u1': docRef })}),
        _FakeAuthService('u1'),
        null,
      );

      final result = await repo.loadProfile();

      result.fold(
        (failure) => fail('Expected ApiSuccess, got ${failure.message}'),
        (data) => expect(data.isVerified, isTrue),
      );
      expect(storage.data['is_verified'], 'true');
    });
  });
}

class _InMemorySecureStorage implements FlutterSecureStorage {
  final Map<String, String> data;

  _InMemorySecureStorage([Map<String, String>? initial])
      : data = Map<String, String>.from(initial ?? {});

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      data[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      data.remove(key);
    } else {
      data[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    data.remove(key);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthService implements FirebaseAuthService {
  final String? uid;

  _FakeAuthService(this.uid);

  @override
  String? get currentUserId => uid;

  @override
  Stream<User?> get authStateChanges => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFirestore implements FirebaseFirestore {
  final Map<String, _FakeCollection> collections;

  _FakeFirestore(this.collections);

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return collections[collectionPath]!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _FakeCollection implements CollectionReference<Map<String, dynamic>> {
  final Map<String, _FakeDocRef> docs;

  _FakeCollection(this.docs);

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    return docs[path]!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _FakeDocRef implements DocumentReference<Map<String, dynamic>> {
  final Map<String, dynamic> data;
  final bool failUpdate;

  _FakeDocRef({required this.data, this.failUpdate = false});

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([GetOptions? options]) async {
    return _FakeDocSnapshot(data);
  }

  @override
  Future<void> update(Map<Object, Object?> data) async {
    if (failUpdate) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _FakeDocSnapshot implements DocumentSnapshot<Map<String, dynamic>> {
  final Map<String, dynamic> _data;

  _FakeDocSnapshot(this._data);

  @override
  Map<String, dynamic>? data() => _data;

  @override
  bool get exists => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
