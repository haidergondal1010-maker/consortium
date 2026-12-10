import 'package:material_ui/material_ui.dart';

import '../../app_colors.dart';
import '../../services/feedback_service.dart';

class TeacherFeedbackScreen extends StatefulWidget {
  const TeacherFeedbackScreen({super.key});
  @override
  State<TeacherFeedbackScreen> createState() => _TeacherFeedbackScreenState();
}

class _TeacherFeedbackScreenState extends State<TeacherFeedbackScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = FeedbackService.getFeedback();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightBackground,
      appBar: AppBar(
        title: const Text('Student Feedback'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final feedback = snapshot.data ?? [];
          if (feedback.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No student feedback has been submitted yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.blueGrey),
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async =>
                setState(() => _future = FeedbackService.getFeedback()),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: feedback.length,
              itemBuilder: (context, index) {
                final item = feedback[index];
                final rating = (item['rating'] as num?)?.toInt() ?? 0;
                return Card(
                  color: Colors.white,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['course'] ?? 'Course',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: navy,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'Instructor: ${item['teacher'] ?? 'Not specified'}',
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            ...List.generate(
                              5,
                              (i) => Icon(
                                i < rating ? Icons.star : Icons.star_border,
                                color: Colors.amber,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text('$rating/5'),
                          ],
                        ),
                        if ((item['comments'] ?? '').toString().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text('“${item['comments']}”'),
                          ),
                        const SizedBox(height: 8),
                        Text(
                          'Submitted by ${item['student'] ?? 'Anonymous'}',
                          style: const TextStyle(
                            color: Colors.blueGrey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
