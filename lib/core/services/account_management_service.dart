import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class AccountManagementService {
  /// Creates a teacher's Firebase Authentication account on a secondary
  /// FirebaseApp so the currently signed-in HOD remains signed in on the
  /// primary app. The password is sent only to Firebase Authentication; it is
  /// never written to Firestore or local storage.
  static Future<String> createTeacher({
    required String name,
    required String email,
    required String department,
    required String password,
  }) async {
    final primaryUser = FirebaseAuth.instance.currentUser;
    if (primaryUser == null)
    {
      throw StateError('Sign in as HOD first.');
    }

    final profile = await FirebaseFirestore.instance
        .collection('Users')
        .doc(primaryUser.uid)
        .get();
    if (!profile.exists ||
        profile.data()?['role'] != 'hod' ||
        profile.data()?['status'] != 'active') {
      throw StateError('Only an active HOD can create teacher accounts.');
    }

    final appName = 'teacher-creation-${DateTime.now().microsecondsSinceEpoch}';
    FirebaseApp? secondaryApp;
    User? createdUser;
    try {
      secondaryApp = await Firebase.initializeApp(
        name: appName,
        options: Firebase.app().options,
      );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      createdUser = credential.user;
      if (createdUser == null) {
        throw StateError('Firebase did not return the new teacher account.');
      }

      await FirebaseFirestore.instance
          .collection('Users')
          .doc(createdUser.uid)
          .set({
            'uid': createdUser.uid,
            'name': name.trim(),
            'email': email.trim(),
            'department': department.trim(),
            'role': 'teacher',
            'status': 'active',
            'createdAt': FieldValue.serverTimestamp(),
            'createdBy': primaryUser.uid,
          });

      return createdUser.uid;
    } catch (error) {
      // If profile creation fails after Auth succeeds, remove the orphaned
      // Auth account while it is still signed in on the secondary instance.
      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (_) {
          // Preserve the original error; the account can be removed manually
          // from Firebase Console if cleanup is blocked.
        }
      }
      rethrow;
    } finally {
      if (secondaryApp != null) {
        try {
          await secondaryApp.delete();
        } catch (_) {
          // The primary Firebase app and HOD session remain untouched.
        }
      }
    }
  }

  static Future<void> setTeacherDisabled({
    required String uid,
    required bool disabled,
  }) async {
    final hodUid = FirebaseAuth.instance.currentUser?.uid;
    if (hodUid == null)
    {
      throw StateError('Sign in as HOD first.');
    }
    await FirebaseFirestore.instance.collection('Users').doc(uid).update({
      'status': disabled ? 'disabled' : 'active',
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': hodUid,
    });
  }
}
