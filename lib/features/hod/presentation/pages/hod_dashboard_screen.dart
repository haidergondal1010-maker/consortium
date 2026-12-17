import 'package:consortium/core/widgets/popup.dart';

import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/lab_request_service.dart';
import 'package:consortium/core/services/logout_service.dart';
import 'package:consortium/features/hod/presentation/pages/hod_lab_requests_screen.dart';
import 'package:consortium/features/shared/presentation/pages/resources_screen.dart';
import 'package:consortium/features/hod/presentation/pages/hod_ratings_screen.dart';
import 'package:consortium/features/hod/presentation/pages/hod_engagement_screen.dart';
import 'package:consortium/features/hod/presentation/pages/teacher_account_management_screen.dart';
import 'package:consortium/features/hod/presentation/pages/course_management_screen.dart';
import 'package:consortium/features/hod/presentation/pages/student_applications_screen.dart';
import 'package:consortium/features/hod/presentation/pages/timetable_import_screen.dart';
import 'package:consortium/features/shared/presentation/pages/user_profile_screen.dart';
import 'package:consortium/core/widgets/profile_avatar.dart';
import 'package:consortium/core/widgets/today_schedule_preview.dart';
import 'package:consortium/features/shared/presentation/pages/timetable_screen.dart';
import 'package:consortium/features/shared/presentation/pages/settings_screen.dart';
import 'package:consortium/features/shared/presentation/pages/meeting_history_screen.dart';
import 'package:consortium/core/services/back_navigation_service.dart';
import 'package:consortium/core/services/user_profile_service.dart';
import 'package:consortium/core/widgets/app_navigation_bar.dart';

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
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _repairSemesterData();
    _loadDashboardData();
  }

  Future<void> _repairSemesterData() async {
    try {
      await UserProfileService.repairLegacySemesterData();
    } catch (error) {
      debugPrint('Semester index repair skipped: $error');
    }
  }

  Future<void> _loadDashboardData() async {
    try {
      final requests = await LabRequestService.getRequests();
      if (!mounted)
      {
        return;
      }
      setState(() {
        _totalRequests = requests.length;
        _pendingRequests = requests
            .where((r) => r['status'] == 'Pending')
            .length;
        _approvedRequests = requests
            .where((r) => r['status'] == 'Approved')
            .length;
        _rejectedRequests = requests
            .where((r) => r['status'] == 'Rejected')
            .length;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted)
      {
        return;
      }
      setState(() => _isLoading = false);
      showPopup(
        context,
        SnackBar(content: Text('Could not refresh dashboard data: $error')),
      );
    }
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
        appBar:
            (_selectedIndex == 1 || _selectedIndex == 2 || _selectedIndex == 3)
            ? null
            : AppBar(
                backgroundColor: navy,
                foregroundColor: Colors.white,
                elevation: 0,
                title: const Text(
                  'HOD Dashboard',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                actions: [
                  IconButton(
                    tooltip: 'Settings',
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SettingsScreen(
                          role: 'HOD',
                          displayName: widget.displayName,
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
        body: _buildNavigationBody(),
        bottomNavigationBar: _isLandscape(context)
            ? null
            : AppNavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (index) =>
                    setState(() => _selectedIndex = index),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.people_outline),
                    selectedIcon: Icon(Icons.people),
                    label: 'Apps',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.calendar_month_outlined),
                    selectedIcon: Icon(Icons.calendar_month),
                    label: 'Classes',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.monitor_heart_outlined),
                    selectedIcon: Icon(Icons.monitor_heart),
                    label: 'Activity',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.tune_outlined),
                    selectedIcon: Icon(Icons.tune),
                    label: 'Manage',
                  ),
                ],
              ),
      ),
    );
  }

  bool _isLandscape(BuildContext context) =>
      MediaQuery.of(context).orientation == Orientation.landscape &&
      MediaQuery.of(context).size.width > 600;

  Widget _buildNavigationBody() {
    final pages = <Widget>[
      _dashboardPage(),
      const StudentApplicationsScreen(),
      const TimetableScreen(),
      const HodEngagementScreen(),
      _managementPage(),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final landscape = _isLandscape(context);
        return Row(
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
                        radius: 23,
                        backgroundColor: navy,
                        child: Image.asset(
                          'assets/branding/consortium_icon_foreground.png',
                          width: 32,
                          height: 32,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const SizedBox(width: 42, child: Divider()),
                    ],
                  ),
                ),
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard),
                    label: Text('Dashboard'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.people_outline),
                    selectedIcon: Icon(Icons.people),
                    label: Text('Applications'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.calendar_month_outlined),
                    selectedIcon: Icon(Icons.calendar_month),
                    label: Text('Timetable'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.monitor_heart_outlined),
                    selectedIcon: Icon(Icons.monitor_heart),
                    label: Text('Activity'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.tune_outlined),
                    selectedIcon: Icon(Icons.tune),
                    label: Text('Manage'),
                  ),
                ],
              ),
            Expanded(
              child: IndexedStack(index: _selectedIndex, children: pages),
            ),
          ],
        );
      },
    );
  }

  Widget _dashboardPage() => RefreshIndicator(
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
        const SizedBox(height: 20),
        const TodaySchedulePreview(),
        const SizedBox(height: 10),
        _FeatureTile(
          icon: Icons.calendar_month_outlined,
          title: 'View Timetable',
          subtitle: 'View the full weekly schedule or a specific day',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TimetableScreen()),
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
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const StudentApplicationsScreen(),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _FeatureTile(
          icon: Icons.calendar_month_outlined,
          title: 'Import Timetable',
          subtitle: 'Validate and import a semester timetable from CSV',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TimetableImportScreen()),
          ),
        ),
        const SizedBox(height: 10),
        _FeatureTile(
          icon: Icons.manage_accounts_outlined,
          title: 'Teacher Accounts',
          subtitle: 'Create, view, disable, and reactivate teacher accounts',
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
  );

  Widget _managementPage() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const Text(
        'Department management',
        style: TextStyle(
          color: navy,
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 8),
      _FeatureTile(
        icon: Icons.assignment_outlined,
        title: 'Lab Requests',
        subtitle: 'Review and monitor lab bookings',
        onTap: _openLabRequests,
      ),
      const SizedBox(height: 10),
      _FeatureTile(
        icon: Icons.manage_accounts_outlined,
        title: 'Teacher Accounts',
        subtitle: 'Create, disable and reactivate teachers',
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
        subtitle: 'Create courses and assign teachers',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CourseManagementScreen()),
        ),
      ),
      const SizedBox(height: 10),
      _FeatureTile(
        icon: Icons.upload_file_outlined,
        title: 'Import Timetable',
        subtitle: 'Publish a semester timetable from CSV',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TimetableImportScreen()),
        ),
      ),
      const SizedBox(height: 10),
      _FeatureTile(
        icon: Icons.location_on_outlined,
        title: 'Resources',
        subtitle: 'Manage department equipment',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const ResourcesScreen(canManage: true),
          ),
        ),
      ),
      const SizedBox(height: 10),
      _FeatureTile(
        icon: Icons.star_outline,
        title: 'Ratings',
        subtitle: 'Review student feedback',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const HodRatingsScreen()),
        ),
      ),
      const SizedBox(height: 10),
      _FeatureTile(
        icon: Icons.history,
        title: 'Meeting history',
        subtitle: 'Search pending, rejected and completed meetings',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MeetingHistoryScreen()),
        ),
      ),
    ],
  );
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
