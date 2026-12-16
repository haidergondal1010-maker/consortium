import 'package:flutter/material.dart';

import '../../app_colors.dart';
import '../../services/lab_request_service.dart';
import '../../services/logout_service.dart';
import 'hod_lab_requests_screen.dart';
import '../shared/resources_screen.dart';
import 'hod_ratings_screen.dart';
import 'hod_engagement_screen.dart';
import 'teacher_account_management_screen.dart';
import 'course_management_screen.dart';
import 'student_applications_screen.dart';
import 'timetable_import_screen.dart';
import '../shared/user_profile_screen.dart';
import '../../widgets/profile_avatar.dart';

class HodDashboardScreen extends StatefulWidget {
  final String displayName;
  const HodDashboardScreen({
    super.key,
    this.displayName = 'Head of Department',
  });

  @override
  State<HodDashboardScreen> createState() => _HodDashboardScreenState();
}

class _HodDashboardScreenState extends State<HodDashboardScreen> {
  bool _isLoading = true;
  int _totalRequests = 0;
  int _pendingRequests = 0;
  int _approvedRequests = 0;
  int _rejectedRequests = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    final requests = await LabRequestService.getRequests();
    if (!mounted) return;

    setState(() {
      _totalRequests = requests.length;
      _pendingRequests = requests.where((r) => r['status'] == 'Pending').length;
      _approvedRequests = requests
          .where((r) => r['status'] == 'Approved')
          .length;
      _rejectedRequests = requests
          .where((r) => r['status'] == 'Rejected')
          .length;
      _isLoading = false;
    });
  }

  Future<void> _openLabRequests() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HodLabRequestsScreen()),
    );
    _loadDashboardData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightBackground,
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'HOD Dashboard',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'My Profile',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserProfileScreen(
                  role: 'HOD',
                  displayName: widget.displayName,
                ),
              ),
            ),
            icon: const ProfileAvatar(role: 'hod', radius: 16),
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
        onRefresh: _loadDashboardData,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: navy,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, ${widget.displayName}',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Manage requests and keep track of department activity.',
                    style: TextStyle(
                      color: Color(0xFFDCE5F3),
                      height: 1.4,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Lab request overview',
              style: TextStyle(
                color: navy,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      title: 'Total',
                      value: _totalRequests,
                      icon: Icons.assignment_outlined,
                      color: const Color(0xFF315B91),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      title: 'Pending',
                      value: _pendingRequests,
                      icon: Icons.pending_actions,
                      color: const Color(0xFFD58A19),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      title: 'Approved',
                      value: _approvedRequests,
                      icon: Icons.check_circle_outline,
                      color: const Color(0xFF27845B),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      title: 'Rejected',
                      value: _rejectedRequests,
                      icon: Icons.cancel_outlined,
                      color: const Color(0xFFB94A48),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 26),
            const Text(
              'Management',
              style: TextStyle(
                color: navy,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _FeatureTile(
              icon: Icons.science_outlined,
              title: 'Lab Requests',
              subtitle: 'Review, approve, or reject student requests',
              onTap: _openLabRequests,
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.assignment_ind_outlined,
              title: 'Student Applications',
              subtitle: 'View all students and review pending applications',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentApplicationsScreen())),
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.calendar_month_outlined,
              title: 'Import Timetable',
              subtitle: 'Validate and import a semester timetable from CSV',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TimetableImportScreen())),
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.manage_accounts_outlined,
              title: 'Teacher Accounts',
              subtitle:
                  'Create, view, disable, and reactivate teacher accounts',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const TeacherAccountManagementScreen(),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.menu_book_outlined,
              title: 'Courses',
              subtitle: 'Create courses and assign them to teachers',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CourseManagementScreen()),
              ).then((_) => setState(() {})),
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.location_on_outlined,
              title: 'Resource Tracking',
              subtitle: 'Add equipment and update its location or availability',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ResourcesScreen(canManage: true),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.star_outline_rounded,
              title: 'Course & Instructor Ratings',
              subtitle: 'Review student ratings and written feedback',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HodRatingsScreen()),
              ),
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.insights_outlined,
              title: 'Engagement Statistics',
              subtitle: 'View meeting, lab request, and feedback activity',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HodEngagementScreen()),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Pull down to refresh the dashboard statistics.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final int value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value.toString(),
                  style: const TextStyle(
                    color: navy,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF0F8),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: navy, size: 23),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: navy,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.black45),
            ],
          ),
        ),
      ),
    );
  }
}
