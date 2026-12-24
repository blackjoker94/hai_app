import 'package:equatable/equatable.dart';

class ProfileData extends Equatable {
  final String userName;
  final String userAddress;
  final String userRank;
  final int points;
  final String? photoUrl;

  const ProfileData({
    required this.userName,
    required this.userAddress,
    required this.userRank,
    required this.points,
    this.photoUrl,
  });

  @override
  List<Object?> get props => [
        userName,
        userAddress,
        userRank,
        points,
        photoUrl,
      ];
}
