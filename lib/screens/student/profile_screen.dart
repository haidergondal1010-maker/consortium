import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app_colors.dart';
import '../../widgets/profile_avatar.dart';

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
  final _roll = TextEditingController(text: 'UOC-CS-F2024-005');
  final _department = TextEditingController(text: 'Computer Science');
  final _email = TextEditingController(text: 'student@university.edu');
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _name.text = p.getString('profile_student_name') ?? widget.studentName;
      _roll.text = p.getString('profile_roll') ?? _roll.text;
      _department.text = p.getString('profile_department') ?? _department.text;
      _email.text = p.getString('profile_email') ?? _email.text;
      _loading = false;
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final p = await SharedPreferences.getInstance();
    await p.setString('profile_student_name', _name.text.trim());
    await p.setString('profile_roll', _roll.text.trim());
    await p.setString('profile_department', _department.text.trim());
    await p.setString('profile_email', _email.text.trim());
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved on this device.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: lightBackground,
    appBar: AppBar(
      title: const Text('My Profile'),
      backgroundColor: navy,
      foregroundColor: Colors.white,
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _form,
              child: Column(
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
                        const SizedBox(height: 8),
                        const Text(
                          'Tap the camera icon to change your picture',
                          style: TextStyle(
                            color: Color(0xFFDCE5F3),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _field('Full name', _name, Icons.person_outline),
                  _field('Roll number', _roll, Icons.badge_outlined),
                  _field('Department', _department, Icons.school_outlined),
                  _field('Email address', _email, Icons.email_outlined),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: _save,
                      style: FilledButton.styleFrom(backgroundColor: navy),
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save Profile'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'This is a local prototype profile. Changes are saved on this device and are not synced to a university account.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.blueGrey, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
  );
  Widget _field(String label, TextEditingController c, IconData icon) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: c,
          validator: (v) =>
              v == null || v.trim().isEmpty ? 'Please enter $label' : null,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      );
  @override
  void dispose() {
    _name.dispose();
    _roll.dispose();
    _department.dispose();
    _email.dispose();
    super.dispose();
  }
}
