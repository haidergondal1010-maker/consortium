import 'package:consortium/features/shared/domain/entities/user_profile.dart';
import 'package:consortium/features/shared/domain/repositories/user_profile_repository.dart';

class GetCurrentUserProfile {
  const GetCurrentUserProfile(this._repository);

  final UserProfileRepository _repository;

  Future<UserProfile> call() {
    return _repository.getCurrentProfile();
  }
}
