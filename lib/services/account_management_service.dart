import 'package:cloud_functions/cloud_functions.dart';

class AccountManagementService {
  static final FirebaseFunctions _functions = FirebaseFunctions.instance;

  static Future<String> createTeacher({
    required String name,
    required String email,
    required String department,
  }) async {
    final callable = _functions.httpsCallable('createTeacherAccount');
    final result = await callable.call(<String, dynamic>{
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'department': department.trim(),
    });
    final data = Map<String, dynamic>.from(result.data as Map);
    return data['uid'] as String;
  }

  static Future<void> setTeacherDisabled({
    required String uid,
    required bool disabled,
  }) async {
    final callable = _functions.httpsCallable('setTeacherAccountStatus');
    await callable.call(<String, dynamic>{'uid': uid, 'disabled': disabled});
  }
}
