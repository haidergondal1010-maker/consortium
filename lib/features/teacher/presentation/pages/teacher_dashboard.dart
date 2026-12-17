import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/meeting_service.dart';
import 'package:consortium/core/services/logout_service.dart';
import 'package:consortium/features/teacher/presentation/pages/teacher_meetings_screen.dart';
import 'package:consortium/features/teacher/presentation/pages/teacher_availability_screen.dart';
import 'package:consortium/features/teacher/presentation/pages/teacher_feedback_screen.dart';
import 'package:consortium/features/shared/presentation/pages/resources_screen.dart';
import 'package:consortium/features/shared/presentation/pages/settings_screen.dart';
import 'package:consortium/features/shared/presentation/pages/meeting_history_screen.dart';
import 'package:consortium/core/services/back_navigation_service.dart';
import 'package:consortium/core/services/class_notification_service.dart';
import 'package:consortium/core/widgets/profile_avatar.dart';
import 'package:consortium/core/widgets/today_schedule_preview.dart';
import 'package:consortium/features/shared/presentation/pages/timetable_screen.dart';

class TeacherDashboard extends StatefulWidget {
  final String teacherName;
  const TeacherDashboard({super.key, this.teacherName = 'Teacher'});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard>
    with WidgetsBindingObserver {
  late Future<List<Map<String, dynamic>>> _meetingsFuture;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reloadMeetings();
    _syncClassReminders();
  }

  Future<void> _syncClassReminders() async {
    try {
      await ClassNotificationService.syncForCurrentUser();
    } catch (error) {
      debugPrint('Teacher class reminder sync failed: $error');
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

  void _reloadMeetings() {
    _meetingsFuture = MeetingService.getMeetings();
  }

  Future<void> _openMeetings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherMeetingsScreen(teacherName: widget.teacherName),
      ),
    );
    if (mounted)
    {
      setState(_reloadMeetings);
    }
  }

  Future<void> _openAvailability() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeacherAvailabilityScreen()),
    );
  }

  Widget _statCard(String title, int value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 12),
            Text(
              value.toString(),
              style: const TextStyle(
                color: navy,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop)
        {
          BackNavigationService.sendToBackground();
        }
      },
      child: Scaffold(
        backgroundColor: lightBackground,
        appBar: AppBar(
          title: const Text('Teacher Dashboard'),
          backgroundColor: navy,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              tooltip: 'Settings',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(
                    role: 'Teacher',
                    displayName: widget.teacherName,
                  ),
                ),
              ),
              icon: const Icon(Icons.settings_outlined),
            ),
            IconButton(
              tooltip: 'Log out',
              onPressed: () => confirmLogout(context),
              icon: const Icon(Icons.logout),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async => setState(_reloadMeetings),
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _meetingsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Text('Could not load your meetings: ${snapshot.error}'),
                  ],
                );
              }

              final meetings = snapshot.data ?? [];
              final pending = meetings
                  .where((item) => item['status'] == 'Pending')
                  .length;
              final upcoming = meetings
                  .where((item) => item['status'] == 'Upcoming')
                  .length;
              final completed = meetings
                  .where((item) => item['status'] == 'Completed')
                  .length;
              final visibleMeetings = meetings
                  .where(
                    (item) =>
                        item['status'] == 'Pending' ||
                        item['status'] == 'Upcoming',
                  )
                  .take(4)
                  .toList();

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Welcome back, ${widget.teacherName}!',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Here is your live teaching overview.',
                    style: TextStyle(color: Colors.blueGrey, fontSize: 14),
                  ),
                  const SizedBox(height: 20),
                  const TodaySchedulePreview(),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TimetableScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.calendar_month_outlined),
                      label: const Text('View full timetable'),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Meeting Overview',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _statCard(
                        'Pending',
                        pending,
                        Icons.pending_actions,
                        Colors.orange,
                      ),
                      const SizedBox(width: 10),
                      _statCard(
                        'Upcoming',
                        upcoming,
                        Icons.event_available,
                        Colors.blue,
                      ),
                      const SizedBox(width: 10),
                      _statCard(
                        'Completed',
                        completed,
                        Icons.check_circle_outline,
                        Colors.green,
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Recent Meeting Requests',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      TextButton(
                        onPressed: _openMeetings,
                        child: const Text('View all'),
                      ),
                    ],
                  ),
                  if (visibleMeetings.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        'You have no pending or upcoming meetings.',
                        style: TextStyle(color: Colors.blueGrey),
                      ),
                    )
                  else
                    ...visibleMeetings.map((meeting) {
                      final status = (meeting['status'] ?? 'Pending')
                          .toString();
                      final date = DateTime.tryParse(
                        meeting['date']?.toString() ?? '',
                      );
                      final dateLabel = date == null
                          ? (meeting['date'] ?? '').toString()
                          : '${date.day}/${date.month}/${date.year}';
                      return Card(
                        color: Colors.white,
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFE8EEF8),
                            child: Icon(Icons.person_outline, color: navy),
                          ),
                          title: Text(
                            meeting['student']?.toString() ?? 'Student',
                          ),
                          subtitle: Text(
                            '${meeting['purpose'] ?? 'Meeting'}\n$dateLabel • ${meeting['time'] ?? ''}',
                          ),
                          isThreeLine: true,
                          trailing: Text(
                            status,
                            style: TextStyle(
                              color: status == 'Pending'
                                  ? Colors.orange
                                  : Colors.blue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onTap: _openMeetings,
                        ),
                      );
                    }),
                  const SizedBox(height: 24),
                  const Text(
                    'Quick Actions',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _openMeetings,
                      icon: const Icon(Icons.calendar_month),
                      label: const Text('Manage Meeting Requests'),
                      style: FilledButton.styleFrom(
                        backgroundColor: navy,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _openAvailability,
                      icon: const Icon(Icons.schedule),
                      label: const Text('Manage Availability'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MeetingHistoryScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.history),
                      label: const Text('Meeting History'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TeacherFeedbackScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.rate_review_outlined),
                      label: const Text('View Student Feedback'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ResourcesScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.devices_outlined),
                      label: const Text('Browse University Resources'),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
