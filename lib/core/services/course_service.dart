import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CourseService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> get _courses =>
      _db.collection('Courses');

  static Future<List<Map<String, dynamic>>> all() async {
    final snapshot = await _courses.orderBy('code').get();
    return snapshot.docs
        .map(
          (document) => <String, dynamic>{
            'id': document.id,
            ...document.data(),
          },
        )
        .toList();
  }

  static Future<List<Map<String, dynamic>>> forTeacher(String uid) async {
    final snapshot = await _courses
        .where('teacherIds', arrayContains: uid)
        .where('status', isEqualTo: 'active')
        .get();
    final courses = snapshot.docs
        .map(
          (document) => <String, dynamic>{
            'id': document.id,
            ...document.data(),
          },
        )
        .toList();
    courses.sort(
      (a, b) =>
          (a['code'] ?? '').toString().compareTo((b['code'] ?? '').toString()),
    );
    return courses;
  }

  static Future<void> save({
    String? id,
    required String code,
    required String title,
    required List<String> teacherIds,
    required List<String> teacherNames,
    required int creditHours,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null)
    {
      throw StateError('Sign in as HOD first.');
    }

    final normalizedCode = code.trim().toUpperCase();
    final duplicates = await _courses
        .where('code', isEqualTo: normalizedCode)
        .get();
    if (duplicates.docs.any((document) => document.id != id)) {
      throw StateError('A course with this code already exists.');
    }

    final data = <String, dynamic>{
      'code': normalizedCode,
      'title': title.trim(),
      'teacherIds': teacherIds,
      'teacherNames': teacherNames,
      'creditHours': creditHours,
      'status': 'active',
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': uid,
    };

    if (id == null) {
      data['createdAt'] = FieldValue.serverTimestamp();
      data['createdBy'] = uid;
      await _courses.add(data);
    } else {
      await _courses.doc(id).update(data);
    }
  }

  static Future<void> delete(String id) => _courses.doc(id).delete();
}
