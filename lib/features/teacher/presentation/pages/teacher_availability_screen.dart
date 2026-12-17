import 'package:consortium/core/widgets/popup.dart';

import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/teacher_availability_service.dart';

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
  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadAvailability();
  }

  Future<void> loadAvailability() async {
    try {
      final saved = await TeacherAvailabilityService.getMyAvailability();
      if (!mounted)
      {
        return;
      }
      if (saved != null) {
        final days = saved['days'];
        final start = saved['startMinutes'];
        final end = saved['endMinutes'];
        setState(() {
          if (days is List) {
            selectedDays = days.map((e) => e.toString()).toSet();
          }
          if (start is int) {
            startTime = TimeOfDay(hour: start ~/ 60, minute: start % 60);
          }
          if (end is int) {
            endTime = TimeOfDay(hour: end ~/ 60, minute: end % 60);
          }
        });
      }
    } catch (error) {
      if (mounted) {
        showPopup(
          context,
          SnackBar(content: Text('Could not load availability: $error')),
        );
      }
    } finally {
      if (mounted)
      {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> selectTime(bool isStartTime) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStartTime ? startTime : endTime,
    );
    if (picked != null) {
      setState(() {
        if (isStartTime) {
          startTime = picked;
        } else {
          endTime = picked;
        }
      });
    }
  }

  Future<void> saveAvailability() async {
    if (selectedDays.isEmpty) {
      showPopup(
        context,
        const SnackBar(content: Text('Please select at least one day.')),
      );
      return;
    }
    final startMinutes = startTime.hour * 60 + startTime.minute;
    final endMinutes = endTime.hour * 60 + endTime.minute;
    if (endMinutes <= startMinutes) {
      showPopup(
        context,
        const SnackBar(
          content: Text('Ending time must be after starting time.'),
        ),
      );
      return;
    }

    setState(() => isSaving = true);
    try {
      await TeacherAvailabilityService.saveAvailability(
        days: weekdays.where(selectedDays.contains).toList(),
        startMinutes: startMinutes,
        endMinutes: endMinutes,
      );
      if (!mounted)
      {
        return;
      }
      showPopup(
        context,
        const SnackBar(
          content: Text(
            'Availability saved to the cloud. You can return to the dashboard when ready.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        showPopup(
          context,
          SnackBar(content: Text('Could not save availability: $error')),
        );
      }
    } finally {
      if (mounted)
      {
        setState(() => isSaving = false);
      }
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
                  ...weekdays.map(
                    (day) => CheckboxListTile(
                      title: Text(day),
                      value: selectedDays.contains(day),
                      activeColor: navy,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: (value) => setState(() {
                        if (value == true) {
                          selectedDays.add(day);
                        } else {
                          selectedDays.remove(day);
                        }
                      }),
                    ),
                  ),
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
                      onPressed: isSaving ? null : saveAvailability,
                      icon: const Icon(Icons.save),
                      label: isSaving
                          ? const Text('Saving...')
                          : const Text('Save Availability'),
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
