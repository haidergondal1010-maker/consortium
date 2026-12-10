import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app_colors.dart';
import '../../widgets/profile_avatar.dart';

class UserProfileScreen extends StatefulWidget {
  final String role;
  final String displayName;
  const UserProfileScreen({
    super.key,
    required this.role,
    required this.displayName,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.displayName);
  final _department = TextEditingController(text: 'Computer Science');
  final _email = TextEditingController();
  bool _loading = true;
  String get _prefix => 'consortium_profile_${widget.role.toLowerCase()}_';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _name.text = prefs.getString('${_prefix}name') ?? widget.displayName;
      _department.text =
          prefs.getString('${_prefix}department') ?? 'Computer Science';
      _email.text = prefs.getString('${_prefix}email') ?? '';
      _loading = false;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${_prefix}name', _name.text.trim());
    await prefs.setString('${_prefix}department', _department.text.trim());
    await prefs.setString('${_prefix}email', _email.text.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile details saved on this device.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                key: _formKey,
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
                          ProfileAvatar(
                            role: widget.role,
                            radius: 44,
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
                          Text(
                            '${widget.role} Account',
                            style: const TextStyle(color: Color(0xFFDCE5F3)),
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
                    _field('Department', _department, Icons.school_outlined),
                    _field(
                      'Email address',
                      _email,
                      Icons.email_outlined,
                      email: true,
                    ),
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
                    const SizedBox(height: 14),
                    const Text(
                      'Profile information and pictures are currently stored on this device. Firebase synchronization will be added in the database phase.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.blueGrey, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool email = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      keyboardType: email ? TextInputType.emailAddress : TextInputType.text,
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter $label';
        }
        if (email && (!value.contains('@') || !value.contains('.'))) {
          return 'Enter a valid email';
        }
        return null;
      },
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
    _department.dispose();
    _email.dispose();
    super.dispose();
  }
}
