import 'package:material_ui/material_ui.dart';

import '../../app_colors.dart';
import '../../services/meeting_service.dart';
import '../../services/lab_request_service.dart';
import '../../services/logout_service.dart';
import 'meeting_request_screen.dart';
import 'lab_requests_screen.dart';
import 'profile_screen.dart';
import 'course_feedback_screen.dart';
import '../shared/resources_screen.dart';

class StudentDashboard extends StatefulWidget {
  final String studentName;
  const StudentDashboard({super.key, this.studentName = 'Student'});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  List<Map<String, dynamic>> pendingRequests = [];
  String get studentName => widget.studentName;
  int _selectedIndex = 0;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomePage(),
      _buildMeetingsPage(),
      const ResourcesScreen(),
      StudentProfileScreen(studentName: studentName),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Dashboard'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: () => confirmLogout(context),
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(child: pages[_selectedIndex]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDCE6F5),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Meetings',
          ),
          NavigationDestination(
            icon: Icon(Icons.devices_outlined),
            selectedIcon: Icon(Icons.devices_rounded),
            label: 'Resources',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildHomePage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Good morning,',
                      style: TextStyle(color: Colors.blueGrey, fontSize: 14),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '$studentName 👋',
                      style: const TextStyle(
                        color: navy,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Welcome to Consortium',
                      style: TextStyle(color: Colors.blueGrey),
                    ),
                  ],
                ),
              ),
              CircleAvatar(
                radius: 25,
                backgroundColor: navy,
                child: Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ],
          ),

          const SizedBox(height: 26),

          // QUICK ACTIONS
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _actionCard(
                  icon: Icons.science_rounded,
                  title: 'Request a Lab',
                  subtitle: 'Book a laboratory',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            LabRequestsScreen(studentName: studentName),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _actionCard(
                  icon: Icons.people_alt_rounded,
                  title: 'Meet a Teacher',
                  subtitle: 'Request a meeting',
                  onTap: () async {
                    final result = await Navigator.push<Map<String, dynamic>>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MeetingRequestScreen(),
                      ),
                    );
                    if (result != null) {
                      result['student'] = studentName;
                      await MeetingService.addMeeting(result);
                      if (mounted) _showMessage('Meeting request submitted.');
                    }
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      CourseFeedbackScreen(studentName: studentName),
                ),
              ),
              icon: const Icon(Icons.star_outline_rounded),
              label: const Text('Rate a Course or Instructor'),
              style: OutlinedButton.styleFrom(
                foregroundColor: navy,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          const SizedBox(height: 26),

          // UPCOMING MEETINGS
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Upcoming Meetings',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedIndex = 1;
                  });
                },
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: 8),

          _buildUpcomingMeetingPreview(),

          const SizedBox(height: 26),

          const Text(
            'Recent Requests',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 14),
          _buildRecentRequestsPreview(),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildUpcomingMeetingPreview() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: MeetingService.getMeetings(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final meetings = (snapshot.data ?? [])
            .where((meeting) => meeting['status'] == 'Upcoming')
            .take(2)
            .toList();
        if (meetings.isEmpty) {
          return const Text(
            'No upcoming meetings yet.',
            style: TextStyle(color: Colors.blueGrey),
          );
        }
        return Column(
          children: meetings.map((meeting) {
            final date = DateTime.tryParse(meeting['date']?.toString() ?? '');
            final dateLabel = date == null
                ? (meeting['date'] ?? '').toString()
                : '${date.day}/${date.month}/${date.year}';
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _meetingCard(
                teacher: (meeting['teacher'] ?? 'Teacher').toString(),
                subject: (meeting['purpose'] ?? 'Meeting').toString(),
                date: '$dateLabel • ${(meeting['time'] ?? '').toString()}',
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildRecentRequestsPreview() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: LabRequestService.getRequests(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final requests = (snapshot.data ?? []).take(3).toList();
        if (requests.isEmpty) {
          return const Text(
            'You have not submitted any lab requests yet.',
            style: TextStyle(color: Colors.blueGrey),
          );
        }
        return Column(
          children: requests.map((request) {
            final status = (request['status'] ?? 'Pending').toString();
            final color = status == 'Approved'
                ? Colors.green
                : status == 'Rejected'
                ? Colors.red
                : Colors.orange;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _requestCard(
                title: (request['lab'] ?? 'Lab request').toString(),
                subtitle:
                    '${request['course'] ?? ''} • ${request['date'] ?? ''}',
                status: status,
                statusColor: color,
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: const Color(0xFFE8EEF8),
              child: Icon(icon, color: navy),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: navy,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _meetingCard({
    required String teacher,
    required String subject,
    required String date,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE8EEF8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              color: navy,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teacher,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subject,
                  style: const TextStyle(color: Colors.blueGrey, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  date,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _requestCard({
    required String title,
    required String subtitle,
    required String status,
    required Color statusColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.description_outlined, color: navy, size: 27),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMeetingsPage() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: MeetingService.getMeetings(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Center(child: Text('Could not load meetings.'));
        }

        final allMeetings = snapshot.data ?? [];

        List<Widget> meetingCardsFor(String status, Color statusColor) {
          final filtered = allMeetings
              .where((meeting) => meeting['status'] == status)
              .toList();

          if (filtered.isEmpty) {
            return [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No meetings found.',
                  style: TextStyle(color: Colors.blueGrey),
                ),
              ),
            ];
          }

          return filtered.map((meeting) {
            final dateValue = DateTime.tryParse(
              meeting['date']?.toString() ?? '',
            );

            final dateText = dateValue == null
                ? meeting['date'].toString()
                : '${dateValue.day}/${dateValue.month}/${dateValue.year}';

            final timeParts = (meeting['time']?.toString() ?? '').split(':');

            String timeText = meeting['time']?.toString() ?? '';

            if (timeParts.length == 2) {
              final hour = int.tryParse(timeParts[0]);
              final minute = int.tryParse(timeParts[1]);

              if (hour != null && minute != null) {
                timeText = TimeOfDay(
                  hour: hour,
                  minute: minute,
                ).format(context);
              }
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _meetingDetailCard(
                teacher: meeting['teacher'] ?? 'Unknown Teacher',
                subject: meeting['purpose'] ?? 'Meeting',
                date: dateText,
                time: timeText,
                status: status,
                statusColor: statusColor,
              ),
            );
          }).toList();
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'My Meetings',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Manage your meetings with teachers.',
                style: TextStyle(color: Colors.blueGrey),
              ),
              const SizedBox(height: 22),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: navy,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    final result = await Navigator.push<Map<String, dynamic>>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const MeetingRequestScreen(),
                      ),
                    );

                    if (result != null) {
                      result['student'] = studentName;

                      await MeetingService.addMeeting(result);

                      if (!mounted) return;

                      setState(() {});

                      _showMessage('Meeting request submitted successfully!');
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Request a Meeting'),
                ),
              ),

              const SizedBox(height: 28),

              const Text(
                'Upcoming Meetings',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 14),

              ...meetingCardsFor('Upcoming', Colors.blue),

              const SizedBox(height: 28),

              const Text(
                'Pending Requests',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 14),

              ...meetingCardsFor('Pending', Colors.orange),

              const SizedBox(height: 28),

              const Text(
                'Rejected Requests',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 14),

              ...meetingCardsFor('Rejected', Colors.red),

              const SizedBox(height: 28),

              const Text(
                'Past Meetings',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 14),

              ...meetingCardsFor('Completed', Colors.blueGrey),

              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _meetingDetailCard({
    required String teacher,
    required String subject,
    required String date,
    required String time,
    required String status,
    required Color statusColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFE8EEF8),
                child: Icon(Icons.person_rounded, color: navy),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      teacher,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subject,
                      style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 26),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: Colors.blueGrey,
              ),
              const SizedBox(width: 8),
              Text(date, style: const TextStyle(fontSize: 12)),
              const Spacer(),
              const Icon(
                Icons.access_time_rounded,
                size: 16,
                color: Colors.blueGrey,
              ),
              const SizedBox(width: 5),
              Text(time, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderPage(
    IconData icon,
    String title,
    String description,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 38,
              backgroundColor: const Color(0xFFE0E8F5),
              child: Icon(icon, size: 38, color: navy),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.blueGrey, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
