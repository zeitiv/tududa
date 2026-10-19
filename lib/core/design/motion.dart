import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';

/// Spring settings for m3e_core components that honour reduce motion.
///
/// The app folds its own "reduce motion" setting and the OS setting into
/// `MediaQuery.disableAnimations` (see `TududiApp`), so this is the single
/// source of truth. With reduce motion on, springs are critically damped
/// (no overshoot) and press scaling / shape morphing should be skipped.
@immutable
class AppMotion {
  const AppMotion._(this.reduced);

  /// Reads the current reduce-motion state from [context].
  factory AppMotion.of(BuildContext context) =>
      AppMotion._(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  /// Whether motion should be reduced.
  final bool reduced;

  /// Spatial spring for position/size/shape changes (bouncy when allowed).
  M3EMotion get spatial =>
      reduced ? M3EMotion.standardEffectsFast : M3EMotion.expressiveSpatialFast;

  /// Default spatial spring for larger moves (sheets, pull-to-refresh retract).
  M3EMotion get spatialDefault => reduced
      ? M3EMotion.standardEffectsFast
      : M3EMotion.expressiveSpatialDefault;

  /// Effects spring (colour/opacity); never overshoots.
  M3EMotion get effects => M3EMotion.standardEffectsFast;

  /// Scale applied to pressed content, `null` = component default.
  /// Returns `1.0` (no scaling) when motion is reduced.
  double? pressedScale([double normal = 0.97]) => reduced ? 1.0 : normal;
}
