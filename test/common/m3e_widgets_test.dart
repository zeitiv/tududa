import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tududa/common/widgets/app_fab.dart';
import 'package:tududa/common/widgets/app_pull_to_refresh.dart';
import 'package:tududa/common/widgets/async_states.dart';
import 'package:tududa/common/widgets/connected_toggle_group.dart';
import 'package:tududa/common/widgets/segmented_group.dart';
import 'package:tududa/core/design/app_theme.dart';

import '../support/pump_app.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  bool reduceMotion = false,
}) => pumpApp(
  tester,
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: Scaffold(body: child),
    ),
  ),
);

void main() {
  group('AppLoadingIndicator', () {
    testWidgets('morphs when motion is allowed', (tester) async {
      await _pump(tester, const Center(child: AppLoadingIndicator()));
      final w = tester.widget<M3ELoadingIndicator>(
        find.byType(M3ELoadingIndicator),
      );
      expect(w.value, isNull);
      expect(tester.hasRunningAnimations, isTrue);
      // Unmount so the morph timer is cancelled before teardown.
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('is a still shape with reduce motion', (tester) async {
      await _pump(
        tester,
        const Center(child: AppLoadingIndicator(contained: true)),
        reduceMotion: true,
      );
      expect(find.byType(M3EContainedLoadingIndicator), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    });
  });

  group('AppPullToRefresh', () {
    for (final reduce in [false, true]) {
      testWidgets('pull runs onRefresh (reduceMotion: $reduce)', (
        tester,
      ) async {
        final done = Completer<void>();
        var calls = 0;
        await _pump(
          tester,
          AppPullToRefresh(
            onRefresh: () {
              calls++;
              return done.future;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [ListTile(title: Text('row'))],
            ),
          ),
          reduceMotion: reduce,
        );
        await tester.fling(find.text('row'), const Offset(0, 400), 1000);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(calls, 1);
        expect(find.byType(M3EContainedLoadingIndicator), findsOneWidget);
        done.complete();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(M3EContainedLoadingIndicator), findsNothing);
      });
    }
  });

  group('ConnectedToggleGroup', () {
    testWidgets('selects options and never clears the selection', (
      tester,
    ) async {
      String? value = 'low';
      await _pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => ConnectedToggleGroup<String?>(
            options: const [
              ToggleOption(value: null, label: 'None'),
              ToggleOption(value: 'low', label: 'Low'),
              ToggleOption(value: 'high', label: 'High'),
            ],
            selected: value,
            onChanged: (v) => setState(() => value = v),
          ),
        ),
        reduceMotion: true,
      );
      await tester.tap(find.text('High').hitTestable());
      await tester.pumpAndSettle();
      expect(value, 'high');
      await tester.tap(find.text('High').hitTestable());
      await tester.pumpAndSettle();
      expect(value, 'high');
      await tester.tap(find.text('None').hitTestable());
      await tester.pumpAndSettle();
      expect(value, isNull);
      expect(tester.getSize(find.byType(M3EToggleButton).first).height, 48);
    });
  });

  testWidgets('SegmentedGroup keeps child taps and shows its header', (
    tester,
  ) async {
    var taps = 0;
    await _pump(
      tester,
      SegmentedGroup(
        title: 'Section',
        children: [
          ListTile(title: const Text('one'), onTap: () => taps++),
          const ListTile(title: Text('two')),
        ],
      ),
      reduceMotion: true,
    );
    expect(find.text('Section'), findsOneWidget);
    await tester.tap(find.text('one'));
    expect(taps, 1);
    expect(find.byType(M3ESegmentedItem), findsNWidgets(2));
  });

  testWidgets('AppFab keeps its tooltip as label and scales by spec', (
    tester,
  ) async {
    var pressed = 0;
    await _pump(
      tester,
      Center(
        child: AppFab(
          icon: const Icon(Icons.add),
          tooltip: 'Quick add task',
          onPressed: () => pressed++,
        ),
      ),
      reduceMotion: true,
    );
    expect(find.byTooltip('Quick add task'), findsOneWidget);
    await tester.tap(find.byTooltip('Quick add task'));
    expect(pressed, 1);
    expect(
      tester.getSize(find.byType(M3EFab)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('theme exposes emphasized hero text above regular weight', (
    tester,
  ) async {
    final theme = buildTheme(
      brightness: Brightness.light,
      contrast: AppContrast.standard,
      density: DensityLevel.comfortable,
      reduceMotion: false,
    );
    final hero = theme.extension<AppEmphasizedText>()!.textTheme;
    expect(hero.headlineSmall!.fontSize, 24);
    expect(
      hero.headlineSmall!.fontWeight!.value,
      greaterThan(theme.textTheme.headlineSmall!.fontWeight!.value),
    );
    expect(hero.titleLarge!.fontFamily, theme.textTheme.titleLarge!.fontFamily);
    expect(theme.navigationBarTheme.height, 64);
  });
}
