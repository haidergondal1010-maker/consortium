import 'package:consortium/core/widgets/popup.dart';

import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/user_profile_service.dart';
import 'package:consortium/core/widgets/profile_avatar.dart';

class StudentProfileScreen extends StatefulWidget {
  final String studentName;
  const StudentProfileScreen({super.key, required this.studentName});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.studentName,
  );
  final _roll = TextEditingController();
  final _semester = TextEditingController();
  final _email = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final profile = await UserProfileService.getMyProfile();
      if (!mounted)
      {
        return;
      }
      setState(() {
        _name.text = (profile['name'] ?? widget.studentName).toString();
        _roll.text = (profile['rollNumber'] ?? '').toString();
        _semester.text = (profile['semester'] ?? '').toString();
        _email.text = (profile['email'] ?? '').toString();
        _loading = false;
      });
    } catch (error) {
      if (!mounted)
      {
        return;
      }
      setState(() => _loading = false);
      showPopup(
        context,
        SnackBar(content: Text('Could not load profile: $error')),
      );
    }
  }

  Widget _field(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool readOnly = false,
    bool required = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        readOnly: readOnly,
        validator: (value) =>
            required && (value == null || value.trim().isEmpty)
            ? 'Please enter $label'
            : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: readOnly ? const Color(0xFFF0F2F5) : Colors.white,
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
    return _loading
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: navy,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        const ProfileAvatar(
                          role: 'student',
                          radius: 38,
                          editable: true,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _name.text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text(
                          'Student Account',
                          style: TextStyle(color: Color(0xFFDCE5F3)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _field(
                    'Full name',
                    _name,
                    Icons.person_outline,
                    readOnly: true,
                  ),
                  _field(
                    'Roll number',
                    _roll,
                    Icons.badge_outlined,
                    readOnly: true,
                    required: false,
                  ),
                  _field(
                    'Semester',
                    _semester,
                    Icons.school_outlined,
                    readOnly: true,
                    required: false,
                  ),
                  _field(
                    'Email address',
                    _email,
                    Icons.email_outlined,
                    readOnly: true,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Your name, roll number and semester are managed by the HOD.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.blueGrey, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Your profile details are synchronized with your Consortium account.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.blueGrey, fontSize: 12),
                  ),
                ],
              ),
            ),
          );
  }

  @override
  void dispose() {
    _name.dispose();
    _roll.dispose();
    _semester.dispose();
    _email.dispose();
    super.dispose();
  }
}
