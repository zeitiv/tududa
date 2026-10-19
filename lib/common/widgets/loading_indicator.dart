import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/motion.dart';
import '../../l10n/l10n_ext.dart';

/// The app's M3E loading indicator (shape-morphing) for short indeterminate
/// waits: screen and section loading.
///
/// * [contained] draws the indicator inside a `primaryContainer` circle; use
///   it on top of content (overlays, pull-to-refresh). Bare otherwise.
/// * With reduce motion the shape is drawn static (no morph, no rotation).
/// * Do **not** use it inside buttons or text fields — keep a small
///   `CircularProgressIndicator(strokeWidth: 2)` there.
///
/// Announces [semanticsLabel] (defaults to the localized "Loading").
class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({
    super.key,
    this.contained = false,
    this.size = 48,
    this.semanticsLabel,
  });

  final bool contained;

  /// Outer size in logical pixels (M3E default 48).
  final double size;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.of(context).reduced;
    final label = semanticsLabel ?? context.l10n.asyncStateLoading;
    // A determinate value renders one static shape: no ticker, no timer.
    final double? still = reduced ? 0.0 : null;
    if (contained) {
      return M3EContainedLoadingIndicator(
        width: size,
        height: size,
        progress: still,
        semanticsLabel: label,
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return M3ELoadingIndicator(
      value: still,
      color: scheme.primary,
      constraints: BoxConstraints.tightFor(width: size, height: size),
      semanticsLabel: label,
    );
  }
}
