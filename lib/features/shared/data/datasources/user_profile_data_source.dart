import 'package:consortium/core/services/user_profile_service.dart';

/// Adapter around the existing Firebase profile persistence operations.
class UserProfileDataSource {
  const UserProfileDataSource();

  Future<Map<String, dynamic>> getCurrentProfile() {
    return UserProfileService.getMyProfile();
  }

  Future<void> updateCurrentProfile({String? department}) {
    return UserProfileService.updateMyProfile(department: department);
  }
}
