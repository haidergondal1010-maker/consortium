import 'package:consortium/core/widgets/popup.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/auth_service.dart';

class StudentRegistrationScreen extends StatefulWidget {
  const StudentRegistrationScreen({super.key});

  @override
  State<StudentRegistrationScreen> createState() =>
      _StudentRegistrationScreenState();
}

class _StudentRegistrationScreenState extends State<StudentRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  String? _semester = '1st';
  final _rollNumber = TextEditingController();
  final _session = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _saving = false;

  void _message(String message) {
    if (!mounted)
    {
      return;
    }
    showPopup(context, SnackBar(content: Text(message)));
  }

  Future<void> _register() async {
    if (_saving || !_formKey.currentState!.validate())
    {
      return;
    }
    setState(() => _saving = true);

    try {
      await AuthService.registerStudent(
        name: _name.text,
        email: _email.text,
        password: _password.text,
        semester: _semester!,
        rollNumber: _rollNumber.text,
        session: _session.text,
      );
      if (!mounted)
      {
        return;
      }
      await showPopup(
        context,
        const SnackBar(
          content: Text(
            'Registration submitted. Your account is pending HOD approval. You can sign in once approved.',
          ),
          duration: Duration(seconds: 5),
        ),
      );
      if (mounted)
      {
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (error) {
      final message = switch (error.code) {
        'email-already-in-use' => 'An account already exists for this email.',
        'invalid-email' => 'Please enter a valid email address.',
        'weak-password' => 'Choose a stronger password.',
        'operation-not-allowed' => 'Email/password registration is disabled.',
        'network-request-failed' =>
          'Check your internet connection and try again.',
        _ => error.message ?? 'Registration failed. Please try again.',
      };
      _message(message);
    } on FirebaseException catch (error) {
      final message = switch (error.code) {
        'permission-denied' || 'already-exists' => 'This roll number may already be registered, or the registration was blocked by Firebase security rules. Check the roll number or contact the HOD.',
        'unavailable' || 'network-request-failed' => 'Firebase is unavailable. Check your internet connection and try again.',
        'resource-exhausted' =>
          'The service is temporarily busy. Try again later.',
        _ => 'Could not save your registration: ${error.message ?? error.code}',
      };
      _message(message);
    } catch (error) {
      _message('Could not create the student profile: $error');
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
        title: const Text('Student Registration'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Create your student account',
                      style: TextStyle(
                        color: navy,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Register with your university details. Your account will become available after the HOD approves your application.',
                      style: TextStyle(color: Colors.blueGrey, height: 1.4),
                    ),
                    const SizedBox(height: 24),
                    _field(
                      _name,
                      'Full name',
                      Icons.person_outline,
                      maxLength: 100,
                    ),
                    _field(
                      _email,
                      'University email',
                      Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      maxLength: 254,
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: _semester,
                      decoration: const InputDecoration(labelText: 'Semester'),
                      items:
                          const [
                                '1st',
                                '2nd',
                                '3rd',
                                '4th',
                                '5th',
                                '6th',
                                '7th',
                                '8th',
                              ]
                              .map(
                                (v) =>
                                    DropdownMenuItem(value: v, child: Text(v)),
                              )
                              .toList(),
                      onChanged: (v) => setState(() => _semester = v),
                      validator: (v) =>
                          v == null ? 'Select your semester.' : null,
                    ),
                    const SizedBox(height: 16),
                    _field(
                      _session,
                      'Academic session (optional, e.g. 2024-2028)',
                      Icons.groups_outlined,
                      maxLength: 40,
                      required: false,
                    ),
                    _field(
                      _rollNumber,
                      'Roll number',
                      Icons.badge_outlined,
                      maxLength: 40,
                      isRollNumber: true,
                    ),
                    TextFormField(
                      controller: _password,
                      obscureText: _hidePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _hidePassword = !_hidePassword),
                          icon: Icon(
                            _hidePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.length < 8) {
                          return 'Use at least 8 characters.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _confirmPassword,
                      obscureText: _hideConfirmPassword,
                      decoration: InputDecoration(
                        labelText: 'Confirm password',
                        prefixIcon: const Icon(Icons.lock_reset_outlined),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _hideConfirmPassword = !_hideConfirmPassword,
                          ),
                          icon: Icon(
                            _hideConfirmPassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) => value != _password.text
                          ? 'Passwords do not match.'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: _saving ? null : _register,
                        style: FilledButton.styleFrom(backgroundColor: navy),
                        child: _saving
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Create Student Account'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool required = true,
    int? maxLength,
    bool isRollNumber = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLength: maxLength,
        textCapitalization: keyboardType == TextInputType.text
            ? TextCapitalization.words
            : TextCapitalization.none,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        validator: (value) {
          if (required && (value == null || value.trim().isEmpty)) {
            return 'Please enter $label.';
          }
          if (keyboardType == TextInputType.emailAddress &&
              value != null &&
              (!value.contains('@') || !value.contains('.'))) {
            return 'Enter a valid email address.';
          }
          if (isRollNumber &&
              value != null &&
              !RegExp(r'^[A-Za-z0-9_-]{1,40}$').hasMatch(value.trim())) {
            return 'Use only letters, numbers, hyphens, or underscores.';
          }
          return null;
        },
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _rollNumber.dispose();
    _session.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }
}
