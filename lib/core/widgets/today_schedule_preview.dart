import 'package:consortium/core/widgets/refresh_action_button.dart';
import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/timetable_service.dart';
import 'package:consortium/core/app/app_dependencies.dart';
import 'package:consortium/features/shared/domain/entities/timetable_entry.dart';
import 'package:consortium/features/shared/presentation/pages/timetable_screen.dart';

class TodaySchedulePreview extends StatefulWidget {
  const TodaySchedulePreview({super.key});

  @override
  State<TodaySchedulePreview> createState() => _TodaySchedulePreviewState();
}

class _TodaySchedulePreviewState extends State<TodaySchedulePreview> {
  late Future<List<TimetableEntry>> _future;

  @override
  void initState() {
    super.initState();
    _future = AppDependencies.getCurrentUserTimetable();
  }

  void _openTimetable() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TimetableScreen()),
    );
  }

  Future<void> _refresh() async {
    final future = AppDependencies.getCurrentUserTimetable();
    setState(() => _future = future);
    try {
      await future;
    } catch (_) {
      // The FutureBuilder displays the detailed load error.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Today's Schedule",
              style: TextStyle(
                color: navy,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RefreshActionButton(
                  tooltip: 'Refresh today’s schedule',
                  onPressed: _refresh,
                  compact: true,
                ),
                TextButton(
                  onPressed: _openTimetable,
                  child: const Text('View timetable'),
                ),
              ],
            ),
          ],
        ),
        FutureBuilder<List<TimetableEntry>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: LinearProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return _PreviewCard(
                child: Text(
                  'Schedule unavailable: ${snapshot.error}',
                  style: const TextStyle(color: Colors.blueGrey),
                ),
              );
            }
            final today = TimetableService.today.toLowerCase();
            final classes = (snapshot.data ?? [])
                .map((entry) => entry.toMap())
                .where(
                  (entry) =>
                      TimetableService.normalizeDay(entry['day']) == today,
                )
                .toList();
            if (classes.isEmpty) {
              return _PreviewCard(
                child: const Row(
                  children: [
                    Icon(
                      Icons.event_available_outlined,
                      color: Colors.blueGrey,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'No classes scheduled for today.',
                        style: TextStyle(color: Colors.blueGrey),
                      ),
                    ),
                  ],
                ),
              );
            }
            return Column(
              children: [
                ...classes
                    .take(3)
                    .map(
                      (entry) => _PreviewCard(
                        child: Row(
                          children: [
                            Container(
                              width: 4,
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFF4777B8),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${entry['startTime'] ?? ''} – ${entry['endTime'] ?? ''}',
                                    style: const TextStyle(
                                      color: Color(0xFF315B91),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${entry['courseCode'] ?? ''} • ${entry['courseTitle'] ?? 'Class'}',
                                    style: const TextStyle(
                                      color: navy,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${entry['room'] ?? 'Room TBA'}${entry['teacherName'] == null ? '' : ' • ${entry['teacherName']}'}${entry['session'] == null ? '' : ' • ${entry['session']}'}',
                                    style: const TextStyle(
                                      color: Colors.blueGrey,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                if (classes.length > 3)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _openTimetable,
                      child: Text('View ${classes.length - 3} more'),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PreviewCard extends StatelessWidget {
  final Widget child;
  const _PreviewCard({required this.child});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
    ),
    child: child,
  );
}
