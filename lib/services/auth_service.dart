import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  /// Public self-registration always creates a Student. The role is not
  /// accepted from the form, preventing a user from registering as HOD/Teacher.
  static Future<void> registerStudent({
    required String name,
    required String email,
    required String password,
    required String department,
    String? rollNumber,
  }) async {
    final auth = FirebaseAuth.instance;
    UserCredential? credential;

    try {
      credential = await auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user;
      if (user == null) throw StateError('Firebase did not return a user.');

      await user.updateDisplayName(name.trim());
      await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
        'uid': user.uid,
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'department': department.trim(),
        if (rollNumber != null && rollNumber.trim().isNotEmpty)
          'rollNumber': rollNumber.trim(),
        'role': 'student',
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Verification is sent as an additional account check. The app does not
      // assign privileged roles based on email or user-entered form values.
      try {
        await user.sendEmailVerification();
      } catch (_) {
        // The account and profile are already safely created. The user can
        // request another verification email from the sign-in flow later.
      }

      await auth.signOut();
    } catch (error) {
      // Avoid leaving an Auth account behind if profile creation failed.
      final user = credential?.user;
      if (user != null) {
        try {
          await user.delete();
        } catch (_) {
          // Keep the original error; an administrator can clean up if needed.
        }
      }
      rethrow;
    }
  }
}
