import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/services/user_profile_service.dart';

class MeetingService {
  static CollectionReference<Map<String, dynamic>> get _meetings =>
      FirebaseFirestore.instance.collection('Meetings');

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static String _timeKey(dynamic value) {
    final minutes = _minutesFromTime(value);
    return '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
  }

  static String slotBlockId(String teacherId, DateTime date, dynamic time) =>
      '${teacherId}_${_dateKey(date)}_${_timeKey(time).replaceAll(':', '')}';

  static Future<Set<String>> getTeacherBusyTimes(
    String teacherId,
    DateTime date,
  ) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('TeacherMeetingBlocks')
        .where('teacherId', isEqualTo: teacherId)
        .where('date', isEqualTo: _dateKey(date))
        .where('status', isEqualTo: 'busy')
        .get();
    return snapshot.docs
        .map((d) => (d.data()['time'] ?? '').toString())
        .toSet();
  }

  static Future<List<Map<String, dynamic>>> getMeetings() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null)
    {
      throw StateError('You must be signed in.');
    }
    final role = await UserProfileService.getMyRole();
    Query<Map<String, dynamic>> query = _meetings;
    if (role == 'student') {
      query = query.where('studentId', isEqualTo: user.uid);
    } else if (role == 'teacher') {
      query = query.where('teacherId', isEqualTo: user.uid);
    } else if (role != 'hod') {
      throw StateError('Your account cannot view meetings.');
    }
    final snapshot = await query.get();
    final meetings = snapshot.docs.map((doc) {
      final data = doc.data();
      final createdAt = data['createdAt'];
      return <String, dynamic>{
        'id': doc.id,
        ...data,
        if (createdAt is Timestamp)
          'createdAt': createdAt.toDate().toIso8601String(),
      };
    }).toList();
    meetings.sort(
      (a, b) => (b['createdAt'] ?? '').toString().compareTo(
        (a['createdAt'] ?? '').toString(),
      ),
    );
    return meetings;
  }

  static Future<void> addMeeting(Map<String, dynamic> meeting) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null)
    {
      throw StateError('You must be signed in.');
    }
    if (await UserProfileService.getMyRole() != 'student') {
      throw StateError('Only students can request meetings.');
    }
    final teacherId = meeting['teacherId']?.toString() ?? '';
    if (teacherId.isEmpty) {
      throw ArgumentError('Please select a valid teacher account.');
    }
    final purpose = (meeting['purpose'] ?? '').toString().trim();
    if (purpose.isEmpty)
    {
      throw ArgumentError('A meeting reason is required.');
    }
    if (purpose.length > 500) {
      throw ArgumentError('The meeting reason is too long.');
    }

    final rawDate = meeting['date'];
    final date = rawDate is DateTime
        ? DateUtils.dateOnly(rawDate)
        : DateTime.tryParse(rawDate.toString());
    if (date == null)
    {
      throw ArgumentError('Choose a valid meeting date.');
    }
    final today = DateUtils.dateOnly(DateTime.now());
    if (date.isBefore(today) ||
        date.isAfter(today.add(const Duration(days: 90)))) {
      throw ArgumentError('Choose a meeting date within the next 90 days.');
    }
    final timeValue = _timeKey(meeting['time']);
    final startMinutes = _minutesFromTime(timeValue);
    final blockId = slotBlockId(teacherId, date, timeValue);

    // Validate teacher-declared availability and published timetable on the
    // service path as well as in the selector UI.
    final db = FirebaseFirestore.instance;
    final availabilitySnapshot = await db
        .collection('TeacherAvailability')
        .doc(teacherId)
        .get();
    if (!availabilitySnapshot.exists) {
      throw StateError('This teacher has not configured meeting availability.');
    }
    final availability = availabilitySnapshot.data()!;
    final availableDays = (availability['days'] as List? ?? [])
        .map((v) => v.toString())
        .toList();
    final requestedDay = _weekdayName(date.weekday);
    final windowStart = (availability['startMinutes'] as num?)?.toInt() ?? -1;
    final windowEnd = (availability['endMinutes'] as num?)?.toInt() ?? -1;
    final dayEnabled = availableDays.any(
      (day) => _normalizeDay(day) == requestedDay,
    );
    if (!dayEnabled ||
        startMinutes < windowStart ||
        startMinutes + 60 > windowEnd) {
      throw StateError(
        'The selected time is outside this teacher\'s meeting availability.',
      );
    }

    final classSnapshot = await db
        .collection('TimetableEntries')
        .where('teacherId', isEqualTo: teacherId)
        .get();
    final hasClass = classSnapshot.docs.any((doc) {
      final row = doc.data();
      if (_normalizeDay((row['day'] ?? '').toString()) != requestedDay) {
        return false;
      }
      final classStart = _minutesFromTime(row['startTime']);
      final classEnd = _minutesFromTime(row['endTime']);
      return classStart < startMinutes + 60 && classEnd > startMinutes;
    });
    if (hasClass) {
      throw StateError(
      'The teacher has a scheduled class during that time. Choose another slot.',
      );
    }

    final profile = await UserProfileService.getMyProfile();
    final meetingRef = _meetings.doc();
    final blockRef = db.collection('TeacherMeetingBlocks').doc(blockId);
    await db.runTransaction((transaction) async {
      final existing = await transaction.get(blockRef);
      if (existing.exists && existing.data()?['status'] == 'busy') {
        throw StateError(
          'That meeting time has just been booked. Please choose another slot.',
        );
      }
      transaction.set(meetingRef, {
        'studentId': user.uid,
        'student': (profile['name'] ?? 'Student').toString(),
        'teacherId': teacherId,
        'teacher': (meeting['teacher'] ?? 'Teacher').toString(),
        'date': _dateKey(date),
        'time': timeValue,
        'purpose': purpose,
        'status': 'Pending',
        'slotBlockId': blockId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(blockRef, {
        'teacherId': teacherId,
        'date': _dateKey(date),
        'time': timeValue,
        'studentId': user.uid,
        'meetingId': meetingRef.id,
        'status': 'busy',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static String _normalizeDay(String value) {
    final day = value.trim().toLowerCase();
    const names = {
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
    return names[day] ?? day;
  }

  static int _minutesFromTime(dynamic value) {
    final raw = (value ?? '').toString().trim();
    final twelveHour = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(raw);
    if (twelveHour != null) {
      var hour = int.parse(twelveHour.group(1)!);
      final minute = int.parse(twelveHour.group(2)!);
      if (hour < 1 || hour > 12 || minute > 59) {
        throw ArgumentError('A timetable time is invalid.');
      }
      if (twelveHour.group(3)!.toUpperCase() == 'PM' && hour != 12)
      {
        hour += 12;
      }
      if (twelveHour.group(3)!.toUpperCase() == 'AM' && hour == 12)
      {
        hour = 0;
      }
      return hour * 60 + minute;
    }
    final parts = raw.split(':');
    if (parts.length != 2)
    {
      throw ArgumentError('A timetable time is invalid.');
    }
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      throw ArgumentError('A timetable time is invalid.');
    }
    return hour * 60 + minute;
  }

  static String _weekdayName(int weekday) => const [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ][weekday - 1];

  static Future<void> updateMeetingStatus(String id, String status) async {
    const allowed = ['Upcoming', 'Rejected', 'Completed'];
    if (!allowed.contains(status)) {
      throw ArgumentError('Invalid meeting status.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null)
    {
      throw StateError('You must be signed in.');
    }
    final role = await UserProfileService.getMyRole();
    if (role != 'teacher' && role != 'hod') {
      throw StateError(
        'Only the assigned teacher or HOD can update a meeting.',
      );
    }
    final reference = _meetings.doc(id);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists)
      {
        throw StateError('This meeting no longer exists.');
      }
      final data = snapshot.data()!;
      if (role == 'teacher' && data['teacherId'] != user.uid) {
        throw StateError('This meeting belongs to another teacher.');
      }
      transaction.update(reference, {
        'status': status,
        'updatedBy': user.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (status == 'Rejected' && data['slotBlockId'] is String) {
        final block = FirebaseFirestore.instance
            .collection('TeacherMeetingBlocks')
            .doc(data['slotBlockId'] as String);
        transaction.update(block, {
          'status': 'released',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }
}
