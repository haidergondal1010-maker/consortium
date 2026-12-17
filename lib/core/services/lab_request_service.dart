import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:consortium/core/services/user_profile_service.dart';

class LabRequestService {
  static CollectionReference<Map<String, dynamic>> get _requests =>
      FirebaseFirestore.instance.collection('LabRequests');

  static Future<List<Map<String, dynamic>>> getRequests() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null)
    {
      throw StateError('You must be signed in.');
    }

    final role = await UserProfileService.getMyRole();
    Query<Map<String, dynamic>> query = _requests;
    if (role != 'hod') {
      if (role != 'student') {
        throw StateError('Your account cannot view lab requests.');
      }
      query = query.where('studentId', isEqualTo: user.uid);
    }

    final snapshot = await query.get();
    final requests = snapshot.docs.map((doc) {
      final data = doc.data();
      final createdAt = data['createdAt'];
      return <String, dynamic>{
        'id': doc.id,
        ...data,
        if (createdAt is Timestamp)
          'createdAt': createdAt.toDate().toIso8601String(),
      };
    }).toList();
    requests.sort(
      (a, b) => (b['createdAt'] ?? '').toString().compareTo(
        (a['createdAt'] ?? '').toString(),
      ),
    );
    return requests;
  }

  static Future<void> addRequest(Map<String, dynamic> request) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null)
    {
      throw StateError('You must be signed in.');
    }
    if (await UserProfileService.getMyRole() != 'student') {
      throw StateError('Only students can submit lab requests.');
    }

    final profile = await UserProfileService.getMyProfile();
    final date = request['date'];
    await _requests.add({
      'studentId': user.uid,
      'student': (profile['name'] ?? request['student'] ?? 'Student')
          .toString(),
      'studentEmail': user.email ?? '',
      'lab': (request['lab'] ?? '').toString(),
      'date': date is DateTime ? date.toIso8601String() : date.toString(),
      'timeSlot': (request['timeSlot'] ?? '').toString(),
      'course': (request['course'] ?? '').toString(),
      'purpose': (request['purpose'] ?? '').toString(),
      'status': 'Pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updateRequestStatus(
    String requestId,
    String newStatus,
  ) async {
    if (!['Approved', 'Rejected'].contains(newStatus)) {
      throw ArgumentError('Invalid lab request status.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || await UserProfileService.getMyRole() != 'hod') {
      throw StateError('Only the HOD can review lab requests.');
    }

    await _requests.doc(requestId).update({
      'status': newStatus,
      'reviewedBy': user.uid,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }
}
