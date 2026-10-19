import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:m3e_core/m3e_core.dart';

import '../../common/undo/undo_controller.dart';
import '../../core/api/patch.dart' show Patch;
import '../../core/design/motion.dart';
import '../../l10n/l10n_ext.dart';
import '../../tags/providers/tag_provider.dart';
import '../data/task_patch.dart';
import '../domain/task.dart';
import '../providers/project_options_provider.dart';
import '../providers/task_provider.dart';
import 'postpone_sheet.dart';
import 'selection_controller.dart';
import 'swipe_task_tile.dart' show showPrioritySheet;
import 'task_sheet.dart';

enum _More { priority, move, tag }

/// M3E floating toolbar for the tasks picked in selection mode: clear, count
/// and the bulk actions (vibrant colours: it is the screen's contextual
/// focus while selecting). Less frequent actions sit in an overflow menu so
/// the toolbar fits a phone width; at large text sizes it scrolls instead of
/// overflowing. Hidden while nothing is selected, so list screens can place
/// it unconditionally (e.g. `bottomNavigationBar: const BulkActionBar()`).
class BulkActionBar extends ConsumerWidget {
  const BulkActionBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(taskSelectionProvider);
    if (selected.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final colors = M3EFloatingToolbarDefaults.vibrantColors(context);
    final selection = ref.read(taskSelectionProvider.notifier);

    Widget action(IconData icon, String label, VoidCallback onTap) =>
        IconButton(
          icon: Icon(icon),
          tooltip: label,
          color: colors.toolbarContentColor,
          onPressed: onTap,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        );

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        action(Icons.close, l.bulkClear, selection.clear),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: Text(
            l.bulkSelectedCount(selected.length),
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: colors.toolbarContentColor),
          ),
        ),
        M3EFloatingToolbarDivider(
          color: colors.toolbarContentColor.withValues(alpha: 0.3),
        ),
        action(
          Icons.check_circle_outline,
          l.bulkComplete,
          () => _complete(context, ref),
        ),
        action(
          Icons.schedule_send_outlined,
          l.bulkPostpone,
          () => _postpone(context, ref),
        ),
        action(Icons.delete_outline, l.bulkDelete, () => _delete(context, ref)),
        PopupMenuButton<_More>(
          tooltip: l.tileMenu,
          icon: Icon(Icons.more_vert, color: colors.toolbarContentColor),
          onSelected: (m) => switch (m) {
            _More.priority => _priority(context, ref),
            _More.move => _moveToProject(context, ref),
            _More.tag => _tag(context, ref),
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: _More.priority,
              child: ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(l.bulkPriority),
              ),
            ),
            PopupMenuItem(
              value: _More.move,
              child: ListTile(
                leading: const Icon(Icons.drive_file_move_outline),
                title: Text(l.bulkMoveProject),
              ),
            ),
            PopupMenuItem(
              value: _More.tag,
              child: ListTile(
                leading: const Icon(Icons.sell_outlined),
                title: Text(l.bulkTag),
              ),
            ),
          ],
        ),
      ],
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: LayoutBuilder(
          builder: (context, c) => Center(
            heightFactor: 1,
            child: M3EHorizontalFloatingToolbar(
              expanded: true,
              decoration: M3EFloatingToolbarDecoration(
                colors: colors,
                motion: AppMotion.of(context).spatial,
              ),
              content: ConstrainedBox(
                // Toolbar content padding is 8dp per side.
                constraints: BoxConstraints(maxWidth: c.maxWidth - 16),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: content,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Task> _tasks(WidgetRef ref) =>
      ref.read(taskSelectionProvider.notifier).tasks;

  /// Shows the undo snackbar, then leaves selection mode.
  void _done(
    BuildContext context,
    WidgetRef ref,
    String message,
    List<UndoToken> tokens,
  ) {
    ref.read(undoControllerProvider).showAll(context, message, tokens);
    ref.read(taskSelectionProvider.notifier).clear();
  }

  Future<void> _complete(BuildContext context, WidgetRef ref) async {
    final actions = ref.read(taskActionsProvider);
    final tokens = <UndoToken>[];
    final tasks = _tasks(ref);
    for (final t in tasks) {
      final r = await actions.complete(t);
      if (r.undo != null) tokens.add(r.undo!);
    }
    if (!context.mounted) return;
    _done(context, ref, context.l10n.undoCompleted(tasks.length), tokens);
  }

  Future<void> _postpone(BuildContext context, WidgetRef ref) async {
    await showPostponeSheet(context, ref, _tasks(ref));
    if (context.mounted) ref.read(taskSelectionProvider.notifier).clear();
  }

  Future<void> _priority(BuildContext context, WidgetRef ref) async {
    final p = await showPrioritySheet(context);
    if (p == null || !context.mounted) return;
    await _bulk(context, ref, TaskPatch(priority: Patch.set(p)));
  }

  Future<void> _bulk(
    BuildContext context,
    WidgetRef ref,
    TaskPatch patch,
  ) async {
    final tasks = _tasks(ref);
    final r = await ref.read(taskActionsProvider).bulk([
      for (final t in tasks) t.uid,
    ], patch);
    if (!context.mounted) return;
    _done(context, ref, context.l10n.undoUpdated(tasks.length), [?r.undo]);
  }

  Future<void> _moveToProject(BuildContext context, WidgetRef ref) async {
    final projects = ref.read(projectOptionsProvider).value ?? const [];
    final l = context.l10n;
    // A ProjectOption is wrapped so "no project" (null) differs from dismiss.
    final picked = await showTaskSheet<({ProjectOption? project})>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              minTileHeight: 48,
              leading: const Icon(Icons.folder_off_outlined),
              title: Text(l.bulkNoProject),
              onTap: () => Navigator.pop(ctx, (project: null)),
            ),
            for (final p in projects)
              ListTile(
                minTileHeight: 48,
                leading: const Icon(Icons.folder_outlined),
                title: Text(p.name),
                onTap: () => Navigator.pop(ctx, (project: p)),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !context.mounted) return;
    final p = picked.project;
    await _bulk(
      context,
      ref,
      TaskPatch(projectUid: p == null ? const Patch.clear() : Patch.set(p.uid)),
    );
  }

  Future<void> _tag(BuildContext context, WidgetRef ref) async {
    final tags = ref.read(tagListProvider).value ?? const [];
    final name = await showTaskSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final t in tags)
              ListTile(
                minTileHeight: 48,
                leading: const Icon(Icons.sell_outlined),
                title: Text(t.name),
                onTap: () => Navigator.pop(ctx, t.name),
              ),
          ],
        ),
      ),
    );
    if (name == null || !context.mounted) return;
    // `tags` replaces the whole set, so every task gets its own merged list.
    final actions = ref.read(taskActionsProvider);
    final tasks = _tasks(ref);
    final tokens = <UndoToken>[];
    for (final t in tasks) {
      final names = [for (final x in t.tags) x.name];
      if (names.contains(name)) continue;
      final r = await actions.update(
        t.uid,
        TaskPatch(tags: Patch.set([...names, name])),
      );
      if (r.undo != null) tokens.add(r.undo!);
    }
    if (!context.mounted) return;
    _done(context, ref, context.l10n.undoUpdated(tasks.length), tokens);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final actions = ref.read(taskActionsProvider);
    final tokens = <UndoToken>[];
    final tasks = _tasks(ref);
    for (final t in tasks) {
      final r = await actions.delete(t.uid);
      if (r.undo != null) tokens.add(r.undo!);
    }
    if (!context.mounted) return;
    _done(context, ref, context.l10n.undoDeleted(tasks.length), tokens);
  }
}
