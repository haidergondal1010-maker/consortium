import 'package:consortium/core/widgets/popup.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/class_notification_service.dart';
import 'package:consortium/core/services/back_navigation_service.dart';
import 'package:consortium/features/auth/presentation/pages/student_registration_screen.dart';
import 'package:consortium/features/student/presentation/pages/student_dashboard.dart';
import 'package:consortium/features/teacher/presentation/pages/teacher_dashboard.dart';
import 'package:consortium/features/hod/presentation/pages/hod_dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;
  bool _isLoading = false;

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    showPopup(context, SnackBar(content: Text(message)));
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate() || _isLoading)
    {
      return;
    }
    setState(() => _isLoading = true);

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      final user = credential.user;
      if (user == null) {
        throw StateError('Unable to identify the signed-in user.');
      }

      // Keep the existing Firebase collection name: capital U in `Users`.
      final profileSnapshot = await FirebaseFirestore.instance
          .collection('Users')
          .doc(user.uid)
          .get();

      if (!profileSnapshot.exists) {
        await FirebaseAuth.instance.signOut();
        _showMessage(
          'Your account profile was not found. Please contact the HOD.',
        );
        return;
      }

      final profile = profileSnapshot.data()!;
      if (profile['role'] == 'student' &&
          ['pending', 'unverified'].contains(profile['status'])) {
        await FirebaseAuth.instance.signOut();
        _showMessage(
          'Your registration is awaiting HOD approval. You can sign in after it is approved.',
        );
        return;
      }
      if (profile['role'] == 'student' && profile['status'] == 'rejected') {
        await FirebaseAuth.instance.signOut();
        _showMessage(
          'Your student application was rejected. Contact the HOD for assistance.',
        );
        return;
      }
      if ((profile['status'] ?? 'active') != 'active') {
        await FirebaseAuth.instance.signOut();
        _showMessage(
          'This account is disabled. Contact the HOD to restore access.',
        );
        return;
      }

      final roleValue = profile['role'];
      if (roleValue is! String) {
        await FirebaseAuth.instance.signOut();
        _showMessage('Your account role is not configured.');
        return;
      }

      final name = (profile['name'] ?? user.displayName ?? 'User').toString();
      late final Widget destination;
      switch (roleValue.trim().toLowerCase()) {
        case 'student':
          destination = StudentDashboard(studentName: name);
          break;
        case 'teacher':
          destination = TeacherDashboard(teacherName: name);
          break;
        case 'hod':
          destination = HodDashboardScreen(displayName: name);
          break;
        default:
          await FirebaseAuth.instance.signOut();
          _showMessage(
            'Invalid account role. Please contact the administrator.',
          );
          return;
      }

      if (!mounted)
      {
        return;
      }
      // Already-enabled reminders are recalculated from the latest timetable.
      try {
        await ClassNotificationService.syncForCurrentUser();
      } catch (_) {
        /* Login must remain available if reminders fail. */
      }
      if (!mounted)
      {
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => destination),
      );
    } on FirebaseAuthException catch (error) {
      final message = switch (error.code) {
        'invalid-email' => 'Please enter a valid email address.',
        'invalid-credential' || 'invalid-login-credentials' =>
          'Incorrect email or password. Check your credentials and try again.',
        'wrong-password' => 'The password you entered is incorrect.',
        'user-not-found' => 'No account exists with this email address.',
        'user-disabled' => 'This account has been disabled. Contact the HOD.',
        'too-many-requests' =>
          'Too many failed attempts. Wait a while before trying again.',
        'operation-not-allowed' =>
          'Email/password sign-in is not enabled for this Firebase project.',
        'account-exists-with-different-credential' => 'An account already exists with this email using a different sign-in method.',
        'credential-already-in-use' =>
          'These credentials are already linked to another account.',
        'network-request-failed' =>
          'Unable to reach Firebase. Check your internet connection.',
        'invalid-api-key' =>
          'The app Firebase configuration is invalid. Contact the developer.',
        'app-not-authorized' =>
          'This app is not authorized in the Firebase project.',
        _ => error.message ?? 'Login failed. Please try again.',
      };
      _showMessage(message);
    } on FirebaseException catch (error) {
      await FirebaseAuth.instance.signOut();
      final message = switch (error.code) {
        'permission-denied' =>
          'You do not have permission to access this account. Contact the HOD.',
        'unavailable' => 'The server is temporarily unavailable. Check your connection and try again.',
        'deadline-exceeded' => 'The request timed out. Please try again.',
        'not-found' =>
          'Your account profile could not be found. Contact the HOD.',
        _ => 'Could not load your profile: ${error.message ?? error.code}',
      };
      _showMessage(message);
    } catch (error) {
      _showMessage('Something went wrong: $error');
    } finally {
      if (mounted)
      {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showMessage('Enter your email address first.');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      _showMessage(
        'If an account exists, password reset instructions have been sent.',
      );
    } on FirebaseAuthException catch (error) {
      if (error.code == 'invalid-email') {
        _showMessage('Please enter a valid email address.');
      } else {
        _showMessage(
          'Password reset could not be requested. Please try again.',
        );
      }
    }
  }

  Future<void> _openRegistration() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StudentRegistrationScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop)
        {
          BackNavigationService.sendToBackground();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 20),
                      Align(
                        alignment: Alignment.center,
                        child: Image.asset(
                          'assets/branding/consortium_mark.png',
                          width: 154,
                          height: 154,
                          fit: BoxFit.contain,
                          semanticLabel: 'Consortium academic mark',
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'CONSORTIUM',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.0,
                          color: navy,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Academic Collaboration Platform',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.35,
                          color: Colors.blueGrey,
                        ),
                      ),
                      const SizedBox(height: 34),
                      const Text(
                        'Welcome back',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Sign in with your university account.',
                        style: TextStyle(color: Colors.blueGrey),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Email address',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          hintText: 'Enter your university email',
                          prefixIcon: Icon(Icons.mail_outline),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your email';
                          }
                          if (!value.contains('@') || !value.contains('.')) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Password',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _hidePassword,
                        decoration: InputDecoration(
                          hintText: 'Enter your password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _hidePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () =>
                                setState(() => _hidePassword = !_hidePassword),
                          ),
                        ),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Please enter your password'
                            : null,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _isLoading ? null : _resetPassword,
                          child: const Text('Forgot password?'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: navy,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _isLoading ? null : _signIn,
                          child: _isLoading
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Sign in',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: _isLoading ? null : _openRegistration,
                        icon: const Icon(Icons.person_add_alt_1),
                        label: const Text('Create student account'),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Students can register here. Teacher and HOD accounts are provisioned by an authorized HOD.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.blueGrey),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
