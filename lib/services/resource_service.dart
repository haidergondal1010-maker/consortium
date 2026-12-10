import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ResourceService {
  static const _key = 'consortium_resources';

  static Future<List<Map<String, dynamic>>> getResources() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      final initial = [
        {
          'id': 'r1',
          'name': 'Projector 01',
          'category': 'Projector',
          'location': 'Lecture Hall 1',
          'status': 'Available',
          'notes': 'HDMI connection',
        },
        {
          'id': 'r2',
          'name': 'Projector 02',
          'category': 'Projector',
          'location': 'Lecture Hall 2',
          'status': 'Available',
          'notes': 'Wireless presentation supported',
        },
        {
          'id': 'r3',
          'name': 'Laptop Cart',
          'category': 'Computer Equipment',
          'location': 'IT Store Room',
          'status': 'Available',
          'notes': '10 laptops',
        },
        {
          'id': 'r4',
          'name': 'Arduino Kit',
          'category': 'Electronics Equipment',
          'location': 'Electronics Lab',
          'status': 'In Use',
          'notes': 'Ask lab assistant before collection',
        },
        {
          'id': 'r5',
          'name': 'Portable Speaker',
          'category': 'Audio Equipment',
          'location': 'Department Office',
          'status': 'Available',
          'notes': 'For classroom use',
        },
      ];
      await prefs.setString(_key, jsonEncode(initial));
      return initial;
    }
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<void> saveResource(Map<String, dynamic> resource) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getResources();
    final id = resource['id']?.toString();
    final index = list.indexWhere((e) => e['id'].toString() == id);
    if (index >= 0) {
      list[index] = resource;
    } else {
      list.add({
        ...resource,
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
      });
    }
    await prefs.setString(_key, jsonEncode(list));
  }

  static Future<void> deleteResource(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getResources();
    list.removeWhere((e) => e['id'].toString() == id);
    await prefs.setString(_key, jsonEncode(list));
  }
}
