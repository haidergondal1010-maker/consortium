import 'package:consortium/features/shared/domain/entities/timetable_entry.dart';
import 'package:consortium/features/shared/domain/repositories/timetable_repository.dart';

class GetCurrentUserTimetable {
  const GetCurrentUserTimetable(this._repository);

  final TimetableRepository _repository;

  Future<List<TimetableEntry>> call() {
    return _repository.getCurrentUserEntries();
  }
}
