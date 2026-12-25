import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/features/profile/domain/entity/profile_data.dart';

abstract class ProfileRepository {
  Future<ApiResult<ProfileData>> loadProfile();

  Future<ApiResult<ProfileData>> updateProfile({
    required String name,
    required String address,
  });

  Future<ApiResult<String>> uploadProfilePhoto(String imagePath);

  Future<ApiResult<void>> removeProfilePhoto();

  Future<ApiResult<void>> markVerified();
}
