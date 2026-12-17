import 'package:consortium/features/shared/data/datasources/user_profile_data_source.dart';
import 'package:consortium/features/shared/domain/entities/user_profile.dart';
import 'package:consortium/features/shared/domain/repositories/user_profile_repository.dart';

class UserProfileRepositoryImpl implements UserProfileRepository {
  const UserProfileRepositoryImpl(this._dataSource);

  final UserProfileDataSource _dataSource;

  @override
  Future<UserProfile> getCurrentProfile() async {
    final data = await _dataSource.getCurrentProfile();
    return UserProfile.fromMap(data);
  }

  @override
  Future<void> updateCurrentProfile({String? department}) {
    return _dataSource.updateCurrentProfile(department: department);
  }
}
