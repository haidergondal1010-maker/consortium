import 'package:cloud_firestore/cloud_firestore.dart';

class ResourceService {
  static CollectionReference<Map<String, dynamic>> get _resources =>
      FirebaseFirestore.instance.collection('Resources');

  static Future<List<Map<String, dynamic>>> getResources() async {
    final snapshot = await _resources.orderBy('name').get();
    return snapshot.docs
        .map((doc) => <String, dynamic>{'id': doc.id, ...doc.data()})
        .toList();
  }

  static Future<void> saveResource(Map<String, dynamic> resource) async {
    final id = resource['id']?.toString() ?? '';
    final data = <String, dynamic>{
      'name': (resource['name'] ?? '').toString().trim(),
      'category': (resource['category'] ?? '').toString().trim(),
      'location': (resource['location'] ?? '').toString().trim(),
      'notes': (resource['notes'] ?? '').toString().trim(),
      'status': (resource['status'] ?? 'Available').toString(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (id.isEmpty) {
      data['createdAt'] = FieldValue.serverTimestamp();
      await _resources.add(data);
    } else {
      await _resources.doc(id).update(data);
    }
  }

  static Future<void> deleteResource(String id) async {
    await _resources.doc(id).delete();
  }
}
