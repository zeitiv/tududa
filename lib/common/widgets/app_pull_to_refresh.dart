import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/motion.dart';
import '../../l10n/l10n_ext.dart';

/// Standard M3E pull-to-refresh for every list screen; replaces
/// `RefreshIndicator`.
///
/// Wraps [M3EPullToRefreshIndicator]: the list is pushed down and a contained
/// shape-morphing loading indicator appears while [onRefresh] runs.
///
/// * Reduce motion (`MediaQuery.disableAnimations`, which includes the app
///   setting): critically damped retract (no spring overshoot) and a static
///   shape while refreshing. While dragging, the shape still tracks the
///   finger (direct manipulation, not decorative motion).
/// * No haptics (the M3E guidance reserves haptics for meaningful actions,
///   never scrolling).
/// * The indicator is labelled with the localized "Loading" string.
///
/// [child] must be a vertical scrollable that can always scroll
/// (`AlwaysScrollableScrollPhysics`), and this widget needs a bounded
/// height (it lays the header and [child] out in a `Column`).
class AppPullToRefresh extends StatelessWidget {
  const AppPullToRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.edgeOffset = 0,
    this.notificationPredicate,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  /// Extra space above the indicator (e.g. below a pinned header).
  final double edgeOffset;

  /// Which scroll notifications drive the gesture; defaults to depth 0.
  final bool Function(ScrollNotification)? notificationPredicate;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final label = context.l10n.asyncStateLoading;
    return M3EPullToRefreshIndicator(
      onRefresh: onRefresh,
      edgeOffset: edgeOffset,
      notificationPredicate: notificationPredicate,
      springMotion: motion.spatialDefault,
      hapticFeedback: M3EHapticFeedback.none,
      indicatorBuilder: (context, progress, refreshing) {
        final indicator = M3EContainedLoadingIndicator(
          width: 48,
          height: 48,
          // Follows the finger while pulling; morphs while refreshing unless
          // motion is reduced.
          progress: refreshing ? (motion.reduced ? 0.0 : null) : progress,
          semanticsLabel: label,
        );
        return indicator;
      },
      child: child,
    );
  }
}
