import 'package:equatable/equatable.dart';

class ProfileState extends Equatable {
  final String userName;
  final String userAddress;
  final String userRank;
  final int points;
  final bool isSaving;
  final String? feedbackMessage;

  const ProfileState({
    this.userName = '',
    this.userAddress = '',
    this.userRank = '',
    this.points = 0,
    this.isSaving = false,
    this.feedbackMessage,
  });

  ProfileState copyWith({
    String? userName,
    String? userAddress,
    String? userRank,
    int? points,
    bool? isSaving,
    String? feedbackMessage,
    bool clearFeedback = false,
  }) {
    return ProfileState(
      userName: userName ?? this.userName,
      userAddress: userAddress ?? this.userAddress,
      userRank: userRank ?? this.userRank,
      points: points ?? this.points,
      isSaving: isSaving ?? this.isSaving,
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
        isSaving,
        feedbackMessage,
      ];
}
