import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tududa/auth/providers/auth_provider.dart';
import 'package:tududa/common/undo/undo_controller.dart';
import 'package:tududa/common/widgets/shell_scaffold.dart';
import 'package:tududa/core/router/app_router.dart';
import 'package:tududa/core/sync/sync_status.dart';
import 'package:tududa/l10n/delegates.dart';
import 'package:tududa/l10n/gen/app_localizations.dart';
import 'package:tududa/tasks/data/undo_token.dart' show UndoKind;
import 'package:tududa/tasks/providers/task_provider.dart';

class _FakeAuthNotifier extends AuthNotifier {}

class _IdleSyncStatus extends SyncStatusNotifier {
  @override
  SyncStatus build() => const SyncStatus();
}

class _MockTaskActions extends Mock implements TaskActions {}

List<NavigatorObserver>? _appRouterObservers() {
  final container = ProviderContainer(
    overrides: [authProvider.overrideWith((ref) => _FakeAuthNotifier())],
  );
  addTearDown(container.dispose);
  return container.read(routerProvider).observers;
}

GoRouter _router({
  required List<RouteBase> routes,
  String initialLocation = '/tasks',
}) {
  final router = GoRouter(
    observers: _appRouterObservers(),
    initialLocation: initialLocation,
    routes: routes,
  );
  addTearDown(router.dispose);
  return router;
}

Future<void> _pumpRouter(
  WidgetTester tester,
  GoRouter router,
  TaskActions actions,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        taskActionsProvider.overrideWithValue(actions),
        syncStatusProvider.overrideWith(() => _IdleSyncStatus()),
      ],
      child: MaterialApp.router(
        locale: const Locale('en'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

UndoToken _token() => UndoToken(
  kind: UndoKind.complete,
  sendAfter: DateTime.utc(2026),
  snapshots: const [],
);

void main() {
  testWidgets('snackbar and Undo remain on the originating route', (
    tester,
  ) async {
    final actions = _MockTaskActions();
    final token = _token();
    when(() => actions.undo(token)).thenAnswer((_) async => true);
    final router = _router(
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, _) => _TaskRoute(token: token),
        ),
      ],
    );
    await _pumpRouter(tester, router, actions);

    await tester.tap(find.text('Complete task'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Task completed'), findsOneWidget);
    expect(
      tester.widget<SnackBar>(find.byType(SnackBar)).duration,
      const Duration(seconds: 5),
    );

    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Task completed'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pump();

    verify(() => actions.undo(token)).called(1);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Task completed'), findsNothing);
  });

  testWidgets('route navigation removes a snackbar before the note keyboard', (
    tester,
  ) async {
    final actions = _MockTaskActions();
    final token = _token();
    final router = _router(
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, _) => _TaskRoute(token: token),
        ),
        GoRoute(path: '/notes/new', builder: (_, _) => const _NoteRoute()),
      ],
    );
    await _pumpRouter(tester, router, actions);

    await tester.tap(find.text('Complete task'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Task completed'), findsOneWidget);

    router.push('/notes/new');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('note-editor')), findsOneWidget);
    expect(find.text('Task completed'), findsNothing);
    await tester.pumpAndSettle();
    await tester.showKeyboard(find.byKey(const Key('note-editor')));
    expect(find.text('Task completed'), findsNothing);
  });

  testWidgets('switching to an existing shell tab removes a snackbar', (
    tester,
  ) async {
    final actions = _MockTaskActions();
    final token = _token();
    final router = _router(
      initialLocation: '/today',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => ShellScaffold(shell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/today',
                  builder: (_, _) => _TaskRoute(token: token),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/inbox',
                  builder: (_, _) => const _PlaceholderRoute('Inbox route'),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/upcoming',
                  builder: (_, _) => const _PlaceholderRoute('Upcoming route'),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/projects',
                  builder: (_, _) => const _PlaceholderRoute('Projects route'),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/more', builder: (_, _) => const _NoteRoute()),
              ],
            ),
          ],
        ),
      ],
    );
    await _pumpRouter(tester, router, actions);

    // Visit the destination first so the final switch does not push its route.
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('note-editor')), findsOneWidget);
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Complete task'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Task completed'), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pump();

    expect(find.byKey(const Key('note-editor')), findsOneWidget);
    expect(find.text('Task completed'), findsNothing);
  });
}

class _TaskRoute extends ConsumerWidget {
  const _TaskRoute({required this.token});

  final UndoToken token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => ref
              .read(undoControllerProvider)
              .show(context, 'Task completed', token),
          child: const Text('Complete task'),
        ),
      ),
    );
  }
}

class _NoteRoute extends StatelessWidget {
  const _NoteRoute();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: TextField(key: Key('note-editor'), autofocus: true)),
    );
  }
}

class _PlaceholderRoute extends StatelessWidget {
  const _PlaceholderRoute(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Scaffold(body: Text(label));
}
