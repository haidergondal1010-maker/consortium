import 'package:consortium/features/shared/data/datasources/timetable_data_source.dart';
import 'package:consortium/features/shared/data/datasources/user_profile_data_source.dart';
import 'package:consortium/features/shared/data/repositories/timetable_repository_impl.dart';
import 'package:consortium/features/shared/data/repositories/user_profile_repository_impl.dart';
import 'package:consortium/features/shared/domain/usecases/get_current_user_timetable.dart';
import 'package:consortium/features/shared/domain/usecases/get_current_user_profile.dart';
import 'package:consortium/features/shared/domain/usecases/update_current_user_profile.dart';

/// Small composition root for application dependencies.
///
/// Widgets depend on use cases, while this class wires those use cases to
/// Firebase-backed data implementations.
class AppDependencies {
  AppDependencies._();

  static final _timetableRepository = TimetableRepositoryImpl(
    const TimetableDataSource(),
  );

  static final getCurrentUserTimetable = GetCurrentUserTimetable(
    _timetableRepository,
  );

  static final _userProfileRepository = UserProfileRepositoryImpl(
    const UserProfileDataSource(),
  );

  static final getCurrentUserProfile = GetCurrentUserProfile(
    _userProfileRepository,
  );

  static final updateCurrentUserProfile = UpdateCurrentUserProfile(
    _userProfileRepository,
  );
}
