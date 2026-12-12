import 'package:material_ui/material_ui.dart';

import '../../app_colors.dart';
import '../../services/feedback_service.dart';
import '../../services/user_profile_service.dart';

class CourseFeedbackScreen extends StatefulWidget {
  final String studentName;
  const CourseFeedbackScreen({super.key, required this.studentName});

  @override
  State<CourseFeedbackScreen> createState() => _CourseFeedbackScreenState();
}

class _CourseFeedbackScreenState extends State<CourseFeedbackScreen> {
  final _form = GlobalKey<FormState>();
  final _course = TextEditingController();
  final _comments = TextEditingController();
  late Future<List<Map<String, dynamic>>> _teachersFuture;
  String? _teacherId;
  String? _teacherName;
  int _rating = 5;
  bool _anonymous = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _teachersFuture = UserProfileService.getTeachers();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate() || _teacherId == null || _saving)
      return;
    setState(() => _saving = true);
    try {
      await FeedbackService.addFeedback({
        'anonymous': _anonymous,
        'teacherId': _teacherId,
        'teacher': _teacherName,
        'course': _course.text.trim(),
        'rating': _rating,
        'comments': _comments.text.trim(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thank you! Your feedback has been submitted.'),
        ),
      );
      _course.clear();
      _comments.clear();
      setState(() {
        _rating = 5;
        _anonymous = false;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not submit feedback: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _input(
    String label,
    TextEditingController controller, {
    int? maxLength,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLength: maxLength,
        validator: (value) => value == null || value.trim().isEmpty
            ? 'Please enter $label'
            : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.edit_note),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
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
          key: _form,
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
              _input('Course / Subject', _course, maxLength: 120),
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Instructor',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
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
                      prefixIcon: Icon(Icons.person_outline),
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
                    onChanged: (value) {
                      final teacher = teachers.firstWhere(
                        (item) => item['uid'].toString() == value,
                      );
                      setState(() {
                        _teacherId = value;
                        _teacherName = teacher['name']?.toString();
                      });
                    },
                    validator: (value) =>
                        value == null ? 'Select an instructor.' : null,
                  );
                },
              ),
              const SizedBox(height: 18),
              const Text(
                'Overall rating',
                style: TextStyle(color: navy, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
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
                decoration: InputDecoration(
                  labelText: 'Comments (optional)',
                  alignLabelWithHint: true,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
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
              const SizedBox(height: 12),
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
                'Anonymous mode hides your displayed name from the teacher. Authorized administrators can still identify submissions for moderation.',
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
    _course.dispose();
    _comments.dispose();
    super.dispose();
  }
}
