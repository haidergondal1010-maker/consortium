import 'package:consortium/core/widgets/popup.dart';

import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/meeting_service.dart';
import 'package:consortium/core/services/lab_request_service.dart';
import 'package:consortium/core/services/logout_service.dart';
import 'package:consortium/features/student/presentation/pages/meeting_request_screen.dart';
import 'package:consortium/features/student/presentation/pages/lab_requests_screen.dart';
import 'package:consortium/features/shared/presentation/pages/settings_screen.dart';
import 'package:consortium/features/shared/presentation/pages/meeting_history_screen.dart';
import 'package:consortium/core/services/back_navigation_service.dart';
import 'package:consortium/core/services/class_notification_service.dart';
import 'package:consortium/features/student/presentation/pages/course_feedback_screen.dart';
import 'package:consortium/features/shared/presentation/pages/resources_screen.dart';
import 'package:consortium/features/shared/presentation/pages/timetable_screen.dart';
import 'package:consortium/core/widgets/today_schedule_preview.dart';
import 'package:consortium/core/widgets/app_navigation_bar.dart';

class StudentDashboard extends StatefulWidget {
  final String studentName;
  const StudentDashboard({super.key, this.studentName = 'Student'});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard>
    with WidgetsBindingObserver {
  List<Map<String, dynamic>> pendingRequests = [];
  String get studentName => widget.studentName;
  int _selectedIndex = 0;

  void _showMessage(String message) {
    showPopup(context, SnackBar(content: Text(message)));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncClassReminders();
  }

  Future<void> _syncClassReminders() async {
    try {
      await ClassNotificationService.syncForCurrentUser();
    } catch (error) {
      debugPrint('Student class reminder sync failed: $error');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed)
    {
      _syncClassReminders();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _buildHomePage(),
      _buildMeetingsPage(),
      const TimetableScreen(),
      const ResourcesScreen(),
      SettingsScreen(role: 'Student', displayName: studentName),
    ];
    final landscape =
        MediaQuery.of(context).orientation == Orientation.landscape &&
        MediaQuery.of(context).size.width > 600;
    final destinations = const [
      (Icons.home_outlined, Icons.home_rounded, 'Home'),
      (Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Meet'),
      (
        Icons.calendar_view_week_outlined,
        Icons.calendar_month_rounded,
        'Classes',
      ),
      (Icons.devices_outlined, Icons.devices_rounded, 'Tools'),
      (Icons.settings_outlined, Icons.settings_rounded, 'Settings'),
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop)
        {
          BackNavigationService.sendToBackground();
        }
      },
      child: Scaffold(
        appBar: (_selectedIndex == 2 || _selectedIndex == 3)
            ? null
            : AppBar(
                title: Text(
                  [
                    'Student Dashboard',
                    'Meetings',
                    'Timetable',
                    'Resources',
                    'Settings',
                  ][_selectedIndex],
                ),
                backgroundColor: navy,
                foregroundColor: Colors.white,
                actions: [
                  IconButton(
                    tooltip: 'Log out',
                    onPressed: () => confirmLogout(context),
                    icon: const Icon(Icons.logout),
                  ),
                ],
              ),
        body: SafeArea(
          child: Row(
            children: [
              if (landscape)
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) =>
                      setState(() => _selectedIndex = index),
                  labelType: NavigationRailLabelType.none,
                  backgroundColor: Colors.white,
                  leading: Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: navy,
                          child: Image.asset(
                            'assets/branding/consortium_icon_foreground.png',
                            width: 31,
                            height: 31,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const SizedBox(width: 40, child: Divider()),
                      ],
                    ),
                  ),
                  destinations: destinations
                      .map(
                        (d) => NavigationRailDestination(
                          icon: Icon(d.$1),
                          selectedIcon: Icon(d.$2),
                          label: Text(d.$3),
                        ),
                      )
                      .toList(),
                ),
              Expanded(
                child: IndexedStack(index: _selectedIndex, children: pages),
              ),
            ],
          ),
        ),
        bottomNavigationBar: landscape
            ? null
            : AppNavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (index) =>
                    setState(() => _selectedIndex = index),
                destinations: destinations
                    .map(
                      (d) => NavigationDestination(
                        icon: Icon(d.$1),
                        selectedIcon: Icon(d.$2),
                        label: d.$3,
                      ),
                    )
                    .toList(),
              ),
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

          const SizedBox(height: 22),
          const TodaySchedulePreview(),
          const SizedBox(height: 12),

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
                      if (mounted)
                      {
                        _showMessage('Meeting request submitted.');
                      }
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
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MeetingHistoryScreen(),
                  ),
                ),
                icon: const Icon(Icons.history),
                label: const Text('View meeting history'),
              ),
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

                      if (!mounted)
                      {
                        return;
                      }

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
}
