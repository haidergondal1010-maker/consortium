import 'package:consortium/core/widgets/popup.dart';
import 'package:consortium/core/services/timetable_service.dart';

import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/course_service.dart';
import 'package:consortium/core/services/feedback_service.dart';
import 'package:consortium/core/services/user_profile_service.dart';

class CourseFeedbackScreen extends StatefulWidget {
  final String studentName;

  const CourseFeedbackScreen({super.key, required this.studentName});

  @override
  State<CourseFeedbackScreen> createState() => _CourseFeedbackScreenState();
}

class _CourseFeedbackScreenState extends State<CourseFeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _comments = TextEditingController();
  late Future<List<Map<String, dynamic>>> _teachersFuture;
  Future<List<Map<String, dynamic>>>? _coursesFuture;
  String? _teacherId;
  String? _teacherName;
  String? _courseId;
  String? _courseLabel;
  int _rating = 5;
  bool _anonymous = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _teachersFuture = _myTeachers();
  }

  List<Map<String, dynamic>> _classes = [];

  Future<List<Map<String, dynamic>>> _myTeachers() async {
    _classes = await TimetableService.forCurrentUser();
    final ids = _classes.map((e) => e['teacherId']).toSet();
    return (await UserProfileService.getTeachers())
        .where((t) => ids.contains(t['uid']))
        .toList();
  }

  void _selectTeacher(String? id, List<Map<String, dynamic>> teachers) {
    if (id == null)
    {
      return;
    }
    final teacher = teachers.firstWhere((item) => item['uid'].toString() == id);
    setState(() {
      _teacherId = id;
      _teacherName = teacher['name']?.toString();
      _courseId = null;
      _courseLabel = null;
      _coursesFuture = CourseService.forTeacher(id).then(
        (list) => list
            .where(
              (c) => _classes.any(
                (e) =>
                    e['teacherId'] == id &&
                    '${e['courseCode']}'.toLowerCase() ==
                        '${c['code']}'.toLowerCase(),
              ),
            )
            .toList(),
      );
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() ||
        _teacherId == null ||
        _courseId == null ||
        _saving) {
      return;
    }
    setState(() => _saving = true);
    try {
      await FeedbackService.addFeedback({
        'anonymous': _anonymous,
        'teacherId': _teacherId,
        'teacher': _teacherName,
        'course': _courseLabel,
        'courseId': _courseId,
        'rating': _rating,
        'comments': _comments.text.trim(),
      });
      if (!mounted)
      {
        return;
      }
      showPopup(
        context,
        const SnackBar(
          content: Text('Thank you! Your feedback has been submitted.'),
        ),
      );
      _comments.clear();
      setState(() {
        _rating = 5;
        _anonymous = false;
      });
    } catch (error) {
      if (mounted) {
        showPopup(
          context,
          SnackBar(content: Text('Could not submit feedback: $error')),
        );
      }
    } finally {
      if (mounted)
      {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightBackground,
      appBar: AppBar(
        title: const Text('Course & Teacher Feedback'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Share your experience',
                style: TextStyle(
                  color: navy,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Your feedback helps the department improve teaching and courses.',
                style: TextStyle(color: Colors.blueGrey),
              ),
              const SizedBox(height: 22),
              const Text(
                'Instructor',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _teachersFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LinearProgressIndicator();
                  }
                  final teachers = snapshot.data ?? [];
                  if (teachers.isEmpty) {
                    return const Text(
                      'No active teacher accounts are available.',
                    );
                  }
                  return DropdownButtonFormField<String>(
                    initialValue: _teacherId,
                    decoration: const InputDecoration(
                      hintText: 'Select instructor',
                    ),
                    items: teachers
                        .map(
                          (teacher) => DropdownMenuItem<String>(
                            value: teacher['uid'].toString(),
                            child: Text(
                              teacher['name']?.toString() ?? 'Teacher',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => _selectTeacher(value, teachers),
                    validator: (value) =>
                        value == null ? 'Select an instructor.' : null,
                  );
                },
              ),
              const SizedBox(height: 18),
              const Text(
                'Course',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (_teacherId == null)
                const Text('Select an instructor to see their courses.')
              else
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: _coursesFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const LinearProgressIndicator();
                    }
                    final courses = snapshot.data ?? [];
                    if (courses.isEmpty) {
                      return const Text(
                        'This teacher has no active courses assigned.',
                      );
                    }
                    return DropdownButtonFormField<String>(
                      key: ValueKey(_teacherId),
                      initialValue: _courseId,
                      decoration: const InputDecoration(
                        hintText: 'Select course',
                      ),
                      items: courses
                          .map(
                            (course) => DropdownMenuItem<String>(
                              value: course['id'].toString(),
                              child: Text(
                                '${course['code']} — ${course['title']}',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null)
                        {
                          return;
                        }
                        final course = courses.firstWhere(
                          (item) => item['id'].toString() == value,
                        );
                        setState(() {
                          _courseId = value;
                          _courseLabel =
                              '${course['code']} — ${course['title']}';
                        });
                      },
                      validator: (value) =>
                          value == null ? 'Select a course.' : null,
                    );
                  },
                ),
              const SizedBox(height: 18),
              const Text(
                'Overall rating',
                style: TextStyle(color: navy, fontWeight: FontWeight.w600),
              ),
              Row(
                children: List.generate(
                  5,
                  (index) => IconButton(
                    onPressed: () => setState(() => _rating = index + 1),
                    icon: Icon(
                      index < _rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 32,
                    ),
                  ),
                ),
              ),
              Text(
                '$_rating out of 5',
                style: const TextStyle(color: Colors.blueGrey),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _comments,
                maxLines: 4,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Comments (optional)',
                  alignLabelWithHint: true,
                ),
              ),
              CheckboxListTile(
                value: _anonymous,
                onChanged: (value) =>
                    setState(() => _anonymous = value ?? false),
                contentPadding: EdgeInsets.zero,
                title: const Text('Submit anonymously'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _saving ? null : _submit,
                  style: FilledButton.styleFrom(backgroundColor: navy),
                  child: _saving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Submit Feedback'),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Anonymous mode hides your displayed name from the teacher. Authorized administrators can still identify submissions.',
                style: TextStyle(color: Colors.blueGrey, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _comments.dispose();
    super.dispose();
  }
}
