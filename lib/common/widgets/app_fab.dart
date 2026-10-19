import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/motion.dart';

/// The screen's single primary action as an M3E FAB (56dp, primary
/// container, press-scale spring; no scaling with reduce motion).
///
/// [tooltip] doubles as the accessibility label. Use one FAB per screen.
class AppFab extends StatelessWidget {
  const AppFab({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final Widget icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    // M3EFab's tooltip does not label the button node itself; merge an
    // explicit label so screen readers announce the action.
    return MergeSemantics(
      child: Semantics(
        label: tooltip,
        child: M3EFab(
          icon: icon,
          tooltip: tooltip,
          onPressed: onPressed,
          decoration: M3EFabDecoration(
            pressedScale: motion.pressedScale(0.95),
            motion: motion.spatial,
          ),
        ),
      ),
    );
  }
}

/// Extended (icon + label) M3E FAB for screens whose primary action benefits
/// from a visible label (e.g. "New project"). Same motion rules as [AppFab].
class AppExtendedFab extends StatelessWidget {
  const AppExtendedFab({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final Widget icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    // At very large text sizes the label no longer fits next to the icon;
    // collapse to the icon-only FAB (labelled for screen readers) instead
    // of overflowing.
    final collapsed = MediaQuery.textScalerOf(context).scale(14) > 14 * 1.5;
    final fab = M3EExtendedFab(
      icon: icon,
      label: label,
      extended: !collapsed,
      onPressed: onPressed,
      decoration: M3EFabDecoration(
        pressedScale: motion.pressedScale(),
        motion: motion.spatial,
      ),
    );
    if (!collapsed) return fab;
    return MergeSemantics(
      child: Semantics(
        label: label,
        child: Tooltip(message: label, child: fab),
      ),
    );
  }
}
