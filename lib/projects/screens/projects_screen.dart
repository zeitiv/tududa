import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/project_provider.dart';
import '../models/project_model.dart';
import '../../core/design/token_lookup.dart';
import '../../core/design/tokens.dart';
import '../../common/widgets/app_fab.dart';
import '../../common/widgets/app_pull_to_refresh.dart';
import '../../common/widgets/async_states.dart';
import '../../common/widgets/segmented_group.dart';
import '../../core/design/typography.dart';
import '../../l10n/l10n_ext.dart';
import '../widgets/project_status_label.dart';

/// Projects list screen with card layout.
class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final projectState = ref.watch(projectListProvider);
    final projects = projectState.value ?? const <Project>[];
    final strings = context.l10n;

    Future<void> refresh() => ref.read(projectListProvider.notifier).refresh();

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.projectsTitle),
        titleTextStyle: context.heroText.headlineSmall,
      ),
      body: projectState.isLoading && !projectState.hasValue
          ? const Center(child: LoadingState())
          : projectState.hasError && !projectState.hasValue
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(strings.projectLoadError('${projectState.error}')),
                  const SizedBox(height: 8),
                  FilledButton.tonal(
                    onPressed: refresh,
                    child: Text(strings.projectRetry),
                  ),
                ],
              ),
            )
          : projects.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.folder_open_outlined,
                    size: 64,
                    color: theme.colorScheme.outlineVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    strings.projectsEmpty,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          : AppPullToRefresh(
              onRefresh: refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    sliver: SliverSegmentedList(
                      itemCount: projects.length,
                      onTap: (i) =>
                          context.push('/projects/${projects[i].uid.value}'),
                      padding: const EdgeInsets.all(16),
                      itemBuilder: (context, index) =>
                          _ProjectCard(project: projects[index]),
                    ),
                  ),
                ],
              ),
            ),
      floatingActionButton: AppExtendedFab(
        onPressed: () => context.push('/projects/new'),
        icon: const Icon(Icons.add_rounded),
        label: strings.projectNew,
      ),
    );
  }
}

/// Content of one project segment (the segment itself is the tap target).
class _ProjectCard extends StatelessWidget {
  final Project project;
  const _ProjectCard({required this.project});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = context.tokens.projectStatusFor(project.status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: statusColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                project.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (project.pinToSidebar)
              Icon(
                Icons.push_pin_rounded,
                size: 16,
                color: theme.colorScheme.primary,
              ),
            if (project.priorityName != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(
                  Icons.flag_rounded,
                  size: 16,
                  color: context.tokens.priorityForName(project.priorityName),
                ),
              ),
          ],
        ),
        if (project.description != null && project.description!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            project.description!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                projectStatusLabel(context.l10n, project.status),
                style: TextStyle(
                  color: statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (project.areaName != null) ...[
              const SizedBox(width: 8),
              Icon(
                Icons.layers_outlined,
                size: 14,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 3),
              Text(project.areaName!, style: theme.textTheme.bodySmall),
            ],
            const Spacer(),
            if (project.taskCount != null)
              Text(
                context.l10n.projectTaskProgress(
                  project.completedTaskCount ?? 0,
                  project.taskCount!,
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        if (project.taskCount != null && project.taskCount! > 0) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: project.progress,
              minHeight: 4,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation(theme.colorScheme.primary),
            ),
          ),
        ],
      ],
    );
  }
}
