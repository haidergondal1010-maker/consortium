import 'package:material_ui/material_ui.dart';

import '../../app_colors.dart';

class MeetingRequestScreen extends StatefulWidget {
  const MeetingRequestScreen({super.key});

  @override
  State<MeetingRequestScreen> createState() => _MeetingRequestScreenState();
}

class _MeetingRequestScreenState extends State<MeetingRequestScreen> {
  DateTime? selectedDate;
  String? selectedTime;
  String? selectedTeacher;
  final TextEditingController purposeController = TextEditingController();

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
              'Choose a teacher and your preferred meeting date.',
              style: TextStyle(color: Colors.blueGrey),
            ),

            const SizedBox(height: 28),

            const Text(
              'Select Teacher',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),

            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.person_outline),
                hintText: 'Choose a teacher',
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Dr. Sarah Ahmed',
                  child: Text('Dr. Sarah Ahmed'),
                ),
                DropdownMenuItem(
                  value: 'Mr. Ali Khan',
                  child: Text('Mr. Ali Khan'),
                ),
                DropdownMenuItem(
                  value: 'Ms. Ayesha Malik',
                  child: Text('Ms. Ayesha Malik'),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  selectedTeacher = value;
                });
              },
            ),

            const SizedBox(height: 24),

            const Text(
              'Preferred Date',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),

            TextFormField(
              readOnly: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.calendar_month),
                hintText: 'Select meeting date',
              ),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 90)),
                );

                if (date != null) {
                  setState(() {
                    selectedDate = date;
                  });
                }
              },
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
                      onSelected: (selected) {
                        setState(() {
                          selectedTime = selected ? time : null;
                        });
                      },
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
                onPressed: () {
                  if (selectedTeacher == null ||
                      selectedDate == null ||
                      selectedTime == null ||
                      purposeController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please complete all fields.'),
                      ),
                    );
                    return;
                  }

                  Navigator.pop(context, {
                    'teacher': selectedTeacher,
                    'date': selectedDate,
                    'time': selectedTime,
                    'purpose': purposeController.text.trim(),
                  });
                },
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
