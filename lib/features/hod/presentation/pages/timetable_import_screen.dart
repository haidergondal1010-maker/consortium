import 'package:consortium/core/widgets/popup.dart';

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/timetable_import_service.dart';

class TimetableImportScreen extends StatefulWidget {
  const TimetableImportScreen({super.key});

  @override
  State<TimetableImportScreen> createState() => _TimetableImportScreenState();
}

class _TimetableImportScreenState extends State<TimetableImportScreen> {
  TimetablePreview? _preview;
  String? _fileName;
  bool _busy = false;

  void _message(String value) {
    if (mounted) {
      showPopup(context, SnackBar(content: Text(value)));
    }
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        withData: true,
      );
      if (result == null)
      {
        return;
      }
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        throw StateError('Could not read the selected CSV file.');
      }

      setState(() => _busy = true);
      final csv = utf8.decode(bytes, allowMalformed: false);
      final preview = await TimetableImportService.preview(csv);
      if (!mounted)
      {
        return;
      }
      setState(() {
        _preview = preview;
        _fileName = file.name;
      });
    } catch (error) {
      _message('Could not validate CSV: $error');
    } finally {
      if (mounted)
      {
        setState(() => _busy = false);
      }
    }
  }

  Future<bool> _confirmReplacement() async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Replace existing timetable?'),
            content: const Text(
              'This replaces imported rows only for the session/semester combinations in this CSV that already exist. Other combinations not included in this CSV will remain unchanged.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Keep existing'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Replace'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _import() async {
    final preview = _preview;
    if (preview == null || preview.errors.isNotEmpty || _busy)
    {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Import timetable?'),
        content: Text(
          'Import ${preview.rows.length} classes across ${preview.combinations.length} session/semester combination(s)?\n\n${preview.combinations.map((item) => '${item['session']} • Semester ${item['semester']}').join('\n')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Continue'),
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
      try {
        await TimetableImportService.commit(preview, replaceExisting: false);
      } catch (error) {
        if (!error.toString().contains('already have an import'))
        {
          rethrow;
        }
        final replace = await _confirmReplacement();
        if (!replace)
        {
          return;
        }
        await TimetableImportService.commit(preview, replaceExisting: true);
      }
      _message('Timetable imported successfully.');
      if (mounted)
      {
        setState(() => _preview = null);
      }
    } catch (error) {
      _message('Import failed; no timetable changes were applied: $error');
    } finally {
      if (mounted)
      {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    return Scaffold(
      backgroundColor: lightBackground,
      appBar: AppBar(
        title: const Text('Import Timetable CSV'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'CSV format',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Required columns: Session, Semester, Day, Course Code, Course Title, Credit Hours, Students, Teacher, Start Time, End Time, Room. A CSV can contain multiple sessions and semesters. Each combination is validated and imported separately. Teachers must already exist and be active. Missing courses are created automatically from the CSV during the import.',
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _pickFile,
                  style: FilledButton.styleFrom(backgroundColor: navy),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Choose CSV file'),
                ),
                if (_fileName != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text('Selected: $_fileName'),
                  ),
                if (preview != null) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Preview • ${preview.rows.length} valid rows',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  Text(
                    '${preview.combinations.length} session/semester combination(s)',
                  ),
                  const SizedBox(height: 6),
                  ...preview.combinations.map(
                    (item) => Text(
                      '• ${item['session']} • Semester ${item['semester']}',
                    ),
                  ),
                  if (preview.errors.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      '${preview.errors.length} validation issue(s). No data will be imported until all are fixed.',
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ...preview.errors.map(
                      (error) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '• $error',
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    Text(
                      'Validation passed. The import is all-or-nothing across all session/semester combinations. ${preview.newCourses.length} new course(s) will be created from this CSV; existing courses will be reused.',
                    ),
                    const SizedBox(height: 10),
                    ...preview.rows
                        .take(12)
                        .map(
                          (row) => ListTile(
                            dense: true,
                            title: Text(
                              '${row['courseCode']} • ${row['courseTitle']}',
                            ),
                            subtitle: Text(
                              '${row['day']} ${row['startTime']}–${row['endTime']} • ${row['teacherName']} • ${row['room']}',
                            ),
                          ),
                        ),
                    if (preview.newCourses.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'Courses to be created',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      ...preview.newCourses.map(
                        (course) => ListTile(
                          dense: true,
                          leading: const Icon(Icons.add_circle_outline),
                          title: Text('${course['code']} • ${course['title']}'),
                          subtitle: Text(
                            '${course['creditHours']} credit hours • ${(course['teacherNames'] as List).join(', ')}',
                          ),
                        ),
                      ),
                    ],
                    if (preview.rows.length > 12)
                      Text('And ${preview.rows.length - 12} more rows...'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _import,
                      style: FilledButton.styleFrom(backgroundColor: navy),
                      child: const Text('Import timetable'),
                    ),
                  ],
                ],
              ],
            ),
    );
  }
}
