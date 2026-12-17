import 'package:consortium/features/shared/data/datasources/timetable_data_source.dart';
import 'package:consortium/features/shared/domain/entities/timetable_entry.dart';
import 'package:consortium/features/shared/domain/repositories/timetable_repository.dart';

/// Concrete implementation of the timetable domain contract.
class TimetableRepositoryImpl implements TimetableRepository {
  const TimetableRepositoryImpl(this._dataSource);

  final TimetableDataSource _dataSource;

  @override
  Future<List<TimetableEntry>> getCurrentUserEntries() async {
    final rows = await _dataSource.getCurrentUserEntries();
    return rows.map(TimetableEntry.fromMap).toList(growable: false);
  }
}
