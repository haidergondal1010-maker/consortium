import 'package:consortium/core/widgets/popup.dart';

import 'package:material_ui/material_ui.dart';

import 'package:consortium/core/theme/app_colors.dart';
import 'package:consortium/core/services/resource_service.dart';

class ResourcesScreen extends StatefulWidget {
  final bool canManage;
  const ResourcesScreen({super.key, this.canManage = false});

  @override
  State<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends State<ResourcesScreen> {
  late Future<List<Map<String, dynamic>>> _future;
  String _filter = 'All';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _future = ResourceService.getResources();
  }

  void _reload() {
    setState(() => _future = ResourceService.getResources());
  }

  Future<void> _edit([Map<String, dynamic>? item]) async {
    final formKey = GlobalKey<FormState>();
    var name = item?['name']?.toString() ?? '';
    var category = item?['category']?.toString() ?? '';
    var location = item?['location']?.toString() ?? '';
    var notes = item?['notes']?.toString() ?? '';
    var status = item?['status']?.toString() ?? 'Available';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(item == null ? 'Add resource' : 'Edit resource'),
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
                      initialValue: name,
                      decoration: const InputDecoration(
                        labelText: 'Resource name',
                      ),
                      maxLength: 120,
                      onSaved: (value) => name = value?.trim() ?? '',
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter resource name.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      maxLength: 100,
                      onSaved: (value) => category = value?.trim() ?? '',
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter category.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: location,
                      decoration: const InputDecoration(labelText: 'Location'),
                      maxLength: 150,
                      onSaved: (value) => location = value?.trim() ?? '',
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter location.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: notes,
                      maxLength: 500,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Notes (optional)',
                      ),
                      onSaved: (value) => notes = value?.trim() ?? '',
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Availability',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Available',
                          child: Text('Available'),
                        ),
                        DropdownMenuItem(
                          value: 'In Use',
                          child: Text('In Use'),
                        ),
                        DropdownMenuItem(
                          value: 'Maintenance',
                          child: Text('Maintenance'),
                        ),
                      ],
                      onChanged: (value) =>
                          setDialogState(() => status = value ?? 'Available'),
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
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted)
    {
      return;
    }
    try {
      await ResourceService.saveResource({
        'id': item?['id'] ?? '',
        'name': name,
        'category': category,
        'location': location,
        'notes': notes,
        'status': status,
      });
      if (mounted)
      {
        _reload();
      }
    } catch (error) {
      if (mounted) {
        showPopup(
          context,
          SnackBar(content: Text('Could not save resource: $error')),
        );
      }
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete resource?'),
        content: Text('Remove ${item['name']} from the resource list?'),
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
    if (yes == true) {
      await ResourceService.deleteResource(item['id'].toString());
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightBackground,
      appBar: AppBar(
        title: Text(
          widget.canManage ? 'Resource Management' : 'University Resources',
        ),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        actions: [
          if (widget.canManage)
            IconButton(
              onPressed: () => _edit(),
              icon: const Icon(Icons.add),
              tooltip: 'Add resource',
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Available', 'In Use', 'Maintenance'].map((
                  filter,
                ) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter),
                      selected: _filter == filter,
                      onSelected: (_) => setState(() => _filter = filter),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search resource, category or location',
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final query = _searchController.text.trim().toLowerCase();
                final items = (snapshot.data ?? []).where((item) {
                  final statusMatches =
                      _filter == 'All' || item['status'] == _filter;
                  final searchable =
                      '${item['name'] ?? ''} ${item['category'] ?? ''} ${item['location'] ?? ''} ${item['notes'] ?? ''}'
                          .toLowerCase();
                  return statusMatches &&
                      (query.isEmpty || searchable.contains(query));
                }).toList();
                if (items.isEmpty) {
                  return const Center(
                    child: Text('No resources match this filter.'),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => _reload(),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final status = item['status']?.toString() ?? 'Available';
                      final color = status == 'Available'
                          ? Colors.green
                          : status == 'In Use'
                          ? Colors.orange
                          : Colors.red;
                      return Card(
                        color: Colors.white,
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: const Color(0xFFE8EEF8),
                                    child: Icon(
                                      item['category'] == 'Projector'
                                          ? Icons.videocam_outlined
                                          : Icons.devices_other,
                                      color: navy,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item['name'] ?? '',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: navy,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Text(
                                          item['category'] ?? '',
                                          style: const TextStyle(
                                            color: Colors.blueGrey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: .12),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      status,
                                      style: TextStyle(
                                        color: color,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 18,
                                    color: Colors.blueGrey,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      item['location'] ?? 'Location not set',
                                    ),
                                  ),
                                ],
                              ),
                              if ((item['notes'] ?? '').toString().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 7),
                                  child: Text(
                                    item['notes'],
                                    style: const TextStyle(
                                      color: Colors.blueGrey,
                                    ),
                                  ),
                                ),
                              if (widget.canManage)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Wrap(
                                    spacing: 4,
                                    children: [
                                      IconButton(
                                        tooltip: 'Edit',
                                        onPressed: () => _edit(item),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          color: navy,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete',
                                        onPressed: () => _delete(item),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
