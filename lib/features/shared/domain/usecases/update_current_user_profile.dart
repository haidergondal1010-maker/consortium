import 'package:consortium/features/shared/domain/repositories/user_profile_repository.dart';

class UpdateCurrentUserProfile {
  const UpdateCurrentUserProfile(this._repository);

  final UserProfileRepository _repository;

  Future<void> call({String? department}) {
    return _repository.updateCurrentProfile(department: department);
  }
}
