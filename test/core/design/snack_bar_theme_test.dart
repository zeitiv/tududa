import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tududa/core/design/app_theme.dart';

void main() {
  ThemeData theme({DensityLevel density = DensityLevel.comfortable}) =>
      buildTheme(
        brightness: Brightness.light,
        contrast: AppContrast.standard,
        density: density,
        reduceMotion: false,
      );

  test('floating snackbars use compact density-aware insets', () {
    for (final density in DensityLevel.values) {
      final t = theme(density: density);
      final tokens = t.extension<AppTokens>()!;
      expect(t.snackBarTheme.behavior, SnackBarBehavior.floating);
      expect(
        t.snackBarTheme.insetPadding,
        EdgeInsets.symmetric(
          horizontal: tokens.space8,
          vertical: tokens.space3,
        ),
        reason: 'density: $density',
      );
    }
  });

  testWidgets('compact snackbar keeps its message and Undo action accessible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final t = theme();
    final horizontalInset = t.extension<AppTokens>()!.space8;
    await tester.pumpWidget(
      MaterialApp(
        theme: t,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Task deleted'),
                      duration: const Duration(seconds: 5),
                      action: SnackBarAction(label: 'Undo', onPressed: () {}),
                    ),
                  );
                },
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final snackBar = find.byType(SnackBar);
    final background = tester
        .widgetList<Material>(
          find.descendant(of: snackBar, matching: find.byType(Material)),
        )
        .singleWhere((m) => m.color == t.snackBarTheme.backgroundColor);
    final rect = tester.getRect(find.byWidget(background));
    expect(rect.left, horizontalInset);
    expect(rect.width, 800 - (2 * horizontalInset));
    expect(find.text('Task deleted'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
