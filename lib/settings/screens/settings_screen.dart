import 'package:material_ui/material_ui.dart';

import '../../common/widgets/segmented_group.dart';
import '../../common/widgets/sync_indicator.dart' show syncStatusLabel;
import '../../core/design/typography.dart';
import '../../core/db/app_database.dart';
import '../../core/sync/sync_status.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../../l10n/l10n_ext.dart';

/// Settings / More screen.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final strings = context.l10n;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.settingsMore),
        titleTextStyle: context.heroText.headlineSmall,
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 8),
        children: [
          // User card: the screen's hero, emphasized name on a tonal surface.
          if (user != null)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(
                  SegmentedListStyle.outerRadius + 8,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: theme.colorScheme.primary,
                    child: Text(
                      user.initials,
                      style: TextStyle(
                        color: theme.colorScheme.onPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.displayName,
                          style: context.heroText.titleLarge?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          user.email,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          SegmentedGroup(
            title: strings.listMoreSection,
            children: [
              for (final (icon, label, path) in [
                (Icons.warning_amber_rounded, strings.listOverdue, '/overdue'),
                (Icons.cloud_outlined, strings.taskFilterSomeday, '/someday'),
                (
                  Icons.check_circle_outline,
                  strings.taskFilterCompleted,
                  '/completed',
                ),
                (Icons.list_rounded, strings.listAllTasks, '/tasks'),
                (Icons.sticky_note_2_outlined, strings.navNotes, '/notes'),
                (Icons.layers_outlined, strings.settingsAreas, '/more/areas'),
              ])
                ListTile(
                  leading: Icon(icon),
                  title: Text(label),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(path),
                ),
              // No tags screen exists yet.
              ListTile(
                enabled: false,
                leading: const Icon(Icons.sell_outlined),
                title: Text(strings.listTags),
                subtitle: Text(strings.listComingSoon),
              ),
            ],
          ),

          SegmentedGroup(
            title: strings.settingsNavigation,
            children: [
              ListTile(
                leading: const Icon(Icons.sync),
                title: Text(strings.syncTitle),
                subtitle: Text(
                  syncStatusLabel(strings, ref.watch(syncStatusProvider)),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/more/sync'),
              ),
            ],
          ),

          SegmentedGroup(
            title: strings.settingsPreferences,
            children: [
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: Text(strings.settingsAppearance),
                trailing: _FittedDropdown<AppThemeMode>(
                  value: settings.themeMode,
                  underline: const SizedBox(),
                  items: [
                    DropdownMenuItem(
                      value: AppThemeMode.system,
                      child: Text(strings.settingsThemeSystem),
                    ),
                    DropdownMenuItem(
                      value: AppThemeMode.light,
                      child: Text(strings.settingsThemeLight),
                    ),
                    DropdownMenuItem(
                      value: AppThemeMode.dark,
                      child: Text(strings.settingsThemeDark),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) notifier.setThemeMode(val);
                  },
                ),
              ),

              SwitchListTile(
                secondary: const Icon(Icons.auto_awesome_outlined),
                title: Text(strings.settingsDynamicColor),
                subtitle: Text(strings.settingsDynamicColorHint),
                value: settings.dynamicColor,
                onChanged: notifier.setDynamicColor,
              ),

              SwitchListTile(
                secondary: const Icon(Icons.brightness_2_outlined),
                title: Text(strings.settingsOled),
                subtitle: Text(strings.settingsOledHint),
                value: settings.oled,
                onChanged: notifier.setOled,
              ),

              ListTile(
                leading: const Icon(Icons.contrast_outlined),
                title: Text(strings.settingsContrast),
                trailing: _FittedDropdown<AppContrast>(
                  value: settings.contrast,
                  underline: const SizedBox(),
                  items: [
                    DropdownMenuItem(
                      value: AppContrast.standard,
                      child: Text(strings.settingsContrastStandard),
                    ),
                    DropdownMenuItem(
                      value: AppContrast.medium,
                      child: Text(strings.settingsContrastMedium),
                    ),
                    DropdownMenuItem(
                      value: AppContrast.high,
                      child: Text(strings.settingsContrastHigh),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) notifier.setContrast(val);
                  },
                ),
              ),

              SwitchListTile(
                secondary: const Icon(Icons.motion_photos_off_outlined),
                title: Text(strings.settingsReduceMotion),
                subtitle: Text(strings.settingsReduceMotionHint),
                value: settings.reduceMotion,
                onChanged: notifier.setReduceMotion,
              ),

              ListTile(
                leading: const Icon(Icons.density_medium_outlined),
                title: Text(strings.settingsDensity),
                trailing: _FittedDropdown<DensityLevel>(
                  value: settings.density,
                  underline: const SizedBox(),
                  items: [
                    DropdownMenuItem(
                      value: DensityLevel.comfortable,
                      child: Text(strings.settingsDensityComfortable),
                    ),
                    DropdownMenuItem(
                      value: DensityLevel.compact,
                      child: Text(strings.settingsDensityCompact),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) notifier.setDensity(val);
                  },
                ),
              ),

              ListTile(
                leading: const Icon(Icons.language_outlined),
                title: Text(strings.settingsLanguage),
                trailing: _FittedDropdown<AppLanguage>(
                  value: settings.language,
                  underline: const SizedBox(),
                  items: [
                    DropdownMenuItem(
                      value: AppLanguage.system,
                      child: Text(strings.settingsLanguageSystem),
                    ),
                    // Endonyms: each language is shown in its own language.
                    const DropdownMenuItem(
                      value: AppLanguage.en,
                      child: Text('English'),
                    ),
                    const DropdownMenuItem(
                      value: AppLanguage.de,
                      child: Text('Deutsch'),
                    ),
                    const DropdownMenuItem(
                      value: AppLanguage.zh,
                      child: Text('中文'),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) notifier.setLanguage(val);
                  },
                ),
              ),

              ListTile(
                leading: const Icon(Icons.schedule_outlined),
                title: Text(strings.settingsTimezone),
                subtitle: Text(user?.timezone ?? 'UTC'),
              ),
            ],
          ),

          SegmentedGroup(
            title: strings.settingsIntegrations,
            children: [
              ListTile(
                leading: const Icon(Icons.send_outlined),
                title: const Text('Telegram'),
                subtitle: Text(
                  user?.telegramChatId != null
                      ? strings.settingsTelegramConnected
                      : strings.settingsTelegramNotConfigured,
                ),
              ),
            ],
          ),

          SegmentedGroup(
            title: strings.settingsServer,
            children: [
              ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: Text(strings.settingsServerUrl),
                subtitle: Text(
                  authState.serverUrl ?? strings.settingsServerNotConfigured,
                ),
              ),

              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(strings.settingsAbout),
                subtitle: Text(strings.settingsAboutSubtitle),
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'Tududa',
                    applicationVersion: '1.0.1',
                    applicationLegalese: '© 2024 Chris Veleris. MIT License.',
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Logout: its own single segment, set apart from the settings.
          SegmentedGroup(
            children: [
              ListTile(
                leading: Icon(
                  Icons.logout_rounded,
                  color: theme.colorScheme.error,
                ),
                title: Text(
                  strings.settingsSignOut,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () async {
                  // Signing out deletes the local copy, so warn about changes
                  // that have not reached the server yet.
                  final counts = await ref
                      .read(appDatabaseProvider)
                      .outboxDao
                      .countsNow();
                  final unsynced =
                      counts.pending + counts.failed + counts.stuck;
                  if (!context.mounted) return;
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(strings.settingsSignOut),
                      content: Text(
                        unsynced == 0
                            ? strings.settingsSignOutConfirm
                            : '${strings.settingsSignOutConfirm}\n\n${strings.settingsSignOutUnsynced(unsynced)}',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(strings.settingsCancel),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(strings.settingsSignOut),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    ref.read(authProvider.notifier).logout();
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

/// A borderless [DropdownButton] for a [ListTile.trailing] slot that never
/// takes more than 45% of the row, so long values ellipsize instead of
/// crowding out the title at large text sizes.
class _FittedDropdown<T> extends StatelessWidget {
  const _FittedDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
    this.underline,
  });

  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final Widget? underline;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => ConstrainedBox(
      constraints: BoxConstraints(maxWidth: c.maxWidth * 0.45),
      child: IntrinsicWidth(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          underline: underline ?? const SizedBox(),
          items: items,
          selectedItemBuilder: (context) => [
            for (final item in items)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: DefaultTextStyle.merge(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  child: item.child,
                ),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    ),
  );
}
