import 'package:consortium/core/widgets/refresh_action_button.dart';
import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/timetable_service.dart';
import 'package:consortium/core/app/app_dependencies.dart';
import 'package:consortium/features/shared/domain/entities/timetable_entry.dart';
import 'package:consortium/features/shared/domain/entities/user_profile.dart';
import 'package:consortium/core/services/user_profile_service.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  late Future<List<TimetableEntry>> _future;
  String _selectedDay = TimetableService.today;
  bool _dayMode = true;
  String _selectedSession = 'All sessions';
  final Map<String, String?> _filters = {};
  late Future<UserProfile> _profileFuture;
  late Future<List<Map<String, dynamic>>> _teachersFuture;
  String? _selectedTeacherId;

  @override
  void initState() {
    super.initState();
    _future = AppDependencies.getCurrentUserTimetable();
    _profileFuture = AppDependencies.getCurrentUserProfile();
    _teachersFuture = UserProfileService.getTeachers();
  }

  Future<void> _refresh() async {
    final future = AppDependencies.getCurrentUserTimetable();
    setState(() {
      _future = future;
      _profileFuture = AppDependencies.getCurrentUserProfile();
    });
    try {
      await future;
    } catch (_) {
      // The FutureBuilder displays the detailed load error.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightBackground,
      appBar: AppBar(
        title: const Text('Class Timetable'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        actions: [
          RefreshActionButton(
            tooltip: 'Refresh timetable',
            onPressed: _refresh,
          ),
        ],
      ),
      body: FutureBuilder<List<TimetableEntry>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _MessageState(
              icon: Icons.cloud_off_outlined,
              title: 'Could not load timetable',
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
          }
          final allEntries = (snapshot.data ?? []).map((entry) => entry.toMap()).toList();
          final entries = _selectedTeacherId == null
              ? allEntries
              : allEntries
                    .where((e) => e['teacherId'] == _selectedTeacherId)
                    .toList();
          if (entries.isEmpty) {
            return const _MessageState(
              icon: Icons.event_busy_outlined,
              title: 'No timetable available',
              message: 'There are no classes assigned to your account yet. Check again after the HOD publishes the timetable.',
            );
          }
          final sessions =
              entries
                  .map((entry) => (entry['session'] ?? '').toString().trim())
                  .where((session) => session.isNotEmpty)
                  .toSet()
                  .toList()
                ..sort();
          final selectedSession = sessions.contains(_selectedSession)
              ? _selectedSession
              : 'All sessions';
          const labels = {
            'courseTitle': 'Subject',
            'teacherName': 'Teacher',
            'semester': 'Semester',
          };
          List<String> options(String k) =>
              entries
                  .map((e) => '${e[k] ?? ''}')
                  .where((v) => v.isNotEmpty)
                  .toSet()
                  .toList()
                ..sort();
          final sessionEntries = selectedSession == 'All sessions'
              ? entries
              : entries
                    .where((entry) => entry['session'] == selectedSession)
                    .toList();
          final filteredEntries = sessionEntries
              .where(
                (e) => _filters.entries.every(
                  (f) =>
                      f.value == null ||
                      !options(f.key).contains(f.value) ||
                      '${e[f.key]}' == f.value,
                ),
              )
              .toList();
          final visibleDays = TimetableService.days
              .where(
                (day) =>
                    filteredEntries.any((entry) => _sameDay(entry['day'], day)),
              )
              .toList();
          final selectedEntries = filteredEntries
              .where((entry) => _sameDay(entry['day'], _selectedDay))
              .toList();

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: navy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_month_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Your academic schedule',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${filteredEntries.length} scheduled classes • ${visibleDays.length} active days',
                              style: const TextStyle(
                                color: Color(0xFFDCE5F3),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      label: Text('Day by day'),
                      icon: Icon(Icons.today_outlined),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text('Full week'),
                      icon: Icon(Icons.view_week_outlined),
                    ),
                  ],
                  selected: {_dayMode},
                  onSelectionChanged: (selection) =>
                      setState(() => _dayMode = selection.first),
                ),
                FutureBuilder<UserProfile>(
                  future: _profileFuture,
                  builder: (context, profileSnapshot) {
                    if (profileSnapshot.data?.role != 'hod') {
                      return const SizedBox.shrink();
                    }
                    return FutureBuilder<List<Map<String, dynamic>>>(
                      future: _teachersFuture,
                      builder: (context, teacherSnapshot) {
                        final teachers = teacherSnapshot.data ?? [];
                        return Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: DropdownButtonFormField<String?>(
                            value: _selectedTeacherId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Filter by teacher',
                              prefixIcon: Icon(Icons.person_search_outlined),
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('All teachers'),
                              ),
                              ...teachers.map(
                                (t) => DropdownMenuItem<String?>(
                                  value: t['uid'].toString(),
                                  child: Text(
                                    (t['name'] ?? 'Teacher').toString(),
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (value) =>
                                setState(() => _selectedTeacherId = value),
                          ),
                        );
                      },
                    );
                  },
                ),
                if (sessions.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: selectedSession,
                    decoration: const InputDecoration(
                      labelText: 'Academic session',
                      prefixIcon: Icon(Icons.school_outlined),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 'All sessions',
                        child: Text('All sessions'),
                      ),
                      ...sessions.map(
                        (session) => DropdownMenuItem(
                          value: session,
                          child: Text(session),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedSession = value);
                      }
                    },
                  ),
                ],
                for (final f in labels.entries)
                  if (options(f.key).length > 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: DropdownButtonFormField<String?>(
                        initialValue: options(f.key).contains(_filters[f.key])
                            ? _filters[f.key]
                            : null,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: f.value),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('All'),
                          ),
                          ...options(f.key).map(
                            (v) => DropdownMenuItem<String?>(
                              value: v,
                              child: Text(v),
                            ),
                          ),
                        ],
                        onChanged: (v) => setState(() => _filters[f.key] = v),
                      ),
                    ),
                const SizedBox(height: 16),
                if (_dayMode) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: TimetableService.days.map((day) {
                        final hasClasses = visibleDays.contains(day);
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(day.substring(0, 3)),
                            selected: _selectedDay == day,
                            onSelected: (_) =>
                                setState(() => _selectedDay = day),
                            avatar: hasClasses
                                ? null
                                : const Icon(Icons.remove, size: 13),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _DayHeading(day: _selectedDay, count: selectedEntries.length),
                  if (selectedEntries.isEmpty)
                    const _EmptyDay()
                  else
                    ...selectedEntries.map((entry) => _ClassCard(entry: entry)),
                ] else ...[
                  ...TimetableService.days.where(visibleDays.contains).map((
                    day,
                  ) {
                    final dayEntries = filteredEntries
                        .where((entry) => _sameDay(entry['day'], day))
                        .toList();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _DayHeading(day: day, count: dayEntries.length),
                          ...dayEntries.map(
                            (entry) => _ClassCard(entry: entry),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  bool _sameDay(dynamic value, String day) =>
      TimetableService.normalizeDay(value) == day.toLowerCase();
}

class _DayHeading extends StatelessWidget {
  final String day;
  final int count;
  const _DayHeading({required this.day, required this.count});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10, top: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            day,
            style: const TextStyle(
              color: navy,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Text(
          '$count ${count == 1 ? 'class' : 'classes'}',
          style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
        ),
      ],
    ),
  );
}

class _ClassCard extends StatelessWidget {
  final Map<String, dynamic> entry;
  const _ClassCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 5,
              height: 66,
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
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${entry['courseCode'] ?? ''} • ${entry['courseTitle'] ?? 'Class'}',
                    style: const TextStyle(
                      color: navy,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      _Meta(
                        icon: Icons.person_outline,
                        text: (entry['teacherName'] ?? 'Teacher').toString(),
                      ),
                      _Meta(
                        icon: Icons.location_on_outlined,
                        text: (entry['room'] ?? 'Room TBA').toString(),
                      ),
                      if (entry['semester'] != null)
                        _Meta(
                          icon: Icons.school_outlined,
                          text: 'Semester ${entry['semester']}',
                        ),
                      if (entry['session'] != null)
                        _Meta(
                          icon: Icons.event_note_outlined,
                          text: entry['session'].toString(),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Meta({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: Colors.blueGrey),
      const SizedBox(width: 4),
      Text(text, style: const TextStyle(color: Colors.blueGrey, fontSize: 11)),
    ],
  );
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: const Column(
      children: [
        Icon(Icons.free_breakfast_outlined, size: 30, color: Colors.blueGrey),
        SizedBox(height: 8),
        Text(
          'No classes scheduled for this day.',
          style: TextStyle(color: Colors.blueGrey),
        ),
      ],
    ),
  );
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Future<void> Function()? onRetry;
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Colors.blueGrey),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              color: navy,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.blueGrey),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ],
      ),
    ),
  );
}
