import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TeacherAvailabilityService {
  static CollectionReference<Map<String, dynamic>> get _availability =>
      FirebaseFirestore.instance.collection('TeacherAvailability');

  static Future<Map<String, dynamic>?> getMyAvailability() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null)
    {
      throw StateError('You must be signed in.');
    }
    final snapshot = await _availability.doc(user.uid).get();
    return snapshot.data();
  }

  static Future<Map<String, dynamic>?> getAvailabilityForTeacher(
    String teacherId,
  ) async {
    final snapshot = await _availability.doc(teacherId).get();
    return snapshot.data();
  }

  static Future<void> saveAvailability({
    required List<String> days,
    required int startMinutes,
    required int endMinutes,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null)
    {
      throw StateError('You must be signed in.');
    }
    await _availability.doc(user.uid).set({
      'teacherId': user.uid,
      'days': days,
      'startMinutes': startMinutes,
      'endMinutes': endMinutes,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
