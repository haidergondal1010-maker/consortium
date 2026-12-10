import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LabRequestService {
  static const String storageKey = 'consortium_lab_requests';

  static Future<List<Map<String, dynamic>>> getRequests({
    String? studentName,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final savedData = preferences.getString(storageKey);

    if (savedData == null || savedData.isEmpty) {
      return [];
    }

    final decodedData = jsonDecode(savedData) as List<dynamic>;
    final requests = decodedData
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();

    final filtered = studentName == null
        ? requests
        : requests
              .where((request) => request['student'] == studentName)
              .toList();

    filtered.sort(
      (a, b) => (b['createdAt'] ?? '').toString().compareTo(
        (a['createdAt'] ?? '').toString(),
      ),
    );

    return filtered;
  }

  static Future<void> addRequest(Map<String, dynamic> request) async {
    final preferences = await SharedPreferences.getInstance();
    final requests = await getRequests();

    requests.add({
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'student': request['student'] ?? 'Unknown Student',
      'lab': request['lab'] ?? '',
      'date': request['date'] is DateTime
          ? (request['date'] as DateTime).toIso8601String()
          : request['date'].toString(),
      'timeSlot': request['timeSlot'] ?? '',
      'course': request['course'] ?? '',
      'purpose': request['purpose'] ?? '',
      'status': 'Pending',
      'createdAt': DateTime.now().toIso8601String(),
    });

    await preferences.setString(storageKey, jsonEncode(requests));
  }

  static Future<void> updateRequestStatus(
    String requestId,
    String newStatus,
  ) async {
    if (!['Pending', 'Approved', 'Rejected'].contains(newStatus)) {
      throw ArgumentError('Invalid lab request status.');
    }

    final preferences = await SharedPreferences.getInstance();
    final requests = await getRequests();

    final index = requests.indexWhere(
      (request) => request['id']?.toString() == requestId,
    );

    if (index == -1) {
      throw Exception('Lab request not found.');
    }

    requests[index]['status'] = newStatus;
    requests[index]['reviewedAt'] = DateTime.now().toIso8601String();

    await preferences.setString(storageKey, jsonEncode(requests));
  }
}
