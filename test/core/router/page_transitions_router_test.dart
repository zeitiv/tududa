import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tududa/core/design/app_theme.dart';

void main() {
  GoRouter makeRouter() => GoRouter(
    initialLocation: '/a',
    routes: [
      GoRoute(
        path: '/a',
        builder: (context, state) => const _ScreenA(),
        routes: [
          GoRoute(path: 'b', builder: (context, state) => const _ScreenB()),
        ],
      ),
    ],
  );

  testWidgets('GoRouter push and pop animate with theme transitions', (
    WidgetTester tester,
  ) async {
    final router = makeRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        theme: buildTheme(
          brightness: Brightness.light,
          contrast: AppContrast.standard,
          density: DensityLevel.comfortable,
          reduceMotion: false,
        ),
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(_ScreenA), findsOneWidget);

    await tester.tap(find.text('Go to B'));
    await tester.pumpAndSettle();
    expect(find.byType(_ScreenB), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(_ScreenA), findsOneWidget);
  });

  testWidgets('GoRouter push is immediate when reduce motion is enabled', (
    WidgetTester tester,
  ) async {
    final router = makeRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        theme: buildTheme(
          brightness: Brightness.light,
          contrast: AppContrast.standard,
          density: DensityLevel.comfortable,
          reduceMotion: true,
        ),
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(_ScreenA), findsOneWidget);

    await tester.tap(find.text('Go to B'));
    await tester.pump();
    expect(find.byType(_ScreenB), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pump();
    expect(find.byType(_ScreenA), findsOneWidget);
  });
}

class _ScreenA extends StatelessWidget {
  const _ScreenA();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => GoRouter.of(context).push('/a/b'),
          child: const Text('Go to B'),
        ),
      ),
    );
  }
}

class _ScreenB extends StatelessWidget {
  const _ScreenB();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => GoRouter.of(context).pop(),
          child: const Text('Back'),
        ),
      ),
    );
  }
}
