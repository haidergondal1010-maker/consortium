import 'package:material_ui/material_ui.dart';

import '../../app_colors.dart';
import '../../services/meeting_service.dart';
import '../../services/lab_request_service.dart';
import '../../services/feedback_service.dart';

class HodEngagementScreen extends StatefulWidget {
  const HodEngagementScreen({super.key});
  @override
  State<HodEngagementScreen> createState() => _HodEngagementScreenState();
}

class _HodEngagementScreenState extends State<HodEngagementScreen> {
  late Future<Map<String, int>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Map<String, int>> _load() async {
    final meetings = await MeetingService.getMeetings();
    final labs = await LabRequestService.getRequests();
    final feedback = await FeedbackService.getFeedback();
    return {
      'Meetings': meetings.length,
      'Pending meetings': meetings
          .where((item) => item['status'] == 'Pending')
          .length,
      'Approved meetings': meetings
          .where((item) => item['status'] == 'Approved')
          .length,
      'Lab requests': labs.length,
      'Pending lab requests': labs
          .where((item) => item['status'] == 'Pending')
          .length,
      'Feedback submissions': feedback.length,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightBackground,
      appBar: AppBar(
        title: const Text('Engagement Statistics'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<Map<String, int>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data ?? {};
          return RefreshIndicator(
            onRefresh: () async => setState(() => _future = _load()),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Department activity',
                  style: TextStyle(
                    color: navy,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'A snapshot of activity recorded in this app on this device.',
                  style: TextStyle(color: Colors.blueGrey),
                ),
                const SizedBox(height: 18),
                ...data.entries.map(
                  (entry) => Card(
                    color: Colors.white,
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE8EEF8),
                        child: Icon(Icons.insights, color: navy),
                      ),
                      title: Text(
                        entry.key,
                        style: const TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: Text(
                        entry.value.toString(),
                        style: const TextStyle(
                          color: navy,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'These figures are local prototype statistics, not live university-wide analytics.',
                  style: TextStyle(color: Colors.blueGrey, fontSize: 12),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
