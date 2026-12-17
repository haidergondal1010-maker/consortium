import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:consortium/core/services/semester_utils.dart';

class AuthService {
  static Future<void> registerStudent({
    required String name,
    required String email,
    required String password,
    required String semester,
    required String rollNumber,
    String session = '',
  }) async {
    final auth = FirebaseAuth.instance;
    UserCredential? credential;
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedRoll = rollNumber.trim().toUpperCase();

    try {
      credential = await auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      final user = credential.user;
      if (user == null)
      {
        throw StateError('Firebase did not return a user.');
      }
      await user.updateDisplayName(name.trim());

      final db = FirebaseFirestore.instance;
      final profileRef = db.collection('Users').doc(user.uid);
      final rollRef = db.collection('StudentRollNumbers').doc(normalizedRoll);
      // A blind atomic batch avoids exposing existing roll-number claim
      // documents to students. Security Rules allow only creation, so a
      // duplicate claim cannot be overwritten by another registration.
      final batch = db.batch();
      batch.set(profileRef, {
        'uid': user.uid,
        'name': name.trim(),
        'email': normalizedEmail,
        'semester': semester,
        'semesterKey': SemesterUtils.key(semester),
        'sessionKey': SemesterUtils.sessionKey(session),
        if (session.trim().isNotEmpty) 'session': session.trim(),
        'rollNumber': normalizedRoll,
        'role': 'student',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(rollRef, {
        'uid': user.uid,
        'rollNumber': normalizedRoll,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      await auth.signOut();
    } catch (error) {
      final user = credential?.user;
      if (user != null) {
        try {
          await FirebaseFirestore.instance
              .collection('Users')
              .doc(user.uid)
              .delete();
          await FirebaseFirestore.instance
              .collection('StudentRollNumbers')
              .doc(normalizedRoll)
              .delete();
        } catch (_) {
          // Keep the original registration error.
        }
        try {
          await user.delete();
        } catch (_) {
          // An administrator can remove an orphaned Auth user if cleanup is denied.
        }
      }
      rethrow;
    }
  }
}
