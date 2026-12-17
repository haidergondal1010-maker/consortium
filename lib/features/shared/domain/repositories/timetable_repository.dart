import 'package:consortium/features/shared/domain/entities/timetable_entry.dart';

/// Domain contract for timetable access.
abstract interface class TimetableRepository {
  Future<List<TimetableEntry>> getCurrentUserEntries();
}
