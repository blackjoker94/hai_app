import 'package:equatable/equatable.dart';

class ProfileState extends Equatable {
  final String userName;
  final String userAddress;
  final String userRank;
  final int points;
  final String? photoUrl;
  final bool isVerified;
  final bool isSaving;
  final bool isUploadingPhoto;
  final String? feedbackMessage;

  const ProfileState({
    this.userName = '',
    this.userAddress = '',
    this.userRank = '',
    this.points = 0,
    this.photoUrl,
    this.isVerified = false,
    this.isSaving = false,
    this.isUploadingPhoto = false,
    this.feedbackMessage,
  });

  ProfileState copyWith({
    String? userName,
    String? userAddress,
    String? userRank,
    int? points,
    String? photoUrl,
    bool clearPhotoUrl = false,
    bool? isVerified,
    bool? isSaving,
    bool? isUploadingPhoto,
    String? feedbackMessage,
    bool clearFeedback = false,
  }) {
    return ProfileState(
      userName: userName ?? this.userName,
      userAddress: userAddress ?? this.userAddress,
      userRank: userRank ?? this.userRank,
      points: points ?? this.points,
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
      isVerified: isVerified ?? this.isVerified,
      isSaving: isSaving ?? this.isSaving,
      isUploadingPhoto: isUploadingPhoto ?? this.isUploadingPhoto,
      feedbackMessage:
          clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
    );
  }

  @override
  List<Object?> get props => [
        userName,
        userAddress,
        userRank,
        points,
        photoUrl,
        isVerified,
        isSaving,
        isUploadingPhoto,
        feedbackMessage,
      ];
}
