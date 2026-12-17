import 'package:consortium/core/widgets/popup.dart';

import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/app/app_dependencies.dart';
import 'package:consortium/core/widgets/profile_avatar.dart';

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
  final _department = TextEditingController();
  final _email = TextEditingController();
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final profile = (await AppDependencies.getCurrentUserProfile()).toMap();
      if (!mounted)
      {
        return;
      }
      setState(() {
        _name.text = (profile['name'] ?? widget.displayName).toString();
        _department.text = (profile['department'] ?? '').toString();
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving)
    {
      return;
    }
    setState(() => _saving = true);
    try {
      await AppDependencies.updateCurrentUserProfile(department: _department.text);
      if (!mounted)
      {
        return;
      }
      showPopup(
        context,
        const SnackBar(content: Text('Profile saved to the cloud.')),
      );
    } catch (error) {
      if (mounted) {
        showPopup(
          context,
          SnackBar(content: Text('Could not save profile: $error')),
        );
      }
    } finally {
      if (mounted)
      {
        setState(() => _saving = false);
      }
    }
  }

  Widget _field(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool readOnly = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      readOnly: readOnly,
      validator: (value) =>
          value == null || value.trim().isEmpty ? 'Please enter $label' : null,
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
                    _field('Department', _department, Icons.school_outlined),
                    _field(
                      'Email address',
                      _email,
                      Icons.email_outlined,
                      readOnly: true,
                    ),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        style: FilledButton.styleFrom(backgroundColor: navy),
                        icon: const Icon(Icons.save_outlined),
                        label: _saving
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Save Profile'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Your name is managed by the HOD. You can update your department and profile picture here.',
                      textAlign: TextAlign.center,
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
    _name.dispose();
    _department.dispose();
    _email.dispose();
    super.dispose();
  }
}
