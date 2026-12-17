import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:consortium/core/services/semester_utils.dart';

/// Reads and updates the authenticated user's profile in the capital-U Users collection.
class UserProfileService {
  static const String collectionName = 'Users';

  static String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null)
    {
      throw StateError('You must be signed in.');
    }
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

  /// A user may change contact and department details, but not their own name.
  static Future<void> updateMyProfile({
    String? department,
    String? phone,
  }) async {
    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (department != null)
    {
      updates['department'] = department.trim();
    }
    if (phone != null)
    {
      updates['phone'] = phone.trim();
    }
    await _users.doc(_uid).update(updates);
  }

  static Future<void> saveNotificationPreferences({
    required bool enabled,
    required int leadMinutes,
  }) async {
    if (![5, 10, 15, 20, 25, 30].contains(leadMinutes)) {
      throw ArgumentError('Choose a reminder time between 5 and 30 minutes.');
    }
    await _users.doc(_uid).update({
      'classNotificationsEnabled': enabled,
      'classNotificationLeadMinutes': leadMinutes,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updateStudentApplication({
    required String studentId,
    required String name,
    required String semester,
    required String rollNumber,
    String session = '',
  }) async {
    if (await getMyRole() != 'hod') {
      throw StateError('Only the HOD can edit student applications.');
    }
    final cleanName = name.trim();
    final normalizedRoll = rollNumber.trim().toUpperCase();
    if (cleanName.isEmpty || cleanName.length > 100) {
      throw ArgumentError('Enter a valid student name.');
    }
    if (!RegExp(r'^[A-Z0-9_-]{1,40}$').hasMatch(normalizedRoll)) {
      throw ArgumentError(
        'Use a valid roll number with letters, numbers, hyphens or underscores.',
      );
    }
    final key = SemesterUtils.key(semester);
    if (!['1', '2', '3', '4', '5', '6', '7', '8'].contains(key)) {
      throw ArgumentError('Select a valid semester.');
    }

    final db = FirebaseFirestore.instance;
    final studentRef = _users.doc(studentId);
    final newRollRef = db.collection('StudentRollNumbers').doc(normalizedRoll);
    await db.runTransaction((transaction) async {
      final studentSnapshot = await transaction.get(studentRef);
      if (!studentSnapshot.exists ||
          studentSnapshot.data()?['role'] != 'student') {
        throw StateError('The selected student application no longer exists.');
      }
      final oldRoll = (studentSnapshot.data()?['rollNumber'] ?? '')
          .toString()
          .trim()
          .toUpperCase();

      // Most HOD edits only change the student's name, semester or session.
      // Do not touch StudentRollNumbers unless the roll number actually changes;
      // older/manual profiles may not have a reservation record yet.
      if (oldRoll == normalizedRoll) {
        transaction.update(studentRef, {
          'name': cleanName,
          'semester': semester,
          'semesterKey': key,
          'session': session.trim(),
          'sessionKey': SemesterUtils.sessionKey(session),
          'rollNumber': normalizedRoll,
          'applicationUpdatedAt': FieldValue.serverTimestamp(),
          'applicationUpdatedBy': _uid,
        });
        return;
      }

      final newClaim = await transaction.get(newRollRef);
      if (newClaim.exists && newClaim.data()?['uid'] != studentId) {
        throw StateError(
          'That roll number is already assigned to another student.',
        );
      }

      DocumentSnapshot<Map<String, dynamic>>? oldClaim;
      DocumentReference<Map<String, dynamic>>? oldRollRef;
      if (oldRoll.isNotEmpty) {
        oldRollRef = db.collection('StudentRollNumbers').doc(oldRoll);
        oldClaim = await transaction.get(oldRollRef);
      }

      transaction.update(studentRef, {
        'name': cleanName,
        'semester': semester,
        'semesterKey': key,
        'session': session.trim(),
        'sessionKey': SemesterUtils.sessionKey(session),
        'rollNumber': normalizedRoll,
        'applicationUpdatedAt': FieldValue.serverTimestamp(),
        'applicationUpdatedBy': _uid,
      });
      if (!newClaim.exists) {
        transaction.set(newRollRef, {
          'uid': studentId,
          'rollNumber': normalizedRoll,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      if (oldClaim != null &&
          oldClaim.exists &&
          oldClaim.data()?['uid'] == studentId) {
        transaction.delete(oldRollRef!);
      }
    });
  }

  static Future<void> updateTeacherIdentity({
    required String teacherId,
    required String name,
    required String department,
  }) async {
    if (await getMyRole() != 'hod') {
      throw StateError('Only the HOD can edit teacher details.');
    }
    final cleanName = name.trim();
    final cleanDepartment = department.trim();
    if (cleanName.isEmpty || cleanName.length > 100) {
      throw ArgumentError('Enter a valid teacher name.');
    }
    if (cleanDepartment.isEmpty || cleanDepartment.length > 100) {
      throw ArgumentError('Enter a valid department.');
    }
    final ref = _users.doc(teacherId);
    final existing = await ref.get();
    if (!existing.exists || existing.data()?['role'] != 'teacher') {
      throw StateError('The selected teacher account could not be found.');
    }
    await ref.update({
      'name': cleanName,
      'department': cleanDepartment,
      'status': existing.data()?['status'] ?? 'active',
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': _uid,
    });

    // Keep denormalized display labels in published timetables and course cards in sync.
    final timetableRows = await FirebaseFirestore.instance
        .collection('TimetableEntries')
        .where('teacherId', isEqualTo: teacherId)
        .get();
    for (var start = 0; start < timetableRows.docs.length; start += 400) {
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in timetableRows.docs.skip(start).take(400)) {
        batch.update(doc.reference, {'teacherName': cleanName});
      }
      await batch.commit();
    }
    final courseRows = await FirebaseFirestore.instance
        .collection('Courses')
        .where('teacherIds', arrayContains: teacherId)
        .get();
    for (var start = 0; start < courseRows.docs.length; start += 400) {
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in courseRows.docs.skip(start).take(400)) {
        final data = doc.data();
        final ids = (data['teacherIds'] as List? ?? [])
            .map((v) => v.toString())
            .toList();
        final names = (data['teacherNames'] as List? ?? [])
            .map((v) => v.toString())
            .toList();
        final index = ids.indexOf(teacherId);
        if (index >= 0) {
          while (names.length < ids.length) {
            names.add('Teacher');
          }
          names[index] = cleanName;
          batch.update(doc.reference, {
            'teacherNames': names,
            'updatedAt': FieldValue.serverTimestamp(),
            'updatedBy': _uid,
          });
        }
      }
      await batch.commit();
    }
    final assignmentRows = await FirebaseFirestore.instance
        .collection('SemesterCourseAssignments')
        .where('teacherId', isEqualTo: teacherId)
        .get();
    for (var start = 0; start < assignmentRows.docs.length; start += 400) {
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in assignmentRows.docs.skip(start).take(400)) {
        batch.update(doc.reference, {
          'teacherName': cleanName,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': _uid,
        });
      }
      await batch.commit();
    }
  }

  /// Repairs older timetable imports and student profiles that predate semester keys.
  /// The HOD runs this once on dashboard entry; writes are chunked below Firestore's batch limit.
  static Future<int> repairLegacySemesterData() async {
    if (await getMyRole() != 'hod') {
      throw StateError('Only the HOD can repair semester indexes.');
    }
    final db = FirebaseFirestore.instance;
    final timetable = await db.collection('TimetableEntries').get();
    final assignments = <String, Map<String, dynamic>>{};
    final sessionsBySemester = <String, Set<String>>{};

    for (final doc in timetable.docs) {
      final row = doc.data();
      final semester = (row['semester'] ?? '').toString();
      final semesterKey = SemesterUtils.key(row['semesterKey'] ?? semester);
      final session = (row['session'] ?? '').toString().trim();
      if (session.isNotEmpty) {
        sessionsBySemester
            .putIfAbsent(semesterKey, () => <String>{})
            .add(session);
      }
      final courseId = (row['courseId'] ?? '').toString();
      final teacherId = (row['teacherId'] ?? '').toString();
      if (!['1', '2', '3', '4', '5', '6', '7', '8'].contains(semesterKey) ||
          courseId.isEmpty ||
          teacherId.isEmpty) {
        continue;
      }
      final sessionKey = SemesterUtils.sessionKey(session);
      final id = '${semesterKey}__${courseId}__${teacherId}__${sessionKey}';
      assignments[id] = {
        'semester': semester,
        'semesterKey': semesterKey,
        'courseId': courseId,
        'courseCode': (row['courseCode'] ?? '').toString(),
        'teacherId': teacherId,
        'teacherName': (row['teacherName'] ?? '').toString(),
        'session': session,
        'sessionKey': sessionKey,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': _uid,
      };
    }

    final existingAssignments = await db
        .collection('SemesterCourseAssignments')
        .get();
    final staleAssignments = existingAssignments.docs
        .where((doc) => !assignments.containsKey(doc.id))
        .toList();
    final students = await _users.where('role', isEqualTo: 'student').get();
    final profileUpdates =
        <
          MapEntry<
            QueryDocumentSnapshot<Map<String, dynamic>>,
            Map<String, dynamic>
          >
        >[];
    for (final doc in students.docs) {
      final data = doc.data();
      final semesterKey = SemesterUtils.key(
        data['semesterKey'] ?? data['semester'],
      );
      if (!['1', '2', '3', '4', '5', '6', '7', '8'].contains(semesterKey)) {
        continue;
      }
      var session = (data['session'] ?? '').toString().trim();
      // Only infer a legacy student's cohort when the semester has one unique session.
      final availableSessions = sessionsBySemester[semesterKey] ?? <String>{};
      if (session.isEmpty && availableSessions.length == 1) {
        session = availableSessions.single;
      }
      final sessionKey = SemesterUtils.sessionKey(session);
      final updates = <String, dynamic>{};
      if (data['semesterKey'] != semesterKey) {
        updates['semesterKey'] = semesterKey;
      }
      if (data['sessionKey'] != sessionKey)
      {
        updates['sessionKey'] = sessionKey;
      }
      if ((data['session'] ?? '').toString().trim().isEmpty &&
          session.isNotEmpty) {
        updates['session'] = session;
      }
      if (updates.isNotEmpty) {
        updates['applicationUpdatedAt'] = FieldValue.serverTimestamp();
        updates['applicationUpdatedBy'] = _uid;
        profileUpdates.add(MapEntry(doc, updates));
      }
    }

    final assignmentItems = assignments.entries.toList();
    for (var start = 0; start < assignmentItems.length; start += 400) {
      final batch = db.batch();
      for (final item in assignmentItems.skip(start).take(400)) {
        batch.set(
          db.collection('SemesterCourseAssignments').doc(item.key),
          item.value,
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    }
    for (var start = 0; start < staleAssignments.length; start += 400) {
      final batch = db.batch();
      for (final doc in staleAssignments.skip(start).take(400)) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
    for (var start = 0; start < profileUpdates.length; start += 400) {
      final batch = db.batch();
      for (final item in profileUpdates.skip(start).take(400)) {
        batch.update(item.key.reference, item.value);
      }
      await batch.commit();
    }
    return assignments.length + staleAssignments.length + profileUpdates.length;
  }

  /// Returns active teacher profiles; the HOD may include disabled accounts for management.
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
    if (!includeDisabled)
    {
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
