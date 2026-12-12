import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'user_profile_service.dart';

class MeetingService {
  static CollectionReference<Map<String, dynamic>> get _meetings =>
      FirebaseFirestore.instance.collection('Meetings');

  static Future<List<Map<String, dynamic>>> getMeetings() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('You must be signed in.');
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
    if (user == null) throw StateError('You must be signed in.');
    if (await UserProfileService.getMyRole() != 'student') {
      throw StateError('Only students can request meetings.');
    }

    final teacherId = meeting['teacherId']?.toString() ?? '';
    if (teacherId.isEmpty) {
      throw ArgumentError('Please select a valid teacher account.');
    }
    final profile = await UserProfileService.getMyProfile();
    final date = meeting['date'];
    final time = meeting['time'];
    final timeValue = time is TimeOfDay
        ? '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'
        : time.toString();

    await _meetings.add({
      'studentId': user.uid,
      'student': (profile['name'] ?? meeting['student'] ?? 'Student')
          .toString(),
      'teacherId': teacherId,
      'teacher': (meeting['teacher'] ?? 'Teacher').toString(),
      'date': date is DateTime ? date.toIso8601String() : date.toString(),
      'time': timeValue,
      'purpose': (meeting['purpose'] ?? '').toString(),
      'status': 'Pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updateMeetingStatus(String id, String status) async {
    const allowed = ['Upcoming', 'Rejected', 'Completed'];
    if (!allowed.contains(status)) {
      throw ArgumentError('Invalid meeting status.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('You must be signed in.');
    if (await UserProfileService.getMyRole() != 'teacher') {
      throw StateError('Only the assigned teacher can update a meeting.');
    }
    await _meetings.doc(id).update({
      'status': status,
      'updatedBy': user.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
