import 'package:consortium/core/services/timetable_service.dart';

/// Firebase-backed timetable adapter retained behind the data boundary.
///
/// TimetableService owns the existing Firestore query and normalization rules;
/// this adapter keeps those implementation details out of domain and UI code.
class TimetableDataSource {
  const TimetableDataSource();

  Future<List<Map<String, dynamic>>> getCurrentUserEntries() {
    return TimetableService.forCurrentUser();
  }
}
