import 'package:consortium/core/widgets/popup.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/user_profile_service.dart';

class _EditStudentApplicationDialog extends StatefulWidget {
  const _EditStudentApplicationDialog({
    required this.initialName,
    required this.initialSemester,
    required this.initialSession,
    required this.initialRollNumber,
  });

  final String initialName;
  final String initialSemester;
  final String initialSession;
  final String initialRollNumber;

  @override
  State<_EditStudentApplicationDialog> createState() =>
      _EditStudentApplicationDialogState();
}

class _EditStudentApplicationDialogState
    extends State<_EditStudentApplicationDialog> {
  static const _semesters = <String>[
    '1st',
    '2nd',
    '3rd',
    '4th',
    '5th',
    '6th',
    '7th',
    '8th',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _sessionController;
  late final TextEditingController _rollController;
  late String _semester;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _sessionController = TextEditingController(text: widget.initialSession);
    _rollController = TextEditingController(text: widget.initialRollNumber);
    _semester = _semesters.contains(widget.initialSemester)
        ? widget.initialSemester
        : '1st';
  }

  @override
  void dispose() {
    // The dialog owns these controllers. They remain alive until Flutter has
    // removed the TextFormFields from the widget tree.
    _nameController.dispose();
    _sessionController.dispose();
    _rollController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate())
    {
      return;
    }
    Navigator.of(context).pop(<String, String>{
      'name': _nameController.text.trim(),
      'semester': _semester,
      'session': _sessionController.text.trim(),
      'rollNumber': _rollController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      title: const Text('Edit student application'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                scrollPadding: const EdgeInsets.only(bottom: 140),
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Student name'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Name is required.'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _semester,
                decoration: const InputDecoration(labelText: 'Semester'),
                items: _semesters
                    .map(
                      (value) => DropdownMenuItem<String>(
                        value: value,
                        child: Text('$value semester'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null)
                  {
                    setState(() => _semester = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _sessionController,
                scrollPadding: const EdgeInsets.only(bottom: 140),
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Academic session (optional)',
                  hintText: 'e.g. 2024-2028',
                ),
                maxLength: 40,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _rollController,
                textCapitalization: TextCapitalization.characters,
                scrollPadding: const EdgeInsets.only(bottom: 140),
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                maxLength: 40,
                decoration: const InputDecoration(labelText: 'Roll number'),
                validator: (value) =>
                    value == null ||
                        !RegExp(r'^[A-Za-z0-9_-]{1,40}$').hasMatch(value.trim())
                    ? 'Enter a valid roll number.'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save changes')),
      ],
    );
  }
}

class StudentApplicationsScreen extends StatefulWidget {
  const StudentApplicationsScreen({super.key});

  @override
  State<StudentApplicationsScreen> createState() =>
      _StudentApplicationsScreenState();
}

class _StudentApplicationsScreenState extends State<StudentApplicationsScreen> {
  static const _filters = <String>[
    'All',
    'Pending',
    'Active',
    'Rejected',
    'Disabled',
  ];

  final _searchController = TextEditingController();
  String _selectedFilter = 'All';
  bool _busy = false;

  void _message(String value) {
    if (!mounted)
    {
      return;
    }
    showPopup(context, SnackBar(content: Text(value)));
  }

  String _statusOf(Map<String, dynamic> student) {
    final value = (student['status'] ?? 'unknown').toString().toLowerCase();
    switch (value) {
      case 'pending':
      case 'unverified': // Legacy registrations from the previous verification flow.
        return 'Pending';
      case 'active':
        return 'Active';
      case 'rejected':
        return 'Rejected';
      case 'disabled':
        return 'Disabled';
      default:
        return value.isEmpty
            ? 'Unknown'
            : value[0].toUpperCase() + value.substring(1);
    }
  }

  Future<void> _review(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
    bool approve,
  ) async {
    final student = document.data();
    final name = (student['name'] ?? 'Student').toString();
    final rollNumber = (student['rollNumber'] ?? 'No roll number').toString();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(approve ? 'Approve student?' : 'Reject application?'),
        content: Text('$name\n$rollNumber'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: approve
                ? null
                : FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            child: Text(approve ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted)
    {
      return;
    }

    setState(() => _busy = true);
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw StateError('Your HOD session has expired. Sign in again.');
      }

      final reference = FirebaseFirestore.instance
          .collection('Users')
          .doc(document.id);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final latest = await transaction.get(reference);
        if (!latest.exists) {
          throw StateError('This student record no longer exists.');
        }
        final latestData = latest.data()!;
        if (latestData['role'] != 'student' ||
            !['pending', 'unverified'].contains(latestData['status'])) {
          throw StateError(
            'This application is no longer pending. Refresh the list.',
          );
        }

        if (approve && latestData['status'] == 'unverified') {
          final rollNumber = (latestData['rollNumber'] ?? '')
              .toString()
              .trim()
              .toUpperCase();
          if (rollNumber.isEmpty) {
            throw StateError(
              'This legacy student record has no roll number. Correct it before approval.',
            );
          }
          final claimReference = FirebaseFirestore.instance
              .collection('StudentRollNumbers')
              .doc(rollNumber);
          final existingClaim = await transaction.get(claimReference);
          if (existingClaim.exists &&
              existingClaim.data()?['uid'] != document.id) {
            throw StateError(
              'This roll number is already assigned to another student.',
            );
          }
          if (!existingClaim.exists) {
            transaction.set(claimReference, {
              'uid': document.id,
              'rollNumber': rollNumber,
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
        }
        transaction.update(reference, {
          'status': approve ? 'active' : 'rejected',
          'reviewedBy': currentUser.uid,
          'reviewedAt': FieldValue.serverTimestamp(),
        });
      });

      _message(approve ? 'Student approved.' : 'Application rejected.');
    } on FirebaseException catch (error) {
      _message(
        'Could not review application (${error.code}): '
        '${error.message ?? 'Check your Firestore permissions.'}',
      );
    } catch (error) {
      _message('Could not review application: $error');
    } finally {
      if (mounted)
      {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _editApplication(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final data = document.data();
    final result = await showDialog<Map<String, String>>(
      context: context,
      useSafeArea: true,
      builder: (_) => _EditStudentApplicationDialog(
        initialName: (data['name'] ?? '').toString(),
        initialSemester: (data['semester'] ?? '1st').toString(),
        initialSession: (data['session'] ?? '').toString(),
        initialRollNumber: (data['rollNumber'] ?? '').toString(),
      ),
    );

    if (result == null || !mounted)
    {
      return;
    }
    setState(() => _busy = true);
    try {
      await UserProfileService.updateStudentApplication(
        studentId: document.id,
        name: result['name']!,
        semester: result['semester']!,
        session: result['session'] ?? '',
        rollNumber: result['rollNumber']!,
      );
      _message('Student application updated.');
    } on FirebaseException catch (error) {
      _message(
        'Could not update application (${error.code}): '
        '${error.message ?? 'Check your Firestore permissions.'}',
      );
    } catch (error) {
      _message('Could not update application: $error');
    } finally {
      if (mounted)
      {
        setState(() => _busy = false);
      }
    }
  }

  bool _matchesSearch(Map<String, dynamic> student) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty)
    {
      return true;
    }

    final searchable = [
      student['name'],
      student['email'],
      student['rollNumber'],
      student['semester'],
      student['session'],
      student['department'],
    ].whereType<Object>().join(' ').toLowerCase();

    return searchable.contains(query);
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Pending':
        return const Color(0xFFB7791F);
      case 'Active':
        return const Color(0xFF27845B);
      case 'Rejected':
      case 'Disabled':
        return const Color(0xFFB94A48);
      default:
        return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightBackground,
      appBar: AppBar(
        title: const Text('Student Applications'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        // Fetch all student profiles and filter locally. This also makes
        // older records visible instead of silently hiding non-pending ones.
        stream: FirebaseFirestore.instance
            .collection('Users')
            .where('role', isEqualTo: 'student')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 42),
                    const SizedBox(height: 12),
                    const Text(
                      'Student records could not be loaded.',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => setState(() {}),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final allStudents = snapshot.data!.docs;
          final counts = <String, int>{
            'All': allStudents.length,
            for (final filter in _filters.skip(1))
              filter: allStudents.where((doc) {
                final status = _statusOf(doc.data());
                return status == filter;
              }).length,
          };

          final visibleStudents =
              allStudents.where((document) {
                final student = document.data();
                final status = _statusOf(student);
                final matchesFilter =
                    _selectedFilter == 'All' || status == _selectedFilter;
                return matchesFilter && _matchesSearch(student);
              }).toList()..sort((a, b) {
                final aTime = a.data()['applicationSubmittedAt'];
                final bTime = b.data()['applicationSubmittedAt'];
                final aMillis = aTime is Timestamp
                    ? aTime.millisecondsSinceEpoch
                    : 0;
                final bMillis = bTime is Timestamp
                    ? bTime.millisecondsSinceEpoch
                    : 0;
                return bMillis.compareTo(aMillis);
              });

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search name, email, or roll number',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close),
                          ),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final filter = _filters[index];
                    final selected = _selectedFilter == filter;
                    return ChoiceChip(
                      label: Text('$filter (${counts[filter] ?? 0})'),
                      selected: selected,
                      onSelected: (_) =>
                          setState(() => _selectedFilter = filter),
                      selectedColor: navy.withValues(alpha: 0.14),
                      labelStyle: TextStyle(
                        color: selected ? navy : Colors.black87,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.normal,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _busy
                    ? const Center(child: CircularProgressIndicator())
                    : visibleStudents.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.people_outline,
                                size: 46,
                                color: Colors.blueGrey,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _selectedFilter == 'Pending'
                                    ? 'No pending applications.'
                                    : 'No students found in this view.',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Try another status filter or clear your search.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: visibleStudents.length,
                        itemBuilder: (context, index) {
                          final document = visibleStudents[index];
                          final student = document.data();
                          final status = _statusOf(student);
                          final color = _statusColor(status);
                          final canReview = status == 'Pending';
                          final name = (student['name'] ?? 'Student')
                              .toString();
                          final email = (student['email'] ?? 'No email')
                              .toString();
                          final rollNumber =
                              (student['rollNumber'] ?? 'Not provided')
                                  .toString();
                          final semester =
                              (student['semester'] ?? 'Not provided')
                                  .toString();

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: navy.withValues(
                                          alpha: 0.10,
                                        ),
                                        foregroundColor: navy,
                                        child: Text(
                                          name.isEmpty
                                              ? '?'
                                              : name[0].toUpperCase(),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Text(
                                              email,
                                              style: const TextStyle(
                                                color: Colors.black54,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Edit application',
                                        onPressed: _busy
                                            ? null
                                            : () => _editApplication(document),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          color: navy,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Text(
                                          status,
                                          style: TextStyle(
                                            color: color,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  _detail('Roll number', rollNumber),
                                  _detail('Semester', semester),
                                  if (student['department'] != null)
                                    _detail(
                                      'Department',
                                      student['department'].toString(),
                                    ),
                                  if (canReview) ...[
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: _busy
                                                ? null
                                                : () =>
                                                      _review(document, false),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  Colors.red.shade700,
                                            ),
                                            child: const Text('Reject'),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: FilledButton(
                                            onPressed: _busy
                                                ? null
                                                : () => _review(document, true),
                                            style: FilledButton.styleFrom(
                                              backgroundColor: navy,
                                            ),
                                            child: const Text('Approve'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Text(
        '$label: $value',
        style: const TextStyle(fontSize: 13, color: Colors.black87),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
