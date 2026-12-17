/// Framework- and Firebase-independent representation of one scheduled class.
class TimetableEntry {
  const TimetableEntry({
    required this.id,
    required this.courseCode,
    required this.courseTitle,
    required this.teacherId,
    required this.teacherName,
    required this.day,
    required this.startTime,
    required this.endTime,
    this.room = '',
    this.semester = '',
    this.session = '',
  });

  final String id;
  final String courseCode;
  final String courseTitle;
  final String teacherId;
  final String teacherName;
  final String day;
  final String startTime;
  final String endTime;
  final String room;
  final String semester;
  final String session;

  factory TimetableEntry.fromMap(Map<String, dynamic> data) {
    return TimetableEntry(
      id: (data['id'] ?? '').toString(),
      courseCode: (data['courseCode'] ?? '').toString(),
      courseTitle: (data['courseTitle'] ?? '').toString(),
      teacherId: (data['teacherId'] ?? '').toString(),
      teacherName: (data['teacherName'] ?? '').toString(),
      day: (data['day'] ?? '').toString(),
      startTime: (data['startTime'] ?? '').toString(),
      endTime: (data['endTime'] ?? '').toString(),
      room: (data['room'] ?? '').toString(),
      semester: (data['semester'] ?? '').toString(),
      session: (data['session'] ?? '').toString(),
    );
  }

  /// Transitional adapter for presentation widgets not yet migrated to fields.
  Map<String, dynamic> toMap() {
    final result = <String, dynamic>{
      'id': id,
      'courseCode': courseCode,
      'courseTitle': courseTitle,
      'teacherId': teacherId,
      'day': day,
      'startTime': startTime,
      'endTime': endTime,
    };
    if (teacherName.isNotEmpty) {
      result['teacherName'] = teacherName;
    }
    if (room.isNotEmpty) {
      result['room'] = room;
    }
    if (semester.isNotEmpty) {
      result['semester'] = semester;
    }
    if (session.isNotEmpty) {
      result['session'] = session;
    }
    return result;
  }

}
