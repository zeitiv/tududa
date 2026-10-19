import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/design/app_theme.dart';
import 'core/design/legacy_color_scheme.dart';
import 'core/sync/sync_triggers.dart';
import 'core/time/date_formatters.dart';
import 'l10n/gen/app_localizations.dart';
import 'l10n/locale_resolver.dart';
import 'settings/providers/settings_provider.dart';
import 'tasks/quick_add/quick_add_sheet.dart';
import 'tasks/widgets/task_sheet.dart' show TaskSheetDragHandle;
import 'l10n/delegates.dart';

const _channel = MethodChannel('tududa/quickadd');

/// Bumped every time native shows the (reused) activity again, so the sheet
/// is rebuilt empty and refocused.
final ValueNotifier<int> _openCount = ValueNotifier<int>(0);

/// Bumped when the native window gains focus: the moment the IME accepts a
/// show request, so the keyboard comes up together with the sheet.
final ValueNotifier<int> _focusCount = ValueNotifier<int>(0);

/// Second Dart entrypoint: the native QuickAddActivity (opened from the
/// home-screen widget) runs this to show quick add over a transparent
/// window. It uses the app's providers, so saves go through the outbox.
@pragma('vm:entry-point')
Future<void> quickAddMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DateFormats.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  _channel.setMethodCallHandler((call) async {
    if (call.method == 'open') _openCount.value++;
    if (call.method == 'focus') _focusCount.value++;
    return null;
  });
  runApp(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const QuickAddApp(),
    ),
  );
}

/// Asks the native side to finish the activity. A missing channel (tests,
/// other platforms) is ignored.
Future<void> closeQuickAdd() async {
  try {
    await _channel.invokeMethod<void>('close');
  } catch (_) {}
}

/// The minimal app behind [quickAddMain].
class QuickAddApp extends ConsumerWidget {
  const QuickAddApp({super.key, this.onClose});

  /// Overrides how the app closes (default: the `close` method channel call).
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps the sync engine pushing local writes.
    ref.watch(syncTriggersProvider);
    final settings = ref.watch(settingsProvider);
    final mode = switch (settings.themeMode) {
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark => ThemeMode.dark,
      AppThemeMode.system => ThemeMode.system,
    };
    final locale = settings.language == AppLanguage.system
        ? null
        : Locale(settings.language.code);

    ThemeData theme(Brightness b, ColorScheme? dynamic) => buildTheme(
      brightness: b,
      dynamicScheme: settings.dynamicColor ? dynamic : null,
      contrast: settings.contrast,
      oled: settings.oled,
      density: settings.density,
      reduceMotion: settings.reduceMotion,
    );

    void close() => (onClose ?? closeQuickAdd)();

    return DynamicColorBuilder(
      builder: (legacyLight, legacyDark) {
        final light = fromLegacyScheme(legacyLight);
        final dark = fromLegacyScheme(legacyDark);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(Brightness.light, light),
          darkTheme: theme(Brightness.dark, dark),
          themeMode: mode,
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          localeListResolutionCallback: (locales, supported) =>
              resolveLocale(AppLanguage.system.code, locales ?? const []),
          home: Builder(
            builder: (ctx) => Scaffold(
              backgroundColor: Colors.transparent,
              // ignore: deprecated_member_use
              body: MaterialUiCompatibilityBridge(
                child: _QuickAddHost(
                  reduceMotion: settings.reduceMotion,
                  onClose: close,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Scrim + bottom sheet with Material 3 enter/exit motion. Owns closing, so
/// every way out (scrim tap, back, close button, save) animates the sheet
/// away before the native activity finishes.
class _QuickAddHost extends StatefulWidget {
  const _QuickAddHost({required this.onClose, required this.reduceMotion});

  final VoidCallback onClose;
  final bool reduceMotion;

  @override
  State<_QuickAddHost> createState() => _QuickAddHostState();
}

class _QuickAddHostState extends State<_QuickAddHost>
    with SingleTickerProviderStateMixin {
  static const _emphasizedDecelerate = Cubic(0.05, 0.7, 0.1, 1);
  static const _emphasizedAccelerate = Cubic(0.3, 0, 0.8, 0.15);

  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 200),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _motion,
    curve: _emphasizedDecelerate,
    reverseCurve: _emphasizedAccelerate,
  );
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _openCount.addListener(_onOpen);
    _focusCount.addListener(_showKeyboard);
    _enter();
  }

  @override
  void dispose() {
    _openCount.removeListener(_onOpen);
    _focusCount.removeListener(_showKeyboard);
    _motion.dispose();
    super.dispose();
  }

  void _onOpen() {
    _closing = false;
    _enter();
  }

  void _enter() {
    if (widget.reduceMotion) {
      _motion.value = 1;
    } else {
      _motion.forward(from: 0);
    }
    _showKeyboard();
  }

  /// The title field has autofocus, but a reused engine or a window that is
  /// not focused yet leaves the IME down; ask for it once focus has settled.
  Future<void> _showKeyboard() async {
    for (final wait in const [Duration.zero, Duration(milliseconds: 150)]) {
      await Future<void>.delayed(wait);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || _closing) return;
      try {
        await SystemChannels.textInput.invokeMethod<void>('TextInput.show');
      } catch (_) {}
    }
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!widget.reduceMotion) await _motion.reverse();
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Stack(
        children: [
          // Tapping the dimmed area dismisses.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _close,
              child: FadeTransition(
                opacity: _curve,
                child: const ColoredBox(color: Color(0x66000000)),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.35),
                end: Offset.zero,
              ).animate(_curve),
              child: FadeTransition(
                opacity: _curve,
                child: SafeArea(
                  child: Material(
                    color: theme.colorScheme.surfaceContainerHigh,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    clipBehavior: Clip.antiAlias,
                    // M3E bottom-sheet surface: 28dp top corners,
                    // surfaceContainerHigh and the standard drag handle.
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const TaskSheetDragHandle(),
                        Flexible(
                          child: ValueListenableBuilder<int>(
                            valueListenable: _openCount,
                            builder: (_, n, _) => QuickAddSheet(
                              key: ValueKey(n),
                              onClose: _close,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
