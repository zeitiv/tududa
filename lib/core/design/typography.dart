import 'package:m3e_core/m3e_core.dart' show M3ETypography;
import 'package:material_ui/material_ui.dart';

/// Bundled variable Inter (wght axis). CJK glyphs fall back to the system font.
const String kFontFamily = 'Inter';

TextStyle _inter(TextStyle? s) {
  if (s == null) return const TextStyle(fontFamily: kFontFamily);
  final w = s.fontWeight ?? FontWeight.w400;
  return s.copyWith(
    fontFamily: kFontFamily,
    fontVariations: [FontVariation('wght', w.value.toDouble())],
  );
}

/// Material 2021 type scale in Inter, coloured for [brightness].
TextTheme buildTextTheme(Brightness brightness, {Color? color}) {
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
  ).textTheme.apply(displayColor: color, bodyColor: color);
  return TextTheme(
    displayLarge: _inter(base.displayLarge),
    displayMedium: _inter(base.displayMedium),
    displaySmall: _inter(base.displaySmall),
    headlineLarge: _inter(base.headlineLarge),
    headlineMedium: _inter(base.headlineMedium),
    headlineSmall: _inter(
      base.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
    ),
    titleLarge: _inter(base.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
    titleMedium: _inter(
      base.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    ),
    titleSmall: _inter(base.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
    bodyLarge: _inter(base.bodyLarge),
    bodyMedium: _inter(base.bodyMedium),
    bodySmall: _inter(base.bodySmall),
    labelLarge: _inter(base.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
    labelMedium: _inter(
      base.labelMedium?.copyWith(fontWeight: FontWeight.w500),
    ),
    labelSmall: _inter(base.labelSmall?.copyWith(fontWeight: FontWeight.w500)),
  );
}

/// Material 3 Expressive *emphasized* type scale for [regular], in Inter.
///
/// Sizes and line heights follow the M3E emphasized spec (via
/// [M3ETypography.emphasized]); each role is at least one weight step above
/// its regular counterpart so the emphasis stays visible with Inter, whose
/// regular titles are already semi-bold. Only the `wght` axis is kept (Inter
/// has no `opsz`/`ROND`).
TextTheme buildEmphasizedTextTheme(TextTheme regular) {
  final e = M3ETypography.emphasized(regular);
  TextStyle? fix(TextStyle? emph, TextStyle? reg) {
    if (emph == null) return null;
    final regW = (reg?.fontWeight ?? FontWeight.w400).value;
    final emphW = (emph.fontWeight ?? FontWeight.w500).value;
    final w = emphW > regW ? emphW : (regW + 100).clamp(100, 900);
    return emph.copyWith(
      fontFamily: kFontFamily,
      fontWeight: FontWeight.values[(w ~/ 100) - 1],
      fontVariations: [FontVariation('wght', w.toDouble())],
    );
  }

  return TextTheme(
    displayLarge: fix(e.displayLarge, regular.displayLarge),
    displayMedium: fix(e.displayMedium, regular.displayMedium),
    displaySmall: fix(e.displaySmall, regular.displaySmall),
    headlineLarge: fix(e.headlineLarge, regular.headlineLarge),
    headlineMedium: fix(e.headlineMedium, regular.headlineMedium),
    headlineSmall: fix(e.headlineSmall, regular.headlineSmall),
    titleLarge: fix(e.titleLarge, regular.titleLarge),
    titleMedium: fix(e.titleMedium, regular.titleMedium),
    titleSmall: fix(e.titleSmall, regular.titleSmall),
    bodyLarge: fix(e.bodyLarge, regular.bodyLarge),
    bodyMedium: fix(e.bodyMedium, regular.bodyMedium),
    bodySmall: fix(e.bodySmall, regular.bodySmall),
    labelLarge: fix(e.labelLarge, regular.labelLarge),
    labelMedium: fix(e.labelMedium, regular.labelMedium),
    labelSmall: fix(e.labelSmall, regular.labelSmall),
  );
}

/// Theme extension carrying the emphasized type scale.
///
/// Use it **only for hero moments** (top-level screen titles such as
/// "Today", big counts, empty-state headlines) via [EmphasizedTextContext];
/// body text stays on the regular [ThemeData.textTheme].
@immutable
class AppEmphasizedText extends ThemeExtension<AppEmphasizedText> {
  const AppEmphasizedText(this.textTheme);

  final TextTheme textTheme;

  @override
  AppEmphasizedText copyWith({TextTheme? textTheme}) =>
      AppEmphasizedText(textTheme ?? this.textTheme);

  @override
  AppEmphasizedText lerp(AppEmphasizedText? other, double t) => other == null
      ? this
      : AppEmphasizedText(TextTheme.lerp(textTheme, other.textTheme, t));
}

extension EmphasizedTextContext on BuildContext {
  /// Emphasized (M3E) text theme for hero moments. Falls back to computing
  /// it from the current theme when the extension is missing (tests).
  ///
  /// Typical uses: `AppBar(titleTextStyle: context.heroText.headlineSmall)`
  /// on top-level tab screens, `heroText.titleLarge` for empty-state titles,
  /// `heroText.displaySmall` for big counts.
  TextTheme get heroText {
    final theme = Theme.of(this);
    return theme.extension<AppEmphasizedText>()?.textTheme ??
        buildEmphasizedTextTheme(theme.textTheme);
  }
}
