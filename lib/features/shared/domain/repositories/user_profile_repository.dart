import 'package:consortium/features/shared/domain/entities/user_profile.dart';

/// Domain contract for the signed-in user's profile.
abstract interface class UserProfileRepository {
  Future<UserProfile> getCurrentProfile();

  Future<void> updateCurrentProfile({String? department});
}
