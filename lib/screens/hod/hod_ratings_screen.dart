import 'package:material_ui/material_ui.dart';

import '../../app_colors.dart';
import '../../services/feedback_service.dart';

class HodRatingsScreen extends StatefulWidget {
  const HodRatingsScreen({super.key});
  @override
  State<HodRatingsScreen> createState() => _HodRatingsScreenState();
}

class _HodRatingsScreenState extends State<HodRatingsScreen> {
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
        title: const Text('Course & Instructor Ratings'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snapshot.data ?? [];
          final average = all.isEmpty
              ? 0.0
              : all.fold<int>(
                      0,
                      (sum, item) =>
                          sum + ((item['rating'] as num?)?.toInt() ?? 0),
                    ) /
                    all.length;
          final grouped = <String, List<Map<String, dynamic>>>{};
          for (final item in all) {
            final key =
                '${item['course'] ?? 'Unknown course'} • ${item['teacher'] ?? 'Unknown instructor'}';
            grouped.putIfAbsent(key, () => []).add(item);
          }
          return RefreshIndicator(
            onRefresh: () async =>
                setState(() => _future = FeedbackService.getFeedback()),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: navy,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Department feedback overview',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        all.length.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'Total submissions',
                        style: TextStyle(color: Color(0xFFDCE5F3)),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ...List.generate(
                            5,
                            (index) => Icon(
                              index < average.round()
                                  ? Icons.star
                                  : Icons.star_border,
                              color: Colors.amber,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${average.toStringAsFixed(1)} / 5 average',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Course and instructor breakdown',
                  style: TextStyle(
                    color: navy,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                if (all.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'No feedback submitted yet. Student ratings will appear here.',
                    ),
                  ),
                ...grouped.entries.map((entry) {
                  final responses = entry.value;
                  final score =
                      responses.fold<int>(
                        0,
                        (sum, item) =>
                            sum + ((item['rating'] as num?)?.toInt() ?? 0),
                      ) /
                      responses.length;
                  return Card(
                    color: Colors.white,
                    elevation: 0,
                    child: ListTile(
                      title: Text(
                        entry.key,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: navy,
                        ),
                      ),
                      subtitle: Text('${responses.length} response(s)'),
                      trailing: Text(
                        '${score.toStringAsFixed(1)} ★',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}
