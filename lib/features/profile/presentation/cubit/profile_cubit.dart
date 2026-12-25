import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/core/services/image_service.dart';
import 'package:hai_app/features/profile/data/repo/profile_repo_impl.dart';
import 'package:hai_app/features/profile/domain/repo/profile_repository.dart';
import 'package:injectable/injectable.dart';
import 'profile_state.dart';

@injectable
class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepository _repository;
  final ImageService? _imageService;

  /// Legacy constructor kept for generated `injection.config.dart` compatibility.
  ProfileCubit(
    FlutterSecureStorage storage,
    FirebaseFirestore firestore,
    FirebaseAuthService authService,
  )   : _repository = ProfileRepoImpl(storage, firestore, authService, null),
        _imageService = null,
        super(const ProfileState()) {
    loadUserData();
  }

  ProfileCubit.withRepository(
    this._repository,
    this._imageService, {
    bool autoLoad = true,
  }) : super(const ProfileState()) {
    if (autoLoad) {
      loadUserData();
    }
  }

  Future<void> loadUserData() async {
    final result = await _repository.loadProfile();
    if (isClosed) return;

    result.fold(
      (failure) => emit(state.copyWith(feedbackMessage: failure.message)),
      (profile) => emit(
        state.copyWith(
          userName: profile.userName,
          userAddress: profile.userAddress,
          userRank: profile.userRank,
          points: profile.points,
          photoUrl: profile.photoUrl,
          clearPhotoUrl: profile.photoUrl == null,
          isVerified: profile.isVerified,
          clearFeedback: true,
        ),
      ),
    );
  }

  Future<void> updateProfile({
    required String name,
    required String address,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      emit(state.copyWith(feedbackMessage: 'يرجى إدخال الاسم'));
      return;
    }

    emit(state.copyWith(isSaving: true, clearFeedback: true));
    final result = await _repository.updateProfile(
      name: trimmedName,
      address: address,
    );
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          isSaving: false,
          feedbackMessage: failure.message,
        ),
      ),
      (profile) => emit(
        state.copyWith(
          userName: profile.userName,
          userAddress: profile.userAddress,
          userRank: profile.userRank,
          points: profile.points,
          photoUrl: profile.photoUrl,
          clearPhotoUrl: profile.photoUrl == null,
          isVerified: profile.isVerified,
          isSaving: false,
          feedbackMessage: 'تم تحديث البيانات بنجاح',
        ),
      ),
    );
  }

  Future<void> pickAndUploadPhoto({required bool fromCamera}) async {
    final imageService = _imageService;
    if (imageService == null || state.isUploadingPhoto) return;

    final file = await imageService.pickImage(
      fromCamera: fromCamera,
      imageQuality: 80,
    );
    if (isClosed || file == null) return;

    emit(state.copyWith(isUploadingPhoto: true, clearFeedback: true));
    final result = await _repository.uploadProfilePhoto(file.path);
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          isUploadingPhoto: false,
          feedbackMessage: failure.message,
        ),
      ),
      (url) => emit(
        state.copyWith(
          photoUrl: url,
          isUploadingPhoto: false,
          feedbackMessage: 'تم تحديث الصورة الشخصية بنجاح',
        ),
      ),
    );
  }

  Future<void> removePhoto() async {
    if (state.isUploadingPhoto) return;

    emit(state.copyWith(isUploadingPhoto: true, clearFeedback: true));
    final result = await _repository.removeProfilePhoto();
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          isUploadingPhoto: false,
          feedbackMessage: failure.message,
        ),
      ),
      (_) => emit(
        state.copyWith(
          clearPhotoUrl: true,
          isUploadingPhoto: false,
          feedbackMessage: 'تم حذف الصورة الشخصية',
        ),
      ),
    );
  }
}
