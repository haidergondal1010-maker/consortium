import 'package:consortium/core/widgets/popup.dart';

import 'package:material_ui/material_ui.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/timetable_service.dart';
import 'package:consortium/core/services/user_profile_service.dart';
import 'package:consortium/core/services/teacher_availability_service.dart';
import 'package:consortium/core/services/meeting_service.dart';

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

  List<Map<String, dynamic>> _classes = [];
  Map<String, dynamic>? _availability;
  Set<String> _bookedTimes = {};
  bool _loadingSlots = false;

  Future<void> _loadClasses(String? id) async {
    if (id == null)
    {
      return;
    }
    try {
      final results = await Future.wait([
        FirebaseFirestore.instance
            .collection('TimetableEntries')
            .where('teacherId', isEqualTo: id)
            .get(),
        TeacherAvailabilityService.getAvailabilityForTeacher(id),
      ]);
      if (!mounted || id != selectedTeacherId)
      {
        return;
      }
      setState(() {
        _classes = (results[0] as QuerySnapshot<Map<String, dynamic>>).docs
            .map((d) => d.data())
            .toList();
        _availability = results[1] as Map<String, dynamic>?;
        selectedTime = null;
      });
      if (selectedDate != null)
      {
        await _loadBusySlots();
      }
    } catch (error) {
      if (mounted) {
        showPopup(
        context,
        SnackBar(
        content: Text('Could not load teacher availability: $error'),
        ),
        );
      }
    }
  }

  int _slotStart(String slot) {
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(slot);
    if (match == null)
    {
      return -1;
    }
    var hour = int.parse(match.group(1)!);
    if (match.group(3)!.toUpperCase() == 'PM' && hour != 12)
    {
      hour += 12;
    }
    if (match.group(3)!.toUpperCase() == 'AM' && hour == 12)
    {
      hour = 0;
    }
    return hour * 60 + int.parse(match.group(2)!);
  }

  int _timeMinutes(dynamic value) {
    final p = '$value'.split(':');
    if (p.length != 2)
    {
      return -1;
    }
    return (int.tryParse(p[0]) ?? -1) * 60 + (int.tryParse(p[1]) ?? -1);
  }

  bool _insideAvailability(String slot) {
    if (selectedDate == null || _availability == null)
    {
      return false;
    }
    final days =
        (_availability!['days'] as List?)?.map((e) => e.toString()).toList() ??
        [];
    final day = TimetableService.days[selectedDate!.weekday - 1];
    final start = _slotStart(slot);
    final windowStart = (_availability!['startMinutes'] as num?)?.toInt() ?? -1;
    final windowEnd = (_availability!['endMinutes'] as num?)?.toInt() ?? -1;
    return days.any(
          (d) => TimetableService.normalizeDay(d) == day.toLowerCase(),
        ) &&
        start >= windowStart &&
        start + 60 <= windowEnd;
  }

  bool _busy(String slot) {
    if (selectedDate == null)
    {
      return true;
    }
    final start = _slotStart(slot);
    if (start < 0)
    {
      return true;
    }
    final day = TimetableService.days[selectedDate!.weekday - 1].toLowerCase();
    final classConflict = _classes.any(
      (c) =>
          TimetableService.normalizeDay(c['day']) == day &&
          _timeMinutes(c['startTime']) < start + 60 &&
          _timeMinutes(c['endTime']) > start,
    );
    final key =
        '${(start ~/ 60).toString().padLeft(2, '0')}:${(start % 60).toString().padLeft(2, '0')}';
    return classConflict || _bookedTimes.contains(key);
  }

  Future<void> _loadBusySlots() async {
    if (selectedTeacherId == null || selectedDate == null)
    {
      return;
    }
    setState(() => _loadingSlots = true);
    try {
      final teacherId = selectedTeacherId!;
      final date = DateUtils.dateOnly(selectedDate!);
      final busy = await MeetingService.getTeacherBusyTimes(teacherId, date);
      if (!mounted ||
          selectedTeacherId != teacherId ||
          selectedDate == null ||
          !DateUtils.isSameDay(selectedDate, date)) {
        return;
      }
      setState(() {
        _bookedTimes = busy;
        selectedTime = null;
      });
    } catch (error) {
      if (mounted) {
        showPopup(
        context,
        SnackBar(content: Text('Could not check meeting slots: $error')),
        );
      }
    } finally {
      if (mounted)
      {
        setState(() => _loadingSlots = false);
      }
    }
  }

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
    if (_loadingSlots ||
        selectedTeacherId == null ||
        selectedDate == null ||
        selectedTime == null ||
        !_insideAvailability(selectedTime ?? '') ||
        _busy(selectedTime ?? '') ||
        purposeController.text.trim().isEmpty) {
      showPopup(
        context,
        const SnackBar(
          content: Text(
            'Please complete all fields, including the meeting reason.',
          ),
        ),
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
                      _classes = [];
                      _availability = null;
                      _bookedTimes = {};
                      _loadingSlots = false;
                      selectedTime = null;
                    });
                    _loadClasses(value);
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
                if (date != null) {
                  setState(() {
                    selectedDate = date;
                    selectedTime = null;
                    _bookedTimes = {};
                  });
                  await _loadBusySlots();
                }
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
            if (_loadingSlots) const LinearProgressIndicator(),
            if (!_loadingSlots &&
                selectedTeacherId != null &&
                selectedDate != null &&
                _availability == null)
              const Text(
                'This teacher has not configured meeting availability yet.',
                style: TextStyle(color: Colors.blueGrey),
              ),
            if (!_loadingSlots)
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children:
                    [
                          '09:00 AM',
                          '10:00 AM',
                          '11:00 AM',
                          '12:00 PM',
                          '01:00 PM',
                          '02:00 PM',
                          '03:00 PM',
                          '04:00 PM',
                        ]
                        .where(
                          (time) => _insideAvailability(time) && !_busy(time),
                        )
                        .map((time) {
                          final isSelected = selectedTime == time;
                          return ChoiceChip(
                            label: Text(time),
                            selected: isSelected,
                            selectedColor: navy,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : navy,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (selected) => setState(
                              () => selectedTime = selected ? time : null,
                            ),
                          );
                        })
                        .toList(),
              ),
            const SizedBox(height: 24),
            const Text(
              'Meeting Purpose',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: purposeController,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'A meeting reason is required.'
                  : null,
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
                onPressed: _loadingSlots ? null : _submit,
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
