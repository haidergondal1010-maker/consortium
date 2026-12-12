import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Reads and updates the authenticated user's profile in the `Users` collection.
/// The capital U is intentional: it matches the collection already used by the
/// existing Consortium Firebase project.
class UserProfileService {
  static const String collectionName = 'Users';

  static String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('You must be signed in.');
    return user.uid;
  }

  static CollectionReference<Map<String, dynamic>> get _users =>
      FirebaseFirestore.instance.collection(collectionName);

  static Future<Map<String, dynamic>> getMyProfile() async {
    final snapshot = await _users.doc(_uid).get();
    if (!snapshot.exists) {
      throw StateError('Your user profile was not found. Contact the HOD.');
    }
    return <String, dynamic>{'uid': snapshot.id, ...?snapshot.data()};
  }

  static Future<String> getMyRole() async {
    final profile = await getMyProfile();
    final role = profile['role'];
    if (role is! String || role.trim().isEmpty) {
      throw StateError('Your account role is not configured.');
    }
    return role.trim().toLowerCase();
  }

  /// Only non-privileged profile fields are accepted by the matching rules.
  static Future<void> updateMyProfile({
    String? name,
    String? department,
    String? rollNumber,
    String? phone,
  }) async {
    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (name != null) updates['name'] = name.trim();
    if (department != null) updates['department'] = department.trim();
    if (rollNumber != null) updates['rollNumber'] = rollNumber.trim();
    if (phone != null) updates['phone'] = phone.trim();

    await _users.doc(_uid).update(updates);
  }

  /// Teachers are visible to authenticated users so students can request
  /// meetings and submit feedback to a real teacher account.
  static Future<List<Map<String, dynamic>>> getTeachers({
    bool includeDisabled = false,
  }) async {
    final role = await getMyRole();
    if (includeDisabled && role != 'hod') {
      throw StateError('Only the HOD can view disabled teacher accounts.');
    }

    Query<Map<String, dynamic>> query = _users.where(
      'role',
      isEqualTo: 'teacher',
    );
    if (!includeDisabled) {
      query = query.where('status', isEqualTo: 'active');
    }

    final snapshot = await query.get();
    final teachers = snapshot.docs
        .map((doc) => <String, dynamic>{'uid': doc.id, ...doc.data()})
        .toList();
    teachers.sort(
      (a, b) => (a['name'] ?? '').toString().toLowerCase().compareTo(
        (b['name'] ?? '').toString().toLowerCase(),
      ),
    );
    return teachers;
  }
}
