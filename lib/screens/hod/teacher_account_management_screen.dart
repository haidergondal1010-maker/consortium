import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../app_colors.dart';
import '../../services/account_management_service.dart';
import '../../services/user_profile_service.dart';

class TeacherAccountManagementScreen extends StatefulWidget {
  const TeacherAccountManagementScreen({super.key});

  @override
  State<TeacherAccountManagementScreen> createState() =>
      _TeacherAccountManagementScreenState();
}

class _TeacherAccountManagementScreenState
    extends State<TeacherAccountManagementScreen> {
  late Future<List<Map<String, dynamic>>> _teachersFuture;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _teachersFuture = UserProfileService.getTeachers(includeDisabled: true);
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _addTeacher() async {
    final formKey = GlobalKey<FormState>();
    var name = '';
    var email = '';
    var department = '';
    var password = '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Create teacher account'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Full name'),
                    textCapitalization: TextCapitalization.words,
                    maxLength: 100,
                    onSaved: (value) => name = value?.trim() ?? '',
                    validator: (value) => value == null || value.trim().isEmpty ? 'Enter the teacher name.' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Email address'),
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    maxLength: 254,
                    onSaved: (value) => email = value?.trim() ?? '',
                    validator: (value) {
                      final candidate = value?.trim() ?? '';
                      return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(candidate)
                          ? null
                          : 'Enter a valid email address.';
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Department'),
                    textCapitalization: TextCapitalization.words,
                    maxLength: 100,
                    onSaved: (value) => department = value?.trim() ?? '',
                    validator: (value) => value == null || value.trim().isEmpty ? 'Enter the department.' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Temporary password'),
                    obscureText: true,
                    enableSuggestions: false,
                    autocorrect: false,
                    onChanged: (value) => password = value,
                    validator: (value) => (value?.length ?? 0) < 6 ? 'Use at least 6 characters.' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Confirm password'),
                    obscureText: true,
                    enableSuggestions: false,
                    autocorrect: false,
                    validator: (value) => value != password ? 'Passwords do not match.' : null,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'The password is sent directly to Firebase Authentication and is not stored in the teacher profile. Share the temporary password with the teacher privately.',
                    style: TextStyle(fontSize: 12, color: Colors.blueGrey),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                formKey.currentState!.save();
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Create teacher'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _working = true);
    try {
      await AccountManagementService.createTeacher(
        name: name,
        email: email,
        department: department,
        password: password,
      );
      if (mounted) setState(_reload);
      _message('Teacher account created. Share the email and temporary password privately.');
    } on FirebaseAuthException catch (error) {
      final message = switch (error.code) {
        'email-already-in-use' => 'An account already exists for this email address.',
        'invalid-email' => 'The email address is invalid.',
        'weak-password' => 'Choose a stronger password.',
        'operation-not-allowed' => 'Email/password sign-in is not enabled in Firebase Authentication.',
        _ => error.message ?? error.code,
      };
      _message('Could not create teacher: $message');
    } catch (error) {
      _message('Could not create teacher: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _setDisabled(Map<String, dynamic> teacher) async {
    final uid = teacher['uid'].toString();
    final currentlyDisabled = teacher['status'] == 'disabled';
    final nextDisabled = !currentlyDisabled;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(nextDisabled ? 'Disable teacher?' : 'Reactivate teacher?'),
        content: Text(
          nextDisabled
              ? 'This teacher will no longer be able to sign in.'
              : 'This teacher will be able to sign in again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(nextDisabled ? 'Disable' : 'Reactivate'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _working = true);
    try {
      await AccountManagementService.setTeacherDisabled(
        uid: uid,
        disabled: nextDisabled,
      );
      if (mounted) setState(_reload);
      _message(
        nextDisabled
            ? 'Teacher account disabled.'
            : 'Teacher account reactivated.',
      );
    } catch (error) {
      _message('Could not update the teacher account: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightBackground,
      appBar: AppBar(
        title: const Text('Teacher Accounts'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Add teacher',
            onPressed: _working ? null : _addTeacher,
            icon: const Icon(Icons.person_add_alt_1),
          ),
        ],
      ),
      body: _working
          ? const Center(child: CircularProgressIndicator())
          : FutureBuilder<List<Map<String, dynamic>>>(
              future: _teachersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load teacher accounts: ${snapshot.error}',
                      ),
                    ),
                  );
                }
                final teachers = snapshot.data ?? [];
                if (teachers.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.school_outlined,
                            size: 48,
                            color: navy,
                          ),
                          const SizedBox(height: 12),
                          const Text('No teacher accounts yet.'),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _addTeacher,
                            icon: const Icon(Icons.add),
                            label: const Text('Create teacher account'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(_reload),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: teachers.length,
                    itemBuilder: (context, index) {
                      final teacher = teachers[index];
                      final disabled = teacher['status'] == 'disabled';
                      return Card(
                        color: Colors.white,
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFFE8EEF8),
                            child: Icon(
                              Icons.person,
                              color: disabled ? Colors.grey : navy,
                            ),
                          ),
                          title: Text(teacher['name']?.toString() ?? 'Teacher'),
                          subtitle: Text(
                            '${teacher['email'] ?? ''}\n${teacher['department'] ?? ''} • ${disabled ? 'Disabled' : 'Active'}',
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            tooltip: disabled ? 'Reactivate' : 'Disable',
                            onPressed: _working
                                ? null
                                : () => _setDisabled(teacher),
                            icon: Icon(
                              disabled ? Icons.lock_open : Icons.block,
                              color: disabled ? Colors.green : Colors.red,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _working ? null : _addTeacher,
        backgroundColor: navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Teacher'),
      ),
    );
  }
}
