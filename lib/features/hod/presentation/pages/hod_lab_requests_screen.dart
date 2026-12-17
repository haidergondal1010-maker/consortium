import 'package:consortium/core/widgets/popup.dart';

import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/lab_request_service.dart';

class HodLabRequestsScreen extends StatefulWidget {
  const HodLabRequestsScreen({super.key});

  @override
  State<HodLabRequestsScreen> createState() => _HodLabRequestsScreenState();
}

class _HodLabRequestsScreenState extends State<HodLabRequestsScreen> {
  static const List<String> _filters = [
    'All',
    'Pending',
    'Approved',
    'Rejected',
  ];

  String _selectedFilter = 'Pending';
  late Future<List<Map<String, dynamic>>> _requestsFuture;
  bool _isUpdating = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  void _loadRequests() {
    _requestsFuture = LabRequestService.getRequests();
  }

  Future<void> _refresh() async {
    setState(_loadRequests);
    await _requestsFuture;
  }

  Future<void> _changeStatus(
    Map<String, dynamic> request,
    String status,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('$status lab request?'),
        content: Text(
          'Are you sure you want to $status the request for '
          '${request['lab'] ?? 'this lab'}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: navy),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(status),
          ),
        ],
      ),
    );

    if (confirmed != true)
    {
      return;
    }

    setState(() => _isUpdating = true);

    try {
      await LabRequestService.updateRequestStatus(
        request['id'].toString(),
        status,
      );

      if (!mounted)
      {
        return;
      }
      setState(_loadRequests);
      _showMessage('Request $status successfully.');
    } catch (_) {
      if (mounted) {
        _showMessage('Could not update this request. Please try again.');
      }
    } finally {
      if (mounted)
      {
        setState(() => _isUpdating = false);
      }
    }
  }

  void _showMessage(String message) {
    showPopup(context, SnackBar(content: Text(message)));
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Approved':
        return Colors.green;
      case 'Rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null)
    {
      return value;
    }
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lab Allocation Requests'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _requestsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: const [
                  Center(child: Text('Could not load lab requests.')),
                ],
              );
            }

            final requests = snapshot.data ?? [];
            final pendingCount = requests
                .where((request) => request['status'] == 'Pending')
                .length;
            final approvedCount = requests
                .where((request) => request['status'] == 'Approved')
                .length;
            final rejectedCount = requests
                .where((request) => request['status'] == 'Rejected')
                .length;

            final query = _searchController.text.trim().toLowerCase();
            final visibleRequests = requests.where((request) {
              final statusMatches =
                  _selectedFilter == 'All' ||
                  request['status'] == _selectedFilter;
              final searchable = [
                'student',
                'studentEmail',
                'lab',
                'course',
                'purpose',
                'date',
              ].map((key) => '${request[key] ?? ''}').join(' ').toLowerCase();
              return statusMatches &&
                  (query.isEmpty || searchable.contains(query));
            }).toList();

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Review Lab Requests',
                  style: TextStyle(
                    color: navy,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Review student laboratory requests and approve or reject them.',
                  style: TextStyle(color: Colors.blueGrey, height: 1.4),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _summaryCard(
                        'Pending',
                        pendingCount,
                        Colors.orange,
                        Icons.pending_actions,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _summaryCard(
                        'Approved',
                        approvedCount,
                        Colors.green,
                        Icons.check_circle_outline,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _summaryCard(
                        'Rejected',
                        rejectedCount,
                        Colors.red,
                        Icons.cancel_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Text(
                  'Filter Requests',
                  style: TextStyle(
                    color: navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _filters.map((filter) {
                      final selected = _selectedFilter == filter;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(filter),
                          selected: selected,
                          selectedColor: navy,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : navy,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            setState(() => _selectedFilter = filter);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search student, lab, course or reason',
                  ),
                ),
                const SizedBox(height: 16),
                if (visibleRequests.isEmpty)
                  _emptyState()
                else
                  ...visibleRequests.map(_requestCard),
                const SizedBox(height: 20),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _summaryCard(String title, int count, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            '$count',
            style: const TextStyle(
              color: navy,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: const TextStyle(
              color: Colors.blueGrey,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _requestCard(Map<String, dynamic> request) {
    final status = (request['status'] ?? 'Pending').toString();
    final color = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8EEF8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.science_outlined, color: navy),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request['lab']?.toString() ?? 'Laboratory',
                      style: const TextStyle(
                        color: navy,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      request['student']?.toString() ?? 'Unknown Student',
                      style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              _statusBadge(status, color),
            ],
          ),
          const Divider(height: 25),
          _detailRow(
            Icons.menu_book_outlined,
            'Course',
            request['course']?.toString() ?? '',
          ),
          const SizedBox(height: 10),
          _detailRow(
            Icons.calendar_month_outlined,
            'Date',
            _formatDate(request['date']?.toString() ?? ''),
          ),
          const SizedBox(height: 10),
          _detailRow(
            Icons.access_time,
            'Time',
            request['timeSlot']?.toString() ?? '',
          ),
          const SizedBox(height: 14),
          const Text(
            'Purpose',
            style: TextStyle(
              color: navy,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            request['purpose']?.toString() ?? '',
            style: const TextStyle(
              color: Colors.blueGrey,
              height: 1.4,
              fontSize: 13,
            ),
          ),
          if (status == 'Pending') ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isUpdating
                        ? null
                        : () => _changeStatus(request, 'Rejected'),
                    icon: const Icon(Icons.close),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isUpdating
                        ? null
                        : () => _changeStatus(request, 'Approved'),
                    icon: const Icon(Icons.check),
                    label: const Text('Approve'),
                    style: FilledButton.styleFrom(
                      backgroundColor: navy,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: Colors.blueGrey),
        const SizedBox(width: 9),
        SizedBox(
          width: 54,
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.blueGrey,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: navy,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _statusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 35, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(Icons.inbox_outlined, color: Colors.blueGrey, size: 42),
          SizedBox(height: 12),
          Text(
            'No requests in this category',
            style: TextStyle(color: navy, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 5),
          Text(
            'New student lab requests will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.blueGrey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
