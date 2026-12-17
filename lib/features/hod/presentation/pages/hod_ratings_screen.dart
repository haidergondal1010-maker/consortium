import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/feedback_service.dart';

class HodRatingsScreen extends StatefulWidget {
  const HodRatingsScreen({super.key});
  @override
  State<HodRatingsScreen> createState() => _HodRatingsScreenState();
}

class _HodRatingsScreenState extends State<HodRatingsScreen> {
  late Future<List<Map<String, dynamic>>> _future;
  final TextEditingController _search = TextEditingController();
  int _minimumRating = 0;
  @override
  void initState() {
    super.initState();
    _future = FeedbackService.getFeedback();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Could not load feedback: ${snapshot.error}'),
              ),
            );
          }
          final all = snapshot.data ?? [];
          final query = _search.text.trim().toLowerCase();
          final visible = all.where((item) {
            final text = ['course', 'teacher', 'student', 'comments']
                .map((key) => (item[key] ?? '').toString().toLowerCase())
                .join(' ');
            final rating = (item['rating'] as num?)?.toInt() ?? 0;
            return (query.isEmpty || text.contains(query)) &&
                (_minimumRating == 0 || rating >= _minimumRating);
          }).toList();
          final average = visible.isEmpty
              ? 0.0
              : visible.fold<int>(
                      0,
                      (sum, item) =>
                          sum + ((item['rating'] as num?)?.toInt() ?? 0),
                    ) /
                    visible.length;
          final grouped = <String, List<Map<String, dynamic>>>{};
          for (final item in visible) {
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
                        visible.length.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'Matching submissions',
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
                const SizedBox(height: 16),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search course, teacher, student or comment',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: _minimumRating,
                  decoration: const InputDecoration(
                    labelText: 'Minimum rating',
                  ),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('All ratings')),
                    DropdownMenuItem(
                      value: 3,
                      child: Text('3 stars and above'),
                    ),
                    DropdownMenuItem(
                      value: 4,
                      child: Text('4 stars and above'),
                    ),
                    DropdownMenuItem(value: 5, child: Text('5 stars only')),
                  ],
                  onChanged: (value) =>
                      setState(() => _minimumRating = value ?? 0),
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
                if (visible.isEmpty)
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
