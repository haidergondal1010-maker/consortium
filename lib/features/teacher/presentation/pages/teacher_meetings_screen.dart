import 'package:consortium/core/widgets/popup.dart';

import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/meeting_service.dart';

class TeacherMeetingsScreen extends StatefulWidget {
  final String teacherName;

  const TeacherMeetingsScreen({super.key, required this.teacherName});

  @override
  State<TeacherMeetingsScreen> createState() => _TeacherMeetingsScreenState();
}

class _TeacherMeetingsScreenState extends State<TeacherMeetingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController tabController;

  List<Map<String, dynamic>> meetings = [];
  bool isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    tabController = TabController(length: 4, vsync: this);

    loadMeetings();
  }

  @override
  void dispose() {
    tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Load only meetings assigned to this teacher.
  Future<void> loadMeetings() async {
    try {
      final savedMeetings = await MeetingService.getMeetings();

      if (!mounted)
      {
        return;
      }

      setState(() {
        meetings = savedMeetings;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted)
      {
        return;
      }

      setState(() {
        isLoading = false;
      });

      showPopup(
        context,
        SnackBar(content: Text('Could not load meetings: $e')),
      );
    }
  }

  // Update meeting status and refresh the list.
  Future<void> updateStatus(String id, String status) async {
    try {
      await MeetingService.updateMeetingStatus(id, status);

      await loadMeetings();

      if (!mounted)
      {
        return;
      }

      showPopup(
        context,
        SnackBar(content: Text('Meeting $status successfully.')),
      );
    } catch (e) {
      if (!mounted)
      {
        return;
      }

      showPopup(
        context,
        SnackBar(content: Text('Could not update meeting: $e')),
      );
    }
  }

  // Format saved date.
  String formatDate(String value) {
    final date = DateTime.tryParse(value);

    if (date == null)
    {
      return value;
    }

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // Format saved time.
  String formatTime(String value) {
    final parts = value.split(':');

    if (parts.length != 2)
    {
      return value;
    }

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null)
    {
      return value;
    }

    return TimeOfDay(hour: hour, minute: minute).format(context);
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'Upcoming':
        return Colors.blue;
      case 'Pending':
        return Colors.orange;
      case 'Completed':
        return Colors.green;
      case 'Rejected':
        return Colors.red;
      default:
        return Colors.blueGrey;
    }
  }

  // Build an individual meeting card.
  Widget buildMeetingCard(Map<String, dynamic> meeting) {
    final status = meeting['status'] ?? 'Pending';
    final id = meeting['id'] ?? '';

    return Card(
      color: Colors.white,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: lightBackground,
                  child: Icon(Icons.person, color: navy),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meeting['student'] ?? 'Unknown Student',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'Student meeting request',
                        style: TextStyle(color: Colors.blueGrey),
                      ),
                    ],
                  ),
                ),

                Text(
                  status,
                  style: TextStyle(
                    color: getStatusColor(status),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const Divider(height: 28),

            Row(
              children: [
                const Icon(Icons.calendar_today, size: 16, color: navy),
                const SizedBox(width: 8),

                Flexible(child: Text(formatDate(meeting['date'] ?? ''))),

                const SizedBox(width: 18),

                const Icon(Icons.access_time, size: 16, color: navy),
                const SizedBox(width: 8),

                Text(formatTime(meeting['time'] ?? '')),
              ],
            ),

            const SizedBox(height: 12),

            Text(
              'Purpose: ${meeting['purpose'] ?? ''}',
              style: const TextStyle(color: Colors.blueGrey),
            ),

            if (status == 'Pending') ...[
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => updateStatus(id, 'Rejected'),
                      child: const Text('Reject'),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => updateStatus(id, 'Upcoming'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: navy,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Accept'),
                    ),
                  ),
                ],
              ),
            ],

            if (status == 'Upcoming') ...[
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => updateStatus(id, 'Completed'),
                  child: const Text('Mark as Completed'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Build a list for a particular status.
  Widget buildMeetingList(String status) {
    final query = _searchController.text.trim().toLowerCase();
    final filteredMeetings = meetings.where((meeting) {
      final statusMatches = meeting['status'] == status;
      final searchable = [
        'student',
        'purpose',
        'date',
        'time',
      ].map((key) => '${meeting[key] ?? ''}').join(' ').toLowerCase();
      return statusMatches && (query.isEmpty || searchable.contains(query));
    }).toList();

    if (filteredMeetings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              status == 'Rejected' ? Icons.event_busy : Icons.event_note,
              size: 48,
              color: Colors.blueGrey.shade300,
            ),

            const SizedBox(height: 12),

            Text(
              'No $status meetings found.',
              style: const TextStyle(color: Colors.blueGrey, fontSize: 15),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredMeetings.length,
      itemBuilder: (context, index) {
        return buildMeetingCard(filteredMeetings[index]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.teacherName} - Meetings'),
        backgroundColor: navy,
        foregroundColor: Colors.white,

        bottom: TabBar(
          controller: tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,

          tabs: const [
            Tab(text: 'Upcoming'),
            Tab(text: 'Pending'),
            Tab(text: 'Completed'),
            Tab(text: 'Rejected'),
          ],
        ),
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search student, reason, date or time',
                    ),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: tabController,
                    children: [
                      buildMeetingList('Upcoming'),
                      buildMeetingList('Pending'),
                      buildMeetingList('Completed'),
                      buildMeetingList('Rejected'),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
