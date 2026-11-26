import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tududa/core/design/app_theme.dart';

void main() {
  group('page transitions theme', () {
    test('reduce motion uses zero-duration builder on every platform', () {
      final theme = buildTheme(
        brightness: Brightness.light,
        contrast: AppContrast.standard,
        density: DensityLevel.comfortable,
        reduceMotion: true,
      );

      final builders = theme.pageTransitionsTheme.builders;
      for (final platform in TargetPlatform.values) {
        final builder = builders[platform];
        expect(
          builder!.transitionDuration,
          Duration.zero,
          reason: 'forward duration on $platform',
        );
        expect(
          builder.reverseTransitionDuration,
          Duration.zero,
          reason: 'reverse duration on $platform',
        );
      }
    });

    test(
      'normal motion uses Material fade-forward and preserves native platforms',
      () {
        final theme = buildTheme(
          brightness: Brightness.light,
          contrast: AppContrast.standard,
          density: DensityLevel.comfortable,
          reduceMotion: false,
        );

        final builders = theme.pageTransitionsTheme.builders;
        const materialPlatforms = {
          TargetPlatform.android,
          TargetPlatform.linux,
          TargetPlatform.windows,
          TargetPlatform.fuchsia,
        };
        for (final platform in materialPlatforms) {
          final builder = builders[platform];
          expect(
            builder,
            isA<FadeForwardsPageTransitionsBuilder>(),
            reason: 'platform: $platform',
          );
          expect(
            (builder! as FadeForwardsPageTransitionsBuilder).backgroundColor,
            theme.colorScheme.surface,
            reason: 'background color on $platform',
          );
        }

        final defaultBuilders = const PageTransitionsTheme().builders;
        for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
          expect(
            builders[platform],
            same(defaultBuilders[platform]),
            reason: 'native transition should be preserved on $platform',
          );
        }
      },
    );

    testWidgets('route transition duration is zero under reduce motion', (
      WidgetTester tester,
    ) async {
      final theme = buildTheme(
        brightness: Brightness.light,
        contrast: AppContrast.standard,
        density: DensityLevel.comfortable,
        reduceMotion: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(body: Text('home')),
        ),
      );

      final navigator = Navigator.of(tester.element(find.text('home')));
      final route = MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('pushed')),
      );
      navigator.push(route);
      await tester.pump();

      expect(route.transitionDuration, Duration.zero);
      expect(route.reverseTransitionDuration, Duration.zero);
      expect(find.text('pushed'), findsOneWidget);
    });

    testWidgets('no-transitions builder renders the pushed page in one frame', (
      WidgetTester tester,
    ) async {
      final theme = buildTheme(
        brightness: Brightness.light,
        contrast: AppContrast.standard,
        density: DensityLevel.comfortable,
        reduceMotion: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(body: Text('home')),
        ),
      );

      final navigator = Navigator.of(tester.element(find.text('home')));
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('pushed')),
        ),
      );
      await tester.pump();

      expect(find.text('home'), findsNothing);
      expect(find.text('pushed'), findsOneWidget);
    });
  });

  group('reduce-motion token propagation', () {
    test('motion tokens are zero when reduce motion is enabled', () {
      final theme = buildTheme(
        brightness: Brightness.light,
        contrast: AppContrast.standard,
        density: DensityLevel.comfortable,
        reduceMotion: true,
      );
      final tokens = theme.extension<AppTokens>()!;
      expect(tokens.motionShort, Duration.zero);
      expect(tokens.motionMedium, Duration.zero);
      expect(tokens.motionLong, Duration.zero);
    });

    test('motion tokens are non-zero when reduce motion is disabled', () {
      final theme = buildTheme(
        brightness: Brightness.light,
        contrast: AppContrast.standard,
        density: DensityLevel.comfortable,
        reduceMotion: false,
      );
      final tokens = theme.extension<AppTokens>()!;
      expect(tokens.motionShort, isNot(Duration.zero));
      expect(tokens.motionMedium, isNot(Duration.zero));
      expect(tokens.motionLong, isNot(Duration.zero));
    });
  });

  group('elevation hierarchy', () {
    test('app bar scrolled and nav-bar use low elevation token', () {
      final theme = buildTheme(
        brightness: Brightness.light,
        contrast: AppContrast.standard,
        density: DensityLevel.comfortable,
        reduceMotion: false,
      );
      final tokens = theme.extension<AppTokens>()!;
      expect(theme.appBarTheme.scrolledUnderElevation, tokens.elevationLow);
      expect(theme.navigationBarTheme.elevation, tokens.elevationLow);
    });
  });
}
