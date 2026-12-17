/// Framework- and Firebase-independent representation of an application user.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.role,
    this.name = '',
    this.email = '',
    this.department = '',
    this.semester = '',
    this.semesterKey = '',
    this.session = '',
    this.status = 'active',
    this.classNotificationsEnabled = true,
    this.classNotificationLeadMinutes = 15,
  });

  final String uid;
  final String role;
  final String name;
  final String email;
  final String department;
  final String semester;
  final String semesterKey;
  final String session;
  final String status;
  final bool classNotificationsEnabled;
  final int classNotificationLeadMinutes;

  factory UserProfile.fromMap(Map<String, dynamic> data) {
    return UserProfile(
      uid: (data['uid'] ?? '').toString(),
      role: (data['role'] ?? '').toString().toLowerCase(),
      name: (data['name'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      department: (data['department'] ?? '').toString(),
      semester: (data['semester'] ?? '').toString(),
      semesterKey: (data['semesterKey'] ?? '').toString(),
      session: (data['session'] ?? '').toString(),
      status: (data['status'] ?? 'active').toString(),
      classNotificationsEnabled:
          data['classNotificationsEnabled'] as bool? ?? true,
      classNotificationLeadMinutes:
          (data['classNotificationLeadMinutes'] as num?)?.toInt() ?? 15,
    );
  }

  /// Transitional adapter for presentation code still using map-shaped fields.
  Map<String, dynamic> toMap() => <String, dynamic>{
    'uid': uid,
    'role': role,
    'name': name,
    'email': email,
    'department': department,
    'semester': semester,
    'semesterKey': semesterKey,
    'session': session,
    'status': status,
    'classNotificationsEnabled': classNotificationsEnabled,
    'classNotificationLeadMinutes': classNotificationLeadMinutes,
  };

}
