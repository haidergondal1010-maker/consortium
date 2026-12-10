import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app_colors.dart';

class TeacherAvailabilityScreen extends StatefulWidget {
  const TeacherAvailabilityScreen({super.key});

  @override
  State<TeacherAvailabilityScreen> createState() =>
      _TeacherAvailabilityScreenState();
}

class _TeacherAvailabilityScreenState extends State<TeacherAvailabilityScreen> {
  final List<String> weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  Set<String> selectedDays = {
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  };

  TimeOfDay startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay endTime = const TimeOfDay(hour: 15, minute: 0);

  SharedPreferences? preferences;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadAvailability();
  }

  Future<void> loadAvailability() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final savedDays = prefs.getStringList('teacher_available_days');
      final savedStart = prefs.getInt('teacher_start_time');
      final savedEnd = prefs.getInt('teacher_end_time');

      if (!mounted) return;

      setState(() {
        preferences = prefs;

        if (savedDays != null) {
          selectedDays = savedDays.toSet();
        }

        if (savedStart != null) {
          startTime = TimeOfDay(
            hour: savedStart ~/ 60,
            minute: savedStart % 60,
          );
        }

        if (savedEnd != null) {
          endTime = TimeOfDay(hour: savedEnd ~/ 60, minute: savedEnd % 60);
        }

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load availability: $e')),
      );
    }
  }

  Future<void> selectTime(bool isStartTime) async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: isStartTime ? startTime : endTime,
    );

    if (pickedTime != null) {
      setState(() {
        if (isStartTime) {
          startTime = pickedTime;
        } else {
          endTime = pickedTime;
        }
      });
    }
  }

  Future<void> saveAvailability() async {
    if (preferences == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Storage is not ready. Please try again.'),
        ),
      );
      return;
    }

    if (selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one day.')),
      );
      return;
    }

    final startMinutes = startTime.hour * 60 + startTime.minute;
    final endMinutes = endTime.hour * 60 + endTime.minute;

    if (endMinutes <= startMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ending time must be after starting time.'),
        ),
      );
      return;
    }

    try {
      await preferences!.setStringList(
        'teacher_available_days',
        weekdays.where((day) => selectedDays.contains(day)).toList(),
      );

      await preferences!.setInt('teacher_start_time', startMinutes);

      await preferences!.setInt('teacher_end_time', endMinutes);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Availability saved successfully!')),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save availability: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Availability'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Manage Your Schedule',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Choose the days and hours when students can request meetings with you.',
                    style: TextStyle(color: Colors.blueGrey, fontSize: 14),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Available Days',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 14),

                  ...weekdays.map((day) {
                    return CheckboxListTile(
                      title: Text(day),
                      value: selectedDays.contains(day),
                      activeColor: navy,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            selectedDays.add(day);
                          } else {
                            selectedDays.remove(day);
                          }
                        });
                      },
                    );
                  }),

                  const SizedBox(height: 24),
                  const Text(
                    'Meeting Hours',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 14),

                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.access_time, color: navy),
                    title: const Text('Starting Time'),
                    subtitle: Text(startTime.format(context)),
                    trailing: const Icon(Icons.edit, color: navy),
                    onTap: () => selectTime(true),
                  ),

                  const Divider(),

                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.access_time_filled, color: navy),
                    title: const Text('Ending Time'),
                    subtitle: Text(endTime.format(context)),
                    trailing: const Icon(Icons.edit, color: navy),
                    onTap: () => selectTime(false),
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: saveAvailability,
                      icon: const Icon(Icons.save),
                      label: const Text('Save Availability'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: navy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
