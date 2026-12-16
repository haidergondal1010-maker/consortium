import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  static Future<void> registerStudent({
    required String name,
    required String email,
    required String password,
    required String semester,
    required String rollNumber,
  }) async {
    final auth = FirebaseAuth.instance;
    UserCredential? credential;

    try {
      credential = await auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw StateError('Firebase did not return a user.');
      }

      await user.updateDisplayName(name.trim());
      await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
        'uid': user.uid,
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'semester': semester,
        'rollNumber': rollNumber.trim().toUpperCase(),
        'role': 'student',
        'status': 'unverified',
        'emailVerified': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await user.sendEmailVerification();
      await auth.signOut();
    } catch (error) {
      final user = credential?.user;
      if (user != null) {
        try {
          await FirebaseFirestore.instance
              .collection('Users')
              .doc(user.uid)
              .delete();
        } catch (_) {
          // Preserve the original registration error.
        }
        try {
          await user.delete();
        } catch (_) {
          // Preserve the original registration error.
        }
      }
      rethrow;
    }
  }

  static Future<void> submitVerifiedApplication() async {
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser;
    if (user == null) throw StateError('Sign in first.');

    await user.reload();
    final refreshedUser = auth.currentUser;
    if (refreshedUser == null || !refreshedUser.emailVerified) {
      throw StateError('Verify your email before submitting your application.');
    }
    await refreshedUser.getIdToken(true);

    final db = FirebaseFirestore.instance;
    final profileRef = db.collection('Users').doc(refreshedUser.uid);
    final profile = await profileRef.get();
    if (!profile.exists || profile.data()?['role'] != 'student') {
      throw StateError('Student registration profile was not found.');
    }
    final data = profile.data()!;
    final rollNumber = (data['rollNumber'] as String).trim().toUpperCase();
    if (rollNumber.isEmpty) throw StateError('Roll number is missing.');
    final claimRef = db.collection('StudentRollNumbers').doc(rollNumber);

    await db.runTransaction((transaction) async {
      final freshProfile = await transaction.get(profileRef);
      final existingClaim = await transaction.get(claimRef);
      if (!freshProfile.exists) throw StateError('Registration profile was not found.');
      final status = freshProfile.data()?['status'];
      if (status == 'pending' || status == 'active') return;
      if (status == 'rejected') throw StateError('This application was rejected.');
      if (status != 'unverified') throw StateError('This application cannot be submitted.');
      if (existingClaim.exists && existingClaim.data()?['uid'] != refreshedUser.uid) {
        throw StateError('This roll number is already registered.');
      }
      transaction.set(claimRef, {
        'uid': refreshedUser.uid,
        'rollNumber': rollNumber,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.update(profileRef, {
        'status': 'pending',
        'emailVerified': true,
        'rollNumber': rollNumber,
        'applicationSubmittedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
