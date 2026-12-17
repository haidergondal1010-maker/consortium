import 'package:consortium/core/widgets/popup.dart';

import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/lab_request_service.dart';

class LabRequestsScreen extends StatefulWidget {
  final String studentName;

  const LabRequestsScreen({super.key, required this.studentName});

  @override
  State<LabRequestsScreen> createState() => _LabRequestsScreenState();
}

class _LabRequestsScreenState extends State<LabRequestsScreen> {
  static const List<String> _labs = [
    'Computer Lab 1',
    'Computer Lab 2',
    'Electronics Lab',
    'Physics Lab',
    'Chemistry Lab',
  ];

  static const List<String> _timeSlots = [
    '09:00 AM - 11:00 AM',
    '11:00 AM - 01:00 PM',
    '01:00 PM - 03:00 PM',
    '03:00 PM - 05:00 PM',
  ];

  final _formKey = GlobalKey<FormState>();
  final _courseController = TextEditingController();
  final _purposeController = TextEditingController();

  String? _selectedLab;
  String? _selectedTimeSlot;
  DateTime? _selectedDate;
  bool _isSaving = false;
  late Future<List<Map<String, dynamic>>> _requestsFuture;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  @override
  void dispose() {
    _courseController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  void _loadRequests() {
    _requestsFuture = LabRequestService.getRequests();
  }

  Future<void> _chooseDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
      helpText: 'Select preferred lab date',
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate())
    {
      return;
    }

    if (_selectedDate == null || _selectedTimeSlot == null) {
      _showMessage('Please select a date and time slot.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      await LabRequestService.addRequest({
        'student': widget.studentName,
        'lab': _selectedLab,
        'date': _selectedDate,
        'timeSlot': _selectedTimeSlot,
        'course': _courseController.text.trim(),
        'purpose': _purposeController.text.trim(),
      });

      if (!mounted)
      {
        return;
      }

      setState(() {
        _selectedLab = null;
        _selectedDate = null;
        _selectedTimeSlot = null;
        _courseController.clear();
        _purposeController.clear();
        _loadRequests();
      });
      _showMessage('Lab request submitted successfully.');
    } catch (_) {
      if (mounted) {
        _showMessage('Could not save your request. Please try again.');
      }
    } finally {
      if (mounted)
      {
        setState(() => _isSaving = false);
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
        title: const Text('Lab Allocation'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async => setState(_loadRequests),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Request a Laboratory',
              style: TextStyle(
                color: navy,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Submit your preferred lab, date, and session. Your request will remain pending until the HOD reviews it.',
              style: TextStyle(color: Colors.blueGrey, height: 1.4),
            ),
            const SizedBox(height: 22),
            _buildRequestForm(),
            const SizedBox(height: 30),
            const Text(
              'My Lab Requests',
              style: TextStyle(
                color: navy,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildRequestsList(),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestForm() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Laboratory',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _selectedLab,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.science_outlined),
                hintText: 'Choose a laboratory',
              ),
              items: _labs
                  .map((lab) => DropdownMenuItem(value: lab, child: Text(lab)))
                  .toList(),
              onChanged: (value) => setState(() => _selectedLab = value),
              validator: (value) =>
                  value == null ? 'Please select a lab.' : null,
            ),
            const SizedBox(height: 18),
            const Text(
              'Course / Subject',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _courseController,
              maxLength: 120,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.menu_book_outlined),
                hintText: 'e.g. Database Systems',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter the course or subject.'
                  : null,
            ),
            const SizedBox(height: 18),
            const Text(
              'Preferred Date',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _chooseDate,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.calendar_month_outlined),
                  suffixIcon: Icon(Icons.arrow_drop_down),
                ),
                child: Text(
                  _selectedDate == null
                      ? 'Select a date'
                      : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                  style: TextStyle(
                    color: _selectedDate == null ? Colors.blueGrey : navy,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Preferred Time Slot',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _timeSlots.map((slot) {
                final selected = _selectedTimeSlot == slot;
                return ChoiceChip(
                  label: Text(slot),
                  selected: selected,
                  selectedColor: navy,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : navy,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _selectedTimeSlot = slot),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            const Text(
              'Purpose of Request',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _purposeController,
              maxLines: 4,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Explain what you need the lab for...',
                alignLabelWithHint: true,
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Please explain the purpose of your request.'
                  : null,
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: _isSaving ? null : _submitRequest,
                style: FilledButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(_isSaving ? 'Submitting...' : 'Submit Lab Request'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestsList() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _requestsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return const Text(
            'Could not load lab requests. Pull down to refresh.',
          );
        }

        final requests = snapshot.data ?? [];
        if (requests.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              children: [
                Icon(Icons.science_outlined, size: 34, color: Colors.blueGrey),
                SizedBox(height: 8),
                Text(
                  'No lab requests yet',
                  style: TextStyle(fontWeight: FontWeight.w600, color: navy),
                ),
                SizedBox(height: 4),
                Text(
                  'Your submitted requests will appear here.',
                  style: TextStyle(color: Colors.blueGrey),
                ),
              ],
            ),
          );
        }

        return Column(children: requests.map(_requestCard).toList());
      },
    );
  }

  Widget _requestCard(Map<String, dynamic> request) {
    final status = (request['status'] ?? 'Pending').toString();
    final color = _statusColor(status);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFE8EEF8),
                child: Icon(Icons.science_outlined, color: navy),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request['lab']?.toString() ?? 'Laboratory',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      request['course']?.toString() ?? '',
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
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          _detailRow(
            Icons.calendar_today_outlined,
            _formatDate(request['date']?.toString() ?? ''),
          ),
          const SizedBox(height: 8),
          _detailRow(
            Icons.access_time_rounded,
            request['timeSlot']?.toString() ?? '',
          ),
          const SizedBox(height: 8),
          _detailRow(Icons.notes_rounded, request['purpose']?.toString() ?? ''),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.blueGrey),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 13, color: Colors.blueGrey),
          ),
        ),
      ],
    );
  }
}
