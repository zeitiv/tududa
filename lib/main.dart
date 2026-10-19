import 'package:m3e_core/m3e_core.dart' show M3ELoadingIndicator;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/design/app_theme.dart';
import 'auth/providers/auth_provider.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'settings/providers/settings_provider.dart';

// The widget's quick-add activity starts this entrypoint by library URI. Nothing
// imports it, so release (AOT) builds would drop the library; exporting it keeps
// it in the program.
export 'quick_add_main.dart' show quickAddMain;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SharedPreferences
  final sharedPrefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      // Retries belong to the repositories, not to provider rebuilds.
      retry: (_, _) => null,
      overrides: [sharedPreferencesProvider.overrideWithValue(sharedPrefs)],
      child: const _AppStartup(),
    ),
  );
}

/// Handles initial auth check before showing the app.
class _AppStartup extends ConsumerStatefulWidget {
  const _AppStartup();

  @override
  ConsumerState<_AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends ConsumerState<_AppStartup> {
  @override
  void initState() {
    super.initState();
    // Trigger auth check on startup
    Future.microtask(() => ref.read(authProvider.notifier).checkAuth());
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    // Show splash / loading while checking auth
    if (authState.status == AuthStatus.initial) {
      final scheme = ColorScheme.fromSeed(
        seedColor: kSeedColor,
        brightness: MediaQuery.platformBrightnessOf(context),
      );
      return ColoredBox(
        color: scheme.surface,
        // M3E loading indicator; static when the OS asks for less motion
        // (the app's own setting is not loaded yet).
        child: Center(
          child: M3ELoadingIndicator(
            color: scheme.primary,
            value: MediaQuery.maybeDisableAnimationsOf(context) ?? false
                ? 0.0
                : null,
          ),
        ),
      );
    }

    return const TududiApp();
  }
}
