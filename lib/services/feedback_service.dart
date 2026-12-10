import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class FeedbackService {
  static const _key = 'consortium_course_feedback';
  static Future<List<Map<String, dynamic>>> getFeedback() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<void> addFeedback(Map<String, dynamic> item) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await getFeedback();
    all.insert(0, {
      ...item,
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'createdAt': DateTime.now().toIso8601String(),
    });
    await prefs.setString(_key, jsonEncode(all));
  }
}
