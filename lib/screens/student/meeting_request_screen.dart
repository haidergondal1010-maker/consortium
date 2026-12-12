import 'package:material_ui/material_ui.dart';

import '../../app_colors.dart';
import '../../services/user_profile_service.dart';

class MeetingRequestScreen extends StatefulWidget {
  const MeetingRequestScreen({super.key});

  @override
  State<MeetingRequestScreen> createState() => _MeetingRequestScreenState();
}

class _MeetingRequestScreenState extends State<MeetingRequestScreen> {
  DateTime? selectedDate;
  String? selectedTime;
  String? selectedTeacherId;
  String? selectedTeacherName;
  final TextEditingController purposeController = TextEditingController();
  late Future<List<Map<String, dynamic>>> _teachersFuture;

  @override
  void initState() {
    super.initState();
    _teachersFuture = UserProfileService.getTeachers();
  }

  @override
  void dispose() {
    purposeController.dispose();
    super.dispose();
  }

  void _submit() {
    if (selectedTeacherId == null ||
        selectedDate == null ||
        selectedTime == null ||
        purposeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all fields.')),
      );
      return;
    }

    Navigator.pop(context, <String, dynamic>{
      'teacherId': selectedTeacherId,
      'teacher': selectedTeacherName,
      'date': selectedDate,
      'time': selectedTime,
      'purpose': purposeController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Request a Meeting'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Schedule a Meeting',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose an active teacher and your preferred meeting date.',
              style: TextStyle(color: Colors.blueGrey),
            ),
            const SizedBox(height: 28),
            const Text(
              'Select Teacher',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _teachersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) {
                  return Text('Could not load teachers: ${snapshot.error}');
                }
                final teachers = snapshot.data ?? [];
                if (teachers.isEmpty) {
                  return const Text(
                    'No active teacher accounts are available yet. Please contact the HOD.',
                    style: TextStyle(color: Colors.blueGrey),
                  );
                }
                return DropdownButtonFormField<String>(
                  initialValue: selectedTeacherId,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.person_outline),
                    hintText: 'Choose a teacher',
                  ),
                  items: teachers.map((teacher) {
                    return DropdownMenuItem<String>(
                      value: teacher['uid'].toString(),
                      child: Text(teacher['name']?.toString() ?? 'Teacher'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    final selected = teachers.firstWhere(
                      (teacher) => teacher['uid'].toString() == value,
                    );
                    setState(() {
                      selectedTeacherId = value;
                      selectedTeacherName = selected['name']?.toString();
                    });
                  },
                  validator: (value) =>
                      value == null ? 'Choose a teacher.' : null,
                );
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Preferred Date',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: () async {
                final today = DateUtils.dateOnly(DateTime.now());
                final date = await showDatePicker(
                  context: context,
                  initialDate: selectedDate ?? today,
                  firstDate: today,
                  lastDate: today.add(const Duration(days: 90)),
                );
                if (date != null) setState(() => selectedDate = date);
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.calendar_month),
                  suffixIcon: Icon(Icons.arrow_drop_down),
                ),
                child: Text(
                  selectedDate == null
                      ? 'Select meeting date'
                      : '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Available Time Slots',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children:
                  [
                    '09:00 AM',
                    '10:00 AM',
                    '11:00 AM',
                    '12:00 PM',
                    '02:00 PM',
                    '03:00 PM',
                  ].map((time) {
                    final isSelected = selectedTime == time;
                    return ChoiceChip(
                      label: Text(time),
                      selected: isSelected,
                      selectedColor: navy,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : navy,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (selected) =>
                          setState(() => selectedTime = selected ? time : null),
                    );
                  }).toList(),
            ),
            const SizedBox(height: 24),
            const Text(
              'Meeting Purpose',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: purposeController,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'Explain why you want to meet...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Submit Request',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
