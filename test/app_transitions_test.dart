import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tududa/app.dart';
import 'package:tududa/core/db/app_database.dart';
import 'package:tududa/settings/providers/settings_provider.dart';

void main() {
  Future<void> pumpApp(
    WidgetTester tester, {
    required bool reduceMotion,
  }) async {
    SharedPreferences.setMockInitialValues({'app_reduce_motion': reduceMotion});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const TududiApp(),
      ),
    );
    await tester.pump();
  }

  Future<void> unmountApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('reduce motion sets zero theme animation duration', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, reduceMotion: true);
    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeAnimationDuration, Duration.zero);
    await unmountApp(tester);
  });

  testWidgets('normal motion keeps default theme animation duration', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, reduceMotion: false);
    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeAnimationDuration, kThemeAnimationDuration);
    await unmountApp(tester);
  });

  testWidgets('reduce motion propagates to MediaQuery disableAnimations', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, reduceMotion: true);
    final context = tester.element(find.byType(Navigator).first);
    expect(MediaQuery.disableAnimationsOf(context), isTrue);
    await unmountApp(tester);
  });
}
