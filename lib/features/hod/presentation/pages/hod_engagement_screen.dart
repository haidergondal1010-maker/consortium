import 'package:consortium/core/widgets/refresh_action_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/feedback_service.dart';
import 'package:consortium/core/services/lab_request_service.dart';
import 'package:consortium/core/services/meeting_service.dart';

class HodEngagementScreen extends StatefulWidget {
  const HodEngagementScreen({super.key});
  @override
  State<HodEngagementScreen> createState() => _HodEngagementScreenState();
}

class _HodEngagementScreenState extends State<HodEngagementScreen>
    with SingleTickerProviderStateMixin {
  late Future<Map<String, List<Map<String, dynamic>>>> _future;
  late final TabController _tabs;
  String _meetingFilter = 'All';
  String _labFilter = 'All';
  String _teacherFilter = 'All teachers';
  String _dateFilter = 'All time';
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _future = _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<Map<String, List<Map<String, dynamic>>>> _load() async {
    final results = await Future.wait([
      MeetingService.getMeetings(),
      LabRequestService.getRequests(),
      FeedbackService.getFeedback(),
    ]);
    return {'meetings': results[0], 'labs': results[1], 'feedback': results[2]};
  }

  String _text(Map<String, dynamic> item, List<String> fields) =>
      fields.map((key) => (item[key] ?? '').toString()).join(' ').toLowerCase();

  Widget _filter(
    List<String> options,
    String value,
    ValueChanged<String> onChanged,
  ) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
    child: DropdownButtonFormField<String>(
      value: value,
      decoration: const InputDecoration(labelText: 'Filter status'),
      items: options
          .map((v) => DropdownMenuItem(value: v, child: Text(v)))
          .toList(),
      onChanged: (v) {
        if (v != null)
        {
          onChanged(v);
        }
      },
    ),
  );

  bool _matchesDate(Map<String, dynamic> item) {
    if (_dateFilter == 'All time')
    {
      return true;
    }
    final raw = item['date'] ?? item['createdAt'] ?? item['submittedAt'];
    DateTime? date;
    if (raw is DateTime) {
      date = raw;
    }
    else if (raw is Timestamp) {
      date = raw.toDate();
    }
    else if (raw != null) {
      date = DateTime.tryParse(
      raw.toString().substring(
      0,
      raw.toString().length >= 10 ? 10 : raw.toString().length,
      ),
      );
    }
    if (date == null) {
      return true; // Preserve legacy rows without machine-readable dates.
    }
    final days = _dateFilter == 'Last 7 days'
        ? 7
        : _dateFilter == 'Last 30 days'
        ? 30
        : 90;
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return !date.isBefore(DateTime(cutoff.year, cutoff.month, cutoff.day));
  }

  bool _matchesTeacher(Map<String, dynamic> item) {
    if (_teacherFilter == 'All teachers')
    {
      return true;
    }
    final teacher = (item['teacher'] ?? item['teacherName'] ?? '').toString();
    return teacher == _teacherFilter;
  }

  Widget _globalFilters(List<String> teacherNames) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
    child: Column(
      children: [
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search student, teacher, subject or details',
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: teacherNames.contains(_teacherFilter)
                    ? _teacherFilter
                    : 'All teachers',
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Teacher'),
                items: ['All teachers', ...teacherNames]
                    .map(
                      (v) => DropdownMenuItem(
                        value: v,
                        child: Text(v, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) =>
                    setState(() => _teacherFilter = v ?? 'All teachers'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _dateFilter,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Date range'),
                items:
                    const [
                          'All time',
                          'Last 7 days',
                          'Last 30 days',
                          'Last 90 days',
                        ]
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                onChanged: (v) => setState(() => _dateFilter = v ?? 'All time'),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _itemList(
    List<Map<String, dynamic>> items, {
    required List<String> searchFields,
    required String emptyMessage,
    required Widget Function(Map<String, dynamic>) card,
  }) {
    final q = _search.text.trim().toLowerCase();
    final filtered = items
        .where(
          (item) =>
              (q.isEmpty || _text(item, searchFields).contains(q)) &&
              _matchesTeacher(item) &&
              _matchesDate(item),
        )
        .toList();
    if (filtered.isEmpty) {
      return Center(
      child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
      emptyMessage,
      style: const TextStyle(color: Colors.blueGrey),
      ),
      ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      itemCount: filtered.length,
      itemBuilder: (_, index) => card(filtered[index]),
    );
  }

  Widget _meetingCard(Map<String, dynamic> item) {
    final status = (item['status'] ?? 'Pending').toString();
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.event_note, color: navy),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${item['student'] ?? 'Student'} → ${item['teacher'] ?? 'Teacher'}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  status,
                  style: TextStyle(
                    color: status == 'Rejected'
                        ? Colors.red
                        : status == 'Completed'
                        ? Colors.green
                        : navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('${item['date'] ?? ''} • ${item['time'] ?? ''}'),
            const SizedBox(height: 5),
            Text('Reason: ${item['purpose'] ?? 'Not provided'}'),
          ],
        ),
      ),
    );
  }

  Widget _labCard(Map<String, dynamic> item) {
    final status = (item['status'] ?? 'Pending').toString();
    return Card(
      color: Colors.white,
      child: ListTile(
        leading: const Icon(Icons.science_outlined, color: navy),
        title: Text(
          '${item['student'] ?? 'Student'} • ${item['lab'] ?? 'Lab'}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${item['date'] ?? ''} • ${item['timeSlot'] ?? ''}\nCourse: ${item['course'] ?? '—'}\nPurpose: ${item['purpose'] ?? '—'}',
        ),
        isThreeLine: true,
        trailing: Text(
          status,
          style: const TextStyle(fontWeight: FontWeight.bold, color: navy),
        ),
      ),
    );
  }

  Widget _feedbackCard(Map<String, dynamic> item) => Card(
    color: Colors.white,
    child: ListTile(
      leading: const Icon(Icons.rate_review_outlined, color: navy),
      title: Text(
        '${item['course'] ?? 'Course'} • ${item['teacher'] ?? 'Teacher'}',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        'Student: ${item['student'] ?? 'Anonymous'}\nRating: ${item['rating'] ?? '—'}/5\n${item['comments'] ?? ''}',
      ),
      isThreeLine: true,
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: lightBackground,
    appBar: AppBar(
      title: const Text('Department Activity & Monitoring'),
      backgroundColor: navy,
      foregroundColor: Colors.white,
      bottom: TabBar(
        controller: _tabs,
        tabs: const [
          Tab(text: 'Meetings'),
          Tab(text: 'Lab activity'),
          Tab(text: 'Feedback'),
        ],
      ),
      actions: [
        RefreshActionButton(
          tooltip: 'Refresh activity',
          onPressed: () => setState(() => _future = _load()),
        ),
      ],
    ),
    body: FutureBuilder<Map<String, List<Map<String, dynamic>>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
          child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text('Could not load monitoring data: ${snapshot.error}'),
          ),
          );
        }
        final data = snapshot.data ?? {};
        final meetings = data['meetings'] ?? [];
        final labs = data['labs'] ?? [];
        final feedback = data['feedback'] ?? [];
        final teacherNames = <String>{
          ...meetings.map((m) => (m['teacher'] ?? '').toString()),
          ...labs.map((m) => (m['teacher'] ?? '').toString()),
          ...feedback.map(
            (m) => (m['teacher'] ?? m['teacherName'] ?? '').toString(),
          ),
        }..removeWhere((v) => v.trim().isEmpty);
        final sortedTeachers = teacherNames.toList()..sort();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(child: _metric('Meetings', meetings.length)),
                  const SizedBox(width: 8),
                  Expanded(child: _metric('Lab requests', labs.length)),
                  const SizedBox(width: 8),
                  Expanded(child: _metric('Feedback', feedback.length)),
                ],
              ),
            ),
            _globalFilters(sortedTeachers),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  Column(
                    children: [
                      _filter(
                        ['All', 'Pending', 'Upcoming', 'Completed', 'Rejected'],
                        _meetingFilter,
                        (v) => setState(() => _meetingFilter = v),
                      ),
                      Expanded(
                        child: _itemList(
                          meetings
                              .where(
                                (m) =>
                                    _meetingFilter == 'All' ||
                                    m['status'] == _meetingFilter,
                              )
                              .toList(),
                          searchFields: [
                            'student',
                            'teacher',
                            'purpose',
                            'date',
                            'time',
                          ],
                          emptyMessage: 'No matching meetings.',
                          card: _meetingCard,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      _filter(
                        ['All', 'Pending', 'Approved', 'Rejected'],
                        _labFilter,
                        (v) => setState(() => _labFilter = v),
                      ),
                      Expanded(
                        child: _itemList(
                          labs
                              .where(
                                (m) =>
                                    _labFilter == 'All' ||
                                    m['status'] == _labFilter,
                              )
                              .toList(),
                          searchFields: [
                            'student',
                            'teacher',
                            'lab',
                            'course',
                            'purpose',
                            'date',
                          ],
                          emptyMessage: 'No matching lab requests.',
                          card: _labCard,
                        ),
                      ),
                    ],
                  ),
                  _itemList(
                    feedback,
                    searchFields: [
                      'student',
                      'teacher',
                      'course',
                      'comments',
                      'date',
                    ],
                    emptyMessage: 'No feedback submissions yet.',
                    card: _feedbackCard,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _metric(String label, int value) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Text(
          '$value',
          style: const TextStyle(
            color: navy,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.blueGrey, fontSize: 11),
        ),
      ],
    ),
  );
}
