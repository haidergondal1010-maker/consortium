import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:consortium/core/services/semester_utils.dart';

class TimetablePreview {
  final List<Map<String, dynamic>> rows;
  final List<Map<String, dynamic>> newCourses;
  final List<String> errors;
  final List<Map<String, String>> combinations;

  const TimetablePreview({
    required this.rows,
    required this.newCourses,
    required this.errors,
    required this.combinations,
  });
}

class TimetableImportService {
  static List<List<String>> _parseCsv(String input) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var quoted = false;

    for (var i = 0; i < input.length; i++) {
      final character = input[i];
      if (quoted) {
        if (character == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            quoted = false;
          }
        } else {
          field.write(character);
        }
      } else if (character == '"' && field.isEmpty) {
        quoted = true;
      } else if (character == ',') {
        row.add(field.toString().trim());
        field.clear();
      } else if (character == '\n' || character == '\r') {
        if (character == '\r' && i + 1 < input.length && input[i + 1] == '\n') {
          i++;
        }
        row.add(field.toString().trim());
        field.clear();
        if (row.any((value) => value.isNotEmpty))
        {
          rows.add(row);
        }
        row = <String>[];
      } else {
        field.write(character);
      }
    }

    if (quoted) {
      throw const FormatException('CSV contains an unclosed quoted field.');
    }
    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString().trim());
      rows.add(row);
    }
    if (rows.isNotEmpty && rows.first.isNotEmpty) {
      rows.first[0] = rows.first[0].replaceFirst('\uFEFF', '');
    }
    return rows;
  }

  static String _norm(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static String? _canonicalDay(String value) {
    const aliases = <String, String>{
      'mon': 'Monday',
      'monday': 'Monday',
      'tue': 'Tuesday',
      'tues': 'Tuesday',
      'tuesday': 'Tuesday',
      'wed': 'Wednesday',
      'wednesday': 'Wednesday',
      'thu': 'Thursday',
      'thur': 'Thursday',
      'thurs': 'Thursday',
      'thursday': 'Thursday',
      'fri': 'Friday',
      'friday': 'Friday',
      'sat': 'Saturday',
      'saturday': 'Saturday',
      'sun': 'Sunday',
      'sunday': 'Sunday',
    };
    return aliases[_norm(value)];
  }

  static Future<TimetablePreview> preview(String csv) async {
    final parsed = _parseCsv(csv);
    if (parsed.length < 2) {
      throw const FormatException(
        'CSV must contain a header and at least one data row.',
      );
    }

    const required = [
      'Session',
      'Semester',
      'Day',
      'Course Code',
      'Course Title',
      'Credit Hours',
      'Students',
      'Teacher',
      'Start Time',
      'End Time',
      'Room',
    ];
    final header = parsed.first.map(_norm).toList();
    final indices = <String, int>{};
    for (final column in required) {
      final index = header.indexOf(_norm(column));
      if (index < 0) {
        throw FormatException('Missing required CSV column: $column');
      }
      indices[column] = index;
    }

    final db = FirebaseFirestore.instance;
    final teachersSnapshot = await db
        .collection('Users')
        .where('role', isEqualTo: 'teacher')
        .where('status', isEqualTo: 'active')
        .get();
    final coursesSnapshot = await db.collection('Courses').get();

    final teachersByName = <String, List<Map<String, dynamic>>>{};
    for (final document in teachersSnapshot.docs) {
      final data = document.data();
      final nameKey = _norm((data['name'] ?? '').toString());
      teachersByName.putIfAbsent(nameKey, () => []).add({
        'uid': document.id,
        ...data,
      });
    }

    final coursesByCode = <String, Map<String, dynamic>>{};
    final duplicateCourseCodes = <String>{};
    for (final document in coursesSnapshot.docs) {
      final data = document.data();
      final codeKey = _norm((data['code'] ?? '').toString());
      if (coursesByCode.containsKey(codeKey)) {
        duplicateCourseCodes.add(codeKey);
      } else {
        coursesByCode[codeKey] = {'id': document.id, ...data};
      }
    }

    final errors = <String>[];
    final rows = <Map<String, dynamic>>[];
    final newCoursesByCode = <String, Map<String, dynamic>>{};
    final seenSlots = <String>{};
    final combinationsByKey = <String, Map<String, String>>{};

    for (var rowIndex = 1; rowIndex < parsed.length; rowIndex++) {
      final cells = parsed[rowIndex];
      String value(String column) {
        final index = indices[column]!;
        return index < cells.length ? cells[index].trim() : '';
      }

      if (cells.length != parsed.first.length) {
        errors.add(
          'Row ${rowIndex + 1}: Expected ${parsed.first.length} columns but found ${cells.length}.',
        );
        continue;
      }

      final rowSession = value('Session');
      final rowSemester = value('Semester');
      final day = _canonicalDay(value('Day')) ?? value('Day');
      final code = value('Course Code').trim().toUpperCase();
      final courseTitle = value('Course Title');
      final teacherName = value('Teacher');
      final teacherMatches =
          teachersByName[_norm(teacherName)] ?? const <Map<String, dynamic>>[];
      final teacher = teacherMatches.length == 1 ? teacherMatches.single : null;
      final existingCourse = coursesByCode[_norm(code)];
      final rowErrors = <String>[];

      if (duplicateCourseCodes.contains(_norm(code))) {
        rowErrors.add(
          'More than one Firestore course has code $code. Resolve this duplicate first.',
        );
      }
      if (rowSession.isEmpty)
      {
        rowErrors.add('Session is missing');
      }
      if (rowSemester.isEmpty)
      {
        rowErrors.add('Semester is missing');
      }
      if (_canonicalDay(value('Day')) == null) {
        rowErrors.add('Day must be Monday through Sunday.');
      }
      if (code.isEmpty)
      {
        rowErrors.add('Course code is missing');
      }
      if (courseTitle.isEmpty)
      {
        rowErrors.add('Course title is missing');
      }
      if (teacherMatches.length > 1) {
        rowErrors.add(
          'Teacher name "$teacherName" matches more than one active teacher account.',
        );
      } else if (teacherMatches.isEmpty) {
        rowErrors.add('Unknown or inactive teacher "$teacherName"');
      }

      final creditHours = int.tryParse(value('Credit Hours'));
      final studentCount = int.tryParse(value('Students'));
      if (creditHours == null || creditHours < 1 || creditHours > 6) {
        rowErrors.add('Invalid credit hours');
      }
      if (studentCount == null || studentCount < 0) {
        rowErrors.add('Invalid student count');
      }

      if (existingCourse != null) {
        if (existingCourse['status'] != 'active') {
          rowErrors.add(
            'Course $code exists but is not active. Reactivate it before importing.',
          );
        }
        if (_norm((existingCourse['title'] ?? '').toString()) !=
            _norm(courseTitle)) {
          rowErrors.add('Course title does not match existing course $code');
        }
        if (creditHours != null &&
            existingCourse['creditHours'] is num &&
            (existingCourse['creditHours'] as num).toInt() != creditHours) {
          rowErrors.add('Credit hours do not match existing course $code');
        }
        if (teacher != null &&
            !(existingCourse['teacherIds'] as List? ?? const [])
                .map((item) => item.toString())
                .contains(teacher['uid'].toString())) {
          rowErrors.add(
            'Teacher is not assigned to existing course $code. Assign the teacher in Course Management first.',
          );
        }
      } else if (creditHours != null && teacher != null) {
        final previous = newCoursesByCode[_norm(code)];
        if (previous != null) {
          if (_norm(previous['title'].toString()) != _norm(courseTitle)) {
            rowErrors.add('Course $code has conflicting titles in the CSV.');
          }
          if (previous['creditHours'] != creditHours) {
            rowErrors.add(
              'Course $code has conflicting credit hours in the CSV.',
            );
          }
        }
      }

      final startTime = value('Start Time');
      final endTime = value('End Time');
      final timePattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
      if (!timePattern.hasMatch(startTime) ||
          !timePattern.hasMatch(endTime) ||
          startTime.compareTo(endTime) >= 0) {
        rowErrors.add('Invalid start/end time');
      }
      final room = value('Room');
      if (room.isEmpty)
      {
        rowErrors.add('Room is missing');
      }

      final slotKey =
          '${_norm(rowSession)}|${_norm(rowSemester)}|${_norm(day)}|${_norm(startTime)}|${_norm(room)}';
      if (!seenSlots.add(slotKey)) {
        rowErrors.add('Duplicate timetable slot in CSV');
      }

      if (rowErrors.isNotEmpty) {
        errors.add('Row ${rowIndex + 1}: ${rowErrors.join('; ')}');
        continue;
      }

      final combinationKey = '${_norm(rowSession)}|${_norm(rowSemester)}';
      combinationsByKey.putIfAbsent(
        combinationKey,
        () => {'session': rowSession, 'semester': rowSemester},
      );

      final teacherId = teacher!['uid'].toString();
      if (existingCourse == null) {
        final draft = newCoursesByCode.putIfAbsent(
          _norm(code),
          () => {
            'code': code,
            'title': courseTitle,
            'creditHours': creditHours,
            'teacherIds': <String>[],
            'teacherNames': <String>[],
          },
        );
        final teacherIds = draft['teacherIds'] as List<String>;
        final teacherNames = draft['teacherNames'] as List<String>;
        if (!teacherIds.contains(teacherId))
        {
          teacherIds.add(teacherId);
        }
        if (!teacherNames.contains(teacherName))
        {
          teacherNames.add(teacherName);
        }
      }

      rows.add({
        'session': rowSession,
        'sessionKey': SemesterUtils.sessionKey(rowSession),
        'semester': rowSemester,
        'semesterKey': SemesterUtils.key(rowSemester),
        'day': day,
        'courseId': existingCourse?['id'],
        'courseCode': code,
        'courseTitle': courseTitle,
        'creditHours': creditHours,
        'studentCount': studentCount,
        'teacherId': teacherId,
        'teacherName': teacherName,
        'startTime': startTime,
        'endTime': endTime,
        'room': room,
      });
    }

    if (parsed.length - 1 > 450) {
      errors.add('Import exceeds 450 rows. Split it into smaller imports.');
    }

    return TimetablePreview(
      rows: rows,
      newCourses: newCoursesByCode.values.toList(),
      errors: errors,
      combinations: combinationsByKey.values.toList()
        ..sort((a, b) {
          final sessionCompare = a['session']!.compareTo(b['session']!);
          return sessionCompare != 0
              ? sessionCompare
              : a['semester']!.compareTo(b['semester']!);
        }),
    );
  }

  static Future<void> commit(
    TimetablePreview preview, {
    required bool replaceExisting,
  }) async {
    if (preview.errors.isNotEmpty || preview.rows.isEmpty) {
      throw StateError('Resolve all validation errors before importing.');
    }

    final db = FirebaseFirestore.instance;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null)
    {
      throw StateError('Sign in as HOD first.');
    }

    String importIdFor(String session, String semester) =>
        '${session}_${semester}'.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

    final importsById = <String, DocumentSnapshot<Map<String, dynamic>>>{};
    for (final combination in preview.combinations) {
      final id = importIdFor(combination['session']!, combination['semester']!);
      final snapshot = await db.collection('TimetableImports').doc(id).get();
      importsById[id] = snapshot;
    }
    final existingIds = importsById.entries
        .where((entry) => entry.value.exists)
        .map((entry) => entry.key)
        .toList();
    if (existingIds.isNotEmpty && !replaceExisting) {
      throw StateError(
        'One or more session/semester combinations already have an import. Choose explicit replacement to replace only those combinations.',
      );
    }

    // Re-check course codes immediately before committing. The course documents,
    // timetable entries and import marker are written in one atomic batch.
    final allCourses = await db.collection('Courses').get();
    final currentCoursesByCode =
        <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
    final duplicateCodesAtCommit = <String>{};
    for (final document in allCourses.docs) {
      final code = _norm((document.data()['code'] ?? '').toString());
      if (currentCoursesByCode.containsKey(code)) {
        duplicateCodesAtCommit.add(code);
      } else {
        currentCoursesByCode[code] = document;
      }
    }

    final batch = db.batch();
    final courseIdsByCode = <String, String>{};
    final courseDraftsByCode = {
      for (final course in preview.newCourses)
        _norm(course['code'].toString()): course,
    };
    var createdCourseCount = 0;

    for (final entry in preview.rows) {
      final codeKey = _norm(entry['courseCode'].toString());
      if (duplicateCodesAtCommit.contains(codeKey)) {
        throw StateError(
          'More than one course with code ${entry['courseCode']} now exists. Resolve the duplicate and preview again.',
        );
      }
      final current = currentCoursesByCode[codeKey];
      if (current != null) {
        final currentData = current.data();
        if (currentData['status'] != 'active') {
          throw StateError(
            'Course ${entry['courseCode']} became inactive after preview. Validate the CSV again.',
          );
        }
        if (_norm((currentData['title'] ?? '').toString()) !=
                _norm(entry['courseTitle'].toString()) ||
            (currentData['creditHours'] as num?)?.toInt() !=
                entry['creditHours']) {
          throw StateError(
            'Course ${entry['courseCode']} changed after preview. Validate the CSV again.',
          );
        }
        final assigned = (currentData['teacherIds'] as List? ?? [])
            .map((value) => value.toString())
            .contains(entry['teacherId'].toString());
        if (!assigned) {
          throw StateError(
            'Teacher ${entry['teacherName']} is no longer assigned to ${entry['courseCode']}. Validate the CSV again.',
          );
        }
        courseIdsByCode[codeKey] = current.id;
      } else if (!courseIdsByCode.containsKey(codeKey)) {
        final draft = courseDraftsByCode[codeKey];
        if (draft == null) {
          throw StateError(
            'Course ${entry['courseCode']} is missing from the import preview.',
          );
        }
        if ((draft['teacherIds'] as List).isEmpty ||
            (draft['teacherIds'] as List).length > 30) {
          throw StateError(
            'Course ${entry['courseCode']} must have between 1 and 30 assigned teachers.',
          );
        }
        final courseRef = db.collection('Courses').doc();
        courseIdsByCode[codeKey] = courseRef.id;
        batch.set(courseRef, {
          'code': draft['code'],
          'title': draft['title'],
          'teacherIds': draft['teacherIds'],
          'teacherNames': draft['teacherNames'],
          'creditHours': draft['creditHours'],
          'status': 'active',
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': uid,
        });
        createdCourseCount++;
      }
    }

    final oldEntries = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (final importId in existingIds) {
      final snapshot = await db
          .collection('TimetableEntries')
          .where('importId', isEqualTo: importId)
          .get();
      oldEntries.addAll(snapshot.docs);
    }
    final assignmentKeys = <String>{};
    for (final row in preview.rows) {
      final cId = courseIdsByCode[_norm(row['courseCode'].toString())]!;
      assignmentKeys.add(
        '${row['semesterKey']}__${cId}__${row['teacherId']}__${SemesterUtils.sessionKey(row['session'])}',
      );
    }
    final operationCount =
        oldEntries.length +
        preview.rows.length +
        createdCourseCount +
        preview.combinations.length +
        assignmentKeys.length;
    if (operationCount > 490) {
      throw StateError(
        'Import or replacement exceeds the safe Firestore batch limit. Split the CSV into smaller files.',
      );
    }

    for (final document in oldEntries) {
      batch.delete(document.reference);
    }
    final rowCountsByImport = <String, int>{};
    for (final row in preview.rows) {
      final importId = importIdFor(
        row['session'].toString(),
        row['semester'].toString(),
      );
      rowCountsByImport.update(
        importId,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
      final reference = db.collection('TimetableEntries').doc();
      final courseId = courseIdsByCode[_norm(row['courseCode'].toString())]!;
      batch.set(reference, {
        ...row,
        'courseId': courseId,
        'importId': importId,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': uid,
      });
    }
    final assignmentsById = <String, Map<String, dynamic>>{};
    for (final row in preview.rows) {
      final courseId = courseIdsByCode[_norm(row['courseCode'].toString())]!;
      final sessionKey = SemesterUtils.sessionKey(row['session']);
      final assignmentId =
          '${row['semesterKey']}__${courseId}__${row['teacherId']}__${sessionKey}';
      assignmentsById[assignmentId] = {
        'semester': row['semester'],
        'semesterKey': row['semesterKey'],
        'courseId': courseId,
        'courseCode': row['courseCode'],
        'teacherId': row['teacherId'],
        'teacherName': row['teacherName'],
        'session': row['session'],
        'sessionKey': sessionKey,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      };
    }
    for (final item in assignmentsById.entries) {
      batch.set(
        db.collection('SemesterCourseAssignments').doc(item.key),
        item.value,
        SetOptions(merge: true),
      );
    }
    for (final combination in preview.combinations) {
      final importId = importIdFor(
        combination['session']!,
        combination['semester']!,
      );
      batch.set(db.collection('TimetableImports').doc(importId), {
        'session': combination['session'],
        'semester': combination['semester'],
        'rowCount': rowCountsByImport[importId] ?? 0,
        'createdCourseCount': createdCourseCount,
        'importedAt': FieldValue.serverTimestamp(),
        'importedBy': uid,
        'replaced': existingIds.contains(importId),
      });
    }

    await batch.commit();
  }
}
