import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_error.dart';
import '../../core/api/patch.dart' as pt;
import '../../core/ids.dart';
import '../data/project_api.dart';
import '../data/project_repository.dart';
import '../models/project_model.dart';
import '../providers/project_provider.dart';
import '../../areas/models/area_model.dart';
import '../../areas/providers/area_provider.dart';
import '../../l10n/l10n_ext.dart';
import '../../common/widgets/async_states.dart';
import '../../common/widgets/connected_toggle_group.dart';

/// Project create/edit form.
class ProjectFormScreen extends ConsumerStatefulWidget {
  final dynamic projectId;
  const ProjectFormScreen({super.key, this.projectId});

  @override
  ConsumerState<ProjectFormScreen> createState() => _ProjectFormScreenState();
}

class _ProjectFormScreenState extends ConsumerState<ProjectFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();

  String _status = 'not_started';
  String? _priority;
  AreaUid? _areaUid;
  bool _pinToSidebar = false;
  bool _isLoading = false;
  bool _isEdit = false;

  ProjectUid? get _uid =>
      widget.projectId == null ? null : ProjectUid(widget.projectId.toString());

  @override
  void initState() {
    super.initState();
    if (widget.projectId != null) {
      _isEdit = true;
      _loadProject();
    }
  }

  Future<void> _loadProject() async {
    setState(() => _isLoading = true);
    try {
      final project = await ref.read(projectRepositoryProvider).get(_uid!);
      if (!mounted) return;
      _nameController.text = project.name;
      _descController.text = project.description ?? '';
      setState(() {
        _status = project.status;
        _priority = project.priorityName;
        _areaUid = project.areaUid;
        _pinToSidebar = project.pinToSidebar;
        _isLoading = false;
      });
    } on ApiError {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final name = _nameController.text.trim();
    final description = _descController.text.trim();
    final priority = projectPriorityFromName(_priority);
    final list = ref.read(projectListProvider.notifier);

    String? error;
    try {
      if (_isEdit) {
        await list.edit(
          _uid!,
          ProjectPatch(
            name: pt.Patch.set(name),
            description: description.isEmpty
                ? const pt.Patch.clear()
                : pt.Patch.set(description),
            status: pt.Patch.set(_status),
            priority: priority == null
                ? const pt.Patch.clear()
                : pt.Patch.set(priority),
            areaUid: _areaUid == null
                ? const pt.Patch.clear()
                : pt.Patch.set(_areaUid!),
            pinToSidebar: pt.Patch.set(_pinToSidebar),
          ),
        );
      } else {
        await list.create(
          NewProject(
            name: name,
            description: description.isEmpty ? null : description,
            status: _status,
            priority: priority,
            areaUid: _areaUid,
            pinToSidebar: _pinToSidebar,
          ),
        );
      }
    } on ApiError catch (e) {
      error = e.message;
    }

    if (mounted) {
      setState(() => _isLoading = false);
      if (error == null) {
        context.pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.projectSaveFailed(error))),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final areas = ref.watch(areaListProvider).value ?? const <Area>[];
    final strings = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? strings.projectEdit : strings.projectNew),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _save,
            child: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(strings.projectSave),
          ),
        ],
      ),
      body: _isLoading && _isEdit
          ? const Center(child: LoadingState())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _nameController,
                    autofocus: !_isEdit,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: strings.projectName,
                      hintText: strings.projectNameHint,
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return strings.projectNameRequired;
                      }
                      if (v.trim().split(RegExp(r'\s+')).length > 6) {
                        return strings.projectNameHint;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _descController,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: strings.projectDescription,
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Status
                  Text(
                    strings.projectStatus,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _status,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.flag_outlined),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'not_started',
                        child: Text(
                          strings.projectStatusNotStarted,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'planned',
                        child: Text(
                          strings.projectStatusPlanned,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'in_progress',
                        child: Text(
                          strings.projectStatusInProgress,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'waiting',
                        child: Text(
                          strings.projectStatusWaiting,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'done',
                        child: Text(
                          strings.projectStatusDone,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'cancelled',
                        child: Text(
                          strings.projectStatusCancelled,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    onChanged: (v) =>
                        setState(() => _status = v ?? 'not_started'),
                  ),
                  const SizedBox(height: 16),

                  // Priority
                  Text(
                    strings.projectPriority,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  ConnectedToggleGroup<String?>(
                    semanticLabel: strings.projectPriority,
                    options: [
                      ToggleOption(
                        value: null,
                        label: strings.projectPriorityNone,
                      ),
                      ToggleOption(
                        value: 'low',
                        label: strings.projectPriorityLow,
                      ),
                      ToggleOption(
                        value: 'medium',
                        label: strings.projectPriorityMedium,
                      ),
                      ToggleOption(
                        value: 'high',
                        label: strings.projectPriorityHigh,
                      ),
                    ],
                    selected: _priority,
                    onChanged: (v) => setState(() => _priority = v),
                  ),
                  const SizedBox(height: 16),

                  // Area
                  DropdownButtonFormField<AreaUid?>(
                    isExpanded: true,
                    initialValue: areas.any((a) => a.uid == _areaUid)
                        ? _areaUid
                        : null,
                    decoration: InputDecoration(
                      labelText: strings.projectArea,
                      prefixIcon: const Icon(Icons.layers_outlined),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(
                          strings.projectNoArea,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ...areas.map(
                        (a) => DropdownMenuItem(
                          value: a.uid,
                          child: Text(a.name, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _areaUid = v),
                  ),
                  const SizedBox(height: 16),

                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(strings.projectPinSidebar),
                    subtitle: Text(strings.projectPinSidebarHint),
                    value: _pinToSidebar,
                    onChanged: (v) => setState(() => _pinToSidebar = v),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
    );
  }
}
