import 'package:consortium/core/widgets/refresh_action_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/meeting_service.dart';

class MeetingHistoryScreen extends StatefulWidget {
  const MeetingHistoryScreen({super.key});

  @override
  State<MeetingHistoryScreen> createState() => _MeetingHistoryScreenState();
}

class _MeetingHistoryScreenState extends State<MeetingHistoryScreen> {
  late Future<List<Map<String, dynamic>>> _future;
  String _status = 'All';
  String _dateRange = 'All time';
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _future = MeetingService.getMeetings();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  DateTime? _meetingDate(Map<String, dynamic> meeting) {
    final raw = meeting['date'] ?? meeting['createdAt'];
    if (raw is DateTime)
    {
      return raw;
    }
    if (raw is Timestamp)
    {
      return raw.toDate();
    }
    if (raw == null)
    {
      return null;
    }
    final text = raw.toString();
    final iso = DateTime.tryParse(
      text.substring(0, text.length >= 10 ? 10 : text.length),
    );
    if (iso != null)
    {
      return iso;
    }
    final alternate = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$')
        .firstMatch(text.trim());
    if (alternate != null) {
      return DateTime(
        int.parse(alternate.group(3)!),
        int.parse(alternate.group(2)!),
        int.parse(alternate.group(1)!),
      );
    }
    return null;
  }

  bool _matchesDate(Map<String, dynamic> meeting) {
    if (_dateRange == 'All time')
    {
      return true;
    }
    final date = _meetingDate(meeting);
    if (date == null) {
      return true; // Keep legacy rows whose date format is unknown.
    }
    final days = _dateRange == 'Last 7 days'
        ? 7
        : _dateRange == 'Last 30 days'
        ? 30
        : 90;
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return !date.isBefore(DateTime(cutoff.year, cutoff.month, cutoff.day));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: lightBackground,
    appBar: AppBar(
      title: const Text('Meeting History'),
      backgroundColor: navy,
      foregroundColor: Colors.white,
      actions: [
        RefreshActionButton(
          tooltip: 'Refresh history',
          onPressed: () =>
              setState(() => _future = MeetingService.getMeetings()),
        ),
      ],
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load meeting history: ${snapshot.error}'),
          );
        }
        final all = snapshot.data ?? [];
        final query = _search.text.toLowerCase().trim();
        final items = all.where((meeting) {
          final textMatches =
              query.isEmpty ||
              ['student', 'teacher', 'purpose', 'date', 'time', 'status']
                  .map((key) => '${meeting[key] ?? ''}'.toLowerCase())
                  .join(' ')
                  .contains(query);
          return (_status == 'All' || meeting['status'] == _status) &&
              textMatches &&
              _matchesDate(meeting);
        }).toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search student, teacher or meeting reason',
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _status,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items:
                          const [
                                'All',
                                'Pending',
                                'Upcoming',
                                'Completed',
                                'Rejected',
                              ]
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value),
                                ),
                              )
                              .toList(),
                      onChanged: (value) {
                        if (value != null)
                        {
                          setState(() => _status = value);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _dateRange,
                      decoration: const InputDecoration(
                        labelText: 'Date range',
                      ),
                      items:
                          const [
                                'All time',
                                'Last 7 days',
                                'Last 30 days',
                                'Last 90 days',
                              ]
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value),
                                ),
                              )
                              .toList(),
                      onChanged: (value) {
                        if (value != null)
                        {
                          setState(() => _dateRange = value);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Text('No meetings match these filters.'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final meeting = items[index];
                        final status = (meeting['status'] ?? 'Pending')
                            .toString();
                        final statusColor = status == 'Rejected'
                            ? Colors.red
                            : status == 'Completed'
                            ? Colors.green
                            : navy;
                        return Card(
                          color: Colors.white,
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: const Icon(Icons.event_note, color: navy),
                            title: Text(
                              '${meeting['teacher'] ?? 'Teacher'} • $status',
                            ),
                            subtitle: Text(
                              '${meeting['date'] ?? ''} at ${meeting['time'] ?? ''}\n'
                              'Reason: ${meeting['purpose'] ?? 'Not provided'}',
                            ),
                            isThreeLine: true,
                            trailing: Icon(
                              Icons.circle,
                              color: statusColor,
                              size: 10,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    ),
  );
}
