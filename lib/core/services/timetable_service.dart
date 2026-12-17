import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:consortium/core/services/semester_utils.dart';

class TimetableService {
  static const days = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static String get today => days[DateTime.now().weekday - 1];

  static Future<Map<String, dynamic>> currentProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null)
    {
      throw StateError('Sign in to view the timetable.');
    }
    final profileSnapshot = await FirebaseFirestore.instance
        .collection('Users')
        .doc(user.uid)
        .get();
    if (!profileSnapshot.exists) {
      throw StateError('Your user profile was not found.');
    }
    return {'uid': user.uid, ...profileSnapshot.data()!};
  }

  static Future<List<Map<String, dynamic>>> forCurrentUser() async {
    final profile = await currentProfile();
    final uid = profile['uid'].toString();
    final role = (profile['role'] ?? '').toString().trim().toLowerCase();
    final collection = FirebaseFirestore.instance.collection(
      'TimetableEntries',
    );
    Query<Map<String, dynamic>> query;
    switch (role) {
      case 'hod':
        query = collection;
        break;
      case 'teacher':
        query = collection.where('teacherId', isEqualTo: uid);
        break;
      case 'student':
        final semester =
            (profile['semesterKey'] ?? SemesterUtils.key(profile['semester']))
                .toString();
        if (semester.isEmpty) {
          throw StateError(
            'Your student profile does not have a semester assigned. Contact the HOD.',
          );
        }
        // Fetch the timetable and normalize values locally so legacy imports
        // such as "5th", "5th Semester" and "Semester 5" are treated equally.
        query = collection;
        break;
      default:
        throw StateError('Your account role cannot view the timetable.');
    }
    final snapshot = await query.get();
    var entries = snapshot.docs
        .map(
          (document) => <String, dynamic>{
            'id': document.id,
            ...document.data(),
          },
        )
        .toList();
    if (role == 'student') {
      final studentSemester = SemesterUtils.key(
        profile['semesterKey'] ?? profile['semester'],
      );
      final semesterEntries = entries
          .where(
            (entry) =>
                SemesterUtils.key(entry['semesterKey'] ?? entry['semester']) ==
                studentSemester,
          )
          .toList();
      String normalizeSession(dynamic value) => (value ?? '')
          .toString()
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'\s+'), ' ');
      var studentSession = normalizeSession(profile['session']);
      final availableSessions = semesterEntries
          .map((entry) => normalizeSession(entry['session']))
          .where((session) => session.isNotEmpty)
          .toSet();
      if (studentSession.isEmpty && availableSessions.length == 1) {
        studentSession = availableSessions.single;
      } else if (studentSession.isEmpty && availableSessions.length > 1) {
        throw StateError(
          'Your semester has more than one academic session. Ask the HOD to set your academic session in your student application before viewing the timetable.',
        );
      }
      entries = semesterEntries
          .where(
            (entry) => normalizeSession(entry['session']) == studentSession,
          )
          .toList();
    }
    entries.sort((a, b) {
      final dayCompare = _dayIndex(a['day']).compareTo(_dayIndex(b['day']));
      if (dayCompare != 0)
      {
        return dayCompare;
      }
      return _minutes(a['startTime']).compareTo(_minutes(b['startTime']));
    });
    return entries;
  }

  static int _minutes(dynamic value) {
    final parts = (value ?? '').toString().split(':');
    if (parts.length != 2)
    {
      return 0;
    }
    return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
  }

  static String normalizeDay(dynamic value) {
    final normalized = (value ?? '').toString().trim().toLowerCase();
    const aliases = <String, String>{
      'mon': 'monday',
      'monday': 'monday',
      'tue': 'tuesday',
      'tues': 'tuesday',
      'tuesday': 'tuesday',
      'wed': 'wednesday',
      'wednesday': 'wednesday',
      'thu': 'thursday',
      'thur': 'thursday',
      'thurs': 'thursday',
      'thursday': 'thursday',
      'fri': 'friday',
      'friday': 'friday',
      'sat': 'saturday',
      'saturday': 'saturday',
      'sun': 'sunday',
      'sunday': 'sunday',
    };
    return aliases[normalized] ?? normalized;
  }

  static int _dayIndex(dynamic value) {
    final index = days.indexWhere(
      (day) => day.toLowerCase() == normalizeDay(value),
    );
    return index < 0 ? 7 : index;
  }
}
