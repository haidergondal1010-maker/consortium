import 'package:consortium/core/widgets/popup.dart';

import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/course_service.dart';
import 'package:consortium/core/services/user_profile_service.dart';

class CourseManagementScreen extends StatefulWidget {
  const CourseManagementScreen({super.key});

  @override
  State<CourseManagementScreen> createState() => _CourseManagementScreenState();
}

class _CourseManagementScreenState extends State<CourseManagementScreen> {
  late Future<List<Map<String, dynamic>>> _courses;
  bool _busy = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _courses = CourseService.all();
  }

  void _reload() {
    _courses = CourseService.all();
  }

  void _message(String value) {
    if (!mounted)
    {
      return;
    }
    showPopup(context, SnackBar(content: Text(value)));
  }

  Future<void> _edit([Map<String, dynamic>? existing]) async {
    if (_busy)
    {
      return;
    }

    try {
      final teachers = await UserProfileService.getTeachers();
      if (!mounted)
      {
        return;
      }

      final selectedTeacherIds = (existing?['teacherIds'] as List? ?? const [])
          .map((value) => value.toString())
          .toSet();
      final formKey = GlobalKey<FormState>();
      var code = existing?['code']?.toString() ?? '';
      var title = existing?['title']?.toString() ?? '';
      var hours = (existing?['creditHours'] ?? 3).toString();

      final saved = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? saveError;

          return StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              Future<void> saveCourse() async {
                if (saving)
                {
                  return;
                }
                if (!(formKey.currentState?.validate() ?? false))
                {
                  return;
                }
                if (selectedTeacherIds.isEmpty) {
                  setDialogState(
                    () => saveError = 'Select at least one teacher.',
                  );
                  return;
                }

                formKey.currentState!.save();
                setDialogState(() {
                  saving = true;
                  saveError = null;
                });

                try {
                  final selectedTeachers = teachers.where((teacher) {
                    return selectedTeacherIds.contains(
                      teacher['uid'].toString(),
                    );
                  }).toList();

                  await CourseService.save(
                    id: existing?['id']?.toString(),
                    code: code,
                    title: title,
                    teacherIds: selectedTeachers
                        .map((teacher) => teacher['uid'].toString())
                        .toList(),
                    teacherNames: selectedTeachers
                        .map((teacher) => teacher['name'].toString())
                        .toList(),
                    creditHours: int.parse(hours),
                  );

                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(true);
                  }
                } catch (error) {
                  if (dialogContext.mounted) {
                    setDialogState(() {
                      saving = false;
                      saveError = 'Could not save course: $error';
                    });
                  }
                }
              }

              return AlertDialog(
                title: Text(existing == null ? 'Add course' : 'Edit course'),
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
                            initialValue: code,
                            enabled: !saving,
                            onSaved: (value) => code = value?.trim() ?? '',
                            decoration: const InputDecoration(
                              labelText: 'Course code (e.g. CS-111)',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Enter course code.'
                                : null,
                          ),
                          const SizedBox(height: 18),
                          TextFormField(
                            initialValue: title,
                            enabled: !saving,
                            onSaved: (value) => title = value?.trim() ?? '',
                            decoration: const InputDecoration(
                              labelText: 'Course title',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Enter course title.'
                                : null,
                          ),
                          const SizedBox(height: 18),
                          TextFormField(
                            initialValue: hours,
                            enabled: !saving,
                            onSaved: (value) => hours = value?.trim() ?? '',
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Credit hours',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              final parsed = int.tryParse(value ?? '');
                              return parsed == null || parsed < 1 || parsed > 6
                                  ? 'Enter a value from 1 to 6.'
                                  : null;
                            },
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'Assigned teachers',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          if (teachers.isEmpty)
                            const Text(
                              'Create an active teacher account before assigning this course.',
                            ),
                          ...teachers.map((teacher) {
                            final id = teacher['uid'].toString();
                            return CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              value: selectedTeacherIds.contains(id),
                              title: Text(
                                teacher['name']?.toString() ?? 'Teacher',
                              ),
                              onChanged: saving
                                  ? null
                                  : (checked) {
                                      setDialogState(() {
                                        if (checked == true) {
                                          selectedTeacherIds.add(id);
                                        } else {
                                          selectedTeacherIds.remove(id);
                                        }
                                        saveError = null;
                                      });
                                    },
                            );
                          }),
                          if (saveError != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              saveError!,
                              style: TextStyle(
                                color: Theme.of(dialogContext)
                                    .colorScheme
                                    .error,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: saving
                        ? null
                        : () => Navigator.of(dialogContext).pop(false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: saving ? null : saveCourse,
                    child: saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (saved == true && mounted) {
        setState(_reload);
        _message('Course saved successfully.');
      }
    } catch (error) {
      _message('Could not open course form: $error');
    }
  }

  Future<void> _delete(Map<String, dynamic> course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete course?'),
        content: Text('Delete ${course['code']} — ${course['title']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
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
      await CourseService.delete(course['id'].toString());
      if (!mounted)
      {
        return;
      }
      setState(() {
        _reload();
        _busy = false;
      });
      _message('Course deleted.');
    } catch (error) {
      if (!mounted)
      {
        return;
      }
      setState(() => _busy = false);
      _message('Could not delete course: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightBackground,
      appBar: AppBar(
        title: const Text('Course Management'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _busy ? null : () => _edit(),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : FutureBuilder<List<Map<String, dynamic>>>(
              future: _courses,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Could not load courses: ${snapshot.error}'),
                  );
                }
                final allCourses = snapshot.data ?? [];
                final query = _searchController.text.trim().toLowerCase();
                final courses = allCourses.where((course) {
                  final names = (course['teacherNames'] as List? ?? []).join(
                    ' ',
                  );
                  final searchable =
                      '${course['code'] ?? ''} ${course['title'] ?? ''} $names'
                          .toLowerCase();
                  return query.isEmpty || searchable.contains(query);
                }).toList();
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Search course code, title or teacher',
                        ),
                      ),
                    ),
                    Expanded(
                      child: courses.isEmpty
                          ? Center(
                              child: Text(
                                allCourses.isEmpty
                                    ? 'No courses have been added yet.'
                                    : 'No courses match this search.',
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: courses.length,
                              itemBuilder: (context, index) {
                                final course = courses[index];
                                final names =
                                    (course['teacherNames'] as List? ?? [])
                                        .map((value) => value.toString())
                                        .join(', ');
                                return Card(
                                  child: ListTile(
                                    title: Text(
                                      '${course['code']} — ${course['title']}',
                                    ),
                                    subtitle: Text(
                                      '${course['creditHours']} credit hours • $names',
                                    ),
                                    isThreeLine: true,
                                    trailing: PopupMenuButton<String>(
                                      onSelected: (value) => value == 'edit'
                                          ? _edit(course)
                                          : _delete(course),
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Edit'),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Delete'),
                                        ),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : () => _edit(),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Course'),
      ),
    );
  }
}
