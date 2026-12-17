import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:consortium/core/services/semester_utils.dart';
import 'package:consortium/core/services/user_profile_service.dart';

class FeedbackService {
  static CollectionReference<Map<String, dynamic>> get _feedback =>
      FirebaseFirestore.instance.collection('Feedback');

  static Future<List<Map<String, dynamic>>> getFeedback() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null)
    {
      throw StateError('You must be signed in.');
    }
    final role = await UserProfileService.getMyRole();
    Query<Map<String, dynamic>> query = _feedback;
    if (role == 'teacher') {
      query = query.where('teacherId', isEqualTo: user.uid);
    } else if (role == 'student') {
      query = query.where('studentId', isEqualTo: user.uid);
    } else if (role != 'hod') {
      throw StateError('Your account cannot view feedback.');
    }
    final snapshot = await query.get();
    final feedback = snapshot.docs.map((doc) {
      final data = doc.data();
      final createdAt = data['createdAt'];
      return <String, dynamic>{
        'id': doc.id,
        ...data,
        if (createdAt is Timestamp)
          'createdAt': createdAt.toDate().toIso8601String(),
      };
    }).toList();
    feedback.sort(
      (a, b) => (b['createdAt'] ?? '').toString().compareTo(
        (a['createdAt'] ?? '').toString(),
      ),
    );
    return feedback;
  }

  static Future<void> addFeedback(Map<String, dynamic> item) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null)
    {
      throw StateError('You must be signed in.');
    }
    if (await UserProfileService.getMyRole() != 'student') {
      throw StateError('Only students can submit course feedback.');
    }
    final profile = await UserProfileService.getMyProfile();
    final teacherId = item['teacherId']?.toString() ?? '';
    final courseId = item['courseId']?.toString() ?? '';
    if (teacherId.isEmpty || courseId.isEmpty) {
      throw ArgumentError('Select a teacher and a course.');
    }
    final semesterKey = SemesterUtils.key(
      profile['semesterKey'] ?? profile['semester'],
    );
    if (!['1', '2', '3', '4', '5', '6', '7', '8'].contains(semesterKey)) {
      throw StateError(
        'Your semester is missing from your profile. Contact the HOD.',
      );
    }
    // Firestore rules independently verify that this teacher/course is assigned to this semester.
    await _feedback.add({
      'studentId': user.uid,
      'student': item['anonymous'] == true
          ? 'Anonymous'
          : (profile['name'] ?? 'Student').toString(),
      'anonymous': item['anonymous'] == true,
      'teacherId': teacherId,
      'teacher': (item['teacher'] ?? '').toString(),
      'courseId': courseId,
      'semesterKey': semesterKey,
      'sessionKey': SemesterUtils.sessionKey(profile['session']),
      'course': (item['course'] ?? '').toString(),
      'rating': item['rating'],
      'comments': (item['comments'] ?? '').toString(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
