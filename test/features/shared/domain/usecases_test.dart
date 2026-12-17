import 'package:flutter_test/flutter_test.dart';
import 'package:consortium/features/shared/domain/entities/timetable_entry.dart';
import 'package:consortium/features/shared/domain/entities/user_profile.dart';
import 'package:consortium/features/shared/domain/repositories/timetable_repository.dart';
import 'package:consortium/features/shared/domain/repositories/user_profile_repository.dart';
import 'package:consortium/features/shared/domain/usecases/get_current_user_profile.dart';
import 'package:consortium/features/shared/domain/usecases/get_current_user_timetable.dart';
import 'package:consortium/features/shared/domain/usecases/update_current_user_profile.dart';

class _FakeTimetableRepository implements TimetableRepository {
  @override
  Future<List<TimetableEntry>> getCurrentUserEntries() async {
    return [
      const TimetableEntry(
        id: 'entry-1',
        courseCode: 'CS101',
        courseTitle: 'Programming',
        teacherId: 'teacher-1',
        teacherName: 'Teacher',
        day: 'Monday',
        startTime: '09:00',
        endTime: '10:00',
      ),
    ];
  }
}

class _FakeUserProfileRepository implements UserProfileRepository {
  UserProfile profile = const UserProfile(
    uid: 'student-1',
    role: 'student',
    name: 'Student',
    semester: '5',
  );
  String? updatedDepartment;

  @override
  Future<UserProfile> getCurrentProfile() async => profile;

  @override
  Future<void> updateCurrentProfile({String? department}) async {
    updatedDepartment = department;
  }
}

void main() {
  group('Timetable use cases', () {
    final repository = _FakeTimetableRepository();

    test('loads the current user\'s timetable', () async {
      final useCase = GetCurrentUserTimetable(repository);
      final result = await useCase();

      expect(result.single.courseCode, 'CS101');
    });
  });

  group('User profile use cases', () {
    final repository = _FakeUserProfileRepository();

    test('loads the current profile', () async {
      final useCase = GetCurrentUserProfile(repository);
      final result = await useCase();

      expect(result.name, 'Student');
    });

    test('updates the current profile department', () async {
      final useCase = UpdateCurrentUserProfile(repository);
      await useCase(department: 'Computer Science');

      expect(repository.updatedDepartment, 'Computer Science');
    });
  });
}
