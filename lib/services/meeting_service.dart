import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MeetingService {
  static const String storageKey = 'consortium_meetings';

  // Get all saved meetings, optionally filtered by teacher.
  static Future<List<Map<String, dynamic>>> getMeetings({
    String? teacherName,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final savedData = preferences.getString(storageKey);

    if (savedData == null || savedData.isEmpty) {
      return [];
    }

    final List<dynamic> decodedData = jsonDecode(savedData);

    final meetings = decodedData
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    if (teacherName != null) {
      return meetings
          .where((meeting) => meeting['teacher'] == teacherName)
          .toList();
    }

    return meetings;
  }

  // Save a new student meeting request.
  static Future<void> addMeeting(Map<String, dynamic> meeting) async {
    final preferences = await SharedPreferences.getInstance();
    final meetings = await getMeetings();

    final date = meeting['date'];
    final time = meeting['time'];

    final newMeeting = {
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'teacher': meeting['teacher'] ?? 'Unknown Teacher',
      'student': meeting['student'] ?? 'Unknown Student',
      'date': date is DateTime ? date.toIso8601String() : date.toString(),
      'time': time is TimeOfDay
          ? '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'
          : time.toString(),
      'purpose': meeting['purpose'] ?? '',
      'status': 'Pending',
    };

    meetings.add(newMeeting);

    await preferences.setString(storageKey, jsonEncode(meetings));
  }

  // Update a meeting's status.
  // When teacherName is supplied, only that teacher can update it.
  static Future<void> updateMeetingStatus(
    String id,
    String status, {
    String? teacherName,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final meetings = await getMeetings();

    final index = meetings.indexWhere(
      (meeting) =>
          meeting['id'] == id &&
          (teacherName == null || meeting['teacher'] == teacherName),
    );

    if (index == -1) {
      throw Exception('Meeting not found or not assigned to this teacher.');
    }

    meetings[index]['status'] = status;

    await preferences.setString(storageKey, jsonEncode(meetings));
  }
}
