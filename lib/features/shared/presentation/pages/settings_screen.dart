import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/class_notification_service.dart';
import 'package:consortium/core/services/user_profile_service.dart';
import 'package:consortium/core/app/app_dependencies.dart';
import 'package:consortium/core/widgets/profile_avatar.dart';
import 'package:consortium/core/widgets/popup.dart';

class SettingsScreen extends StatefulWidget {
  final String role;
  final String displayName;
  const SettingsScreen({
    super.key,
    required this.role,
    required this.displayName,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _loading = true;
  bool _enabled = false;
  bool _saving = false;
  int _leadMinutes = 15;
  String _email = '';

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
        _enabled = profile['classNotificationsEnabled'] == true;
        _leadMinutes =
            (profile['classNotificationLeadMinutes'] as num?)?.toInt() ?? 15;
        if (![5, 10, 15, 20, 25, 30].contains(_leadMinutes))
        {
          _leadMinutes = 15;
        }
        _email = (profile['email'] ?? '').toString();
      });
    } catch (error) {
      if (mounted) {
        showPopup(
        context,
        SnackBar(content: Text('Could not load settings: $error')),
        );
      }
    } finally {
      if (mounted)
      {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _saveNotifications({bool? enabled, int? lead}) async {
    final nextEnabled = enabled ?? _enabled;
    final nextLead = lead ?? _leadMinutes;
    setState(() => _saving = true);
    try {
      if (nextEnabled) {
        final permissionGranted =
            await ClassNotificationService.requestPermissions();
        if (!permissionGranted) {
          throw StateError(
          'Notification permission was not granted. Enable notifications in Android or iOS settings.',
          );
        }
      }
      await UserProfileService.saveNotificationPreferences(
        enabled: nextEnabled,
        leadMinutes: nextLead,
      );
      if (!mounted)
      {
        return;
      }
      setState(() {
        _enabled = nextEnabled;
        _leadMinutes = nextLead;
      });
      await ClassNotificationService.syncForCurrentUser();
      if (mounted) {
        showPopup(
        context,
        SnackBar(
        content: Text(
        nextEnabled
        ? 'Class reminders updated.'
        : 'Class reminders disabled.',
        ),
        ),
        );
      }
    } catch (error) {
      if (mounted) {
        showPopup(
        context,
        SnackBar(content: Text('Could not update reminder settings: $error')),
        );
      }
    } finally {
      if (mounted)
      {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: current,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Current password',
                ),
                validator: (v) => v == null || v.isEmpty
                    ? 'Enter your current password.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: next,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New password'),
                validator: (v) => v == null || v.length < 8
                    ? 'Use at least 8 characters.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: confirm,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm new password',
                ),
                validator: (v) =>
                    v != next.text ? 'Passwords do not match.' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
    if (accepted == true && mounted) {
      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user == null || user.email == null) {
          throw StateError('Your session has expired. Sign in again.');
        }
        final credential = EmailAuthProvider.credential(
          email: user.email!,
          password: current.text,
        );
        await user.reauthenticateWithCredential(credential);
        await user.updatePassword(next.text);
        if (mounted) {
          showPopup(
          context,
          const SnackBar(content: Text('Password changed successfully.')),
          );
        }
      } on FirebaseAuthException catch (error) {
        if (mounted) {
          showPopup(
          context,
          SnackBar(
          content: Text(error.message ?? 'Password could not be changed.'),
          ),
          );
        }
      } catch (error) {
        if (mounted) {
          showPopup(
          context,
          SnackBar(content: Text('Could not change password: $error')),
          );
        }
      }
    }
    current.dispose();
    next.dispose();
    confirm.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading)
    {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: navy,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              ProfileAvatar(
                role: widget.role.toLowerCase(),
                radius: 30,
                editable: true,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.displayName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${widget.role} account',
                      style: const TextStyle(color: Color(0xFFDCE5F3)),
                    ),
                    Text(
                      _email,
                      style: const TextStyle(
                        color: Color(0xFFDCE5F3),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Card(
          child: Column(
            children: [
              SwitchListTile.adaptive(
                title: const Text('Class reminders'),
                subtitle: const Text('Notify me before my scheduled classes.'),
                value: _enabled,
                onChanged: _saving
                    ? null
                    : (value) => _saveNotifications(enabled: value),
              ),
              const Divider(height: 1),
              ListTile(
                enabled: _enabled && !_saving,
                title: const Text('Remind me before class'),
                subtitle: const Text('Choose how early the reminder appears.'),
                trailing: DropdownButton<int>(
                  value: _leadMinutes,
                  onChanged: !_enabled || _saving
                      ? null
                      : (value) {
                          if (value != null)
                          {
                            _saveNotifications(lead: value);
                          }
                        },
                  items: [5, 10, 15, 20, 25, 30]
                      .map(
                        (v) =>
                            DropdownMenuItem(value: v, child: Text('$v min')),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: ListTile(
            leading: const Icon(Icons.lock_outline, color: navy),
            title: const Text('Change password'),
            subtitle: const Text('Update your account password.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _changePassword,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Your name and account email are managed by the HOD. You can change your password and notification preferences here.',
          style: TextStyle(color: Colors.blueGrey, fontSize: 12),
        ),
        if (_saving)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }
}
