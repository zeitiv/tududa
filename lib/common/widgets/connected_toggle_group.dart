import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/motion.dart';

/// One option of a [ConnectedToggleGroup].
@immutable
class ToggleOption<T> {
  const ToggleOption({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// M3E *connected button group* for single selection; replaces
/// `SegmentedButton` (Material 3 Expressive). Tonal style, so it never
/// competes with the screen's one filled primary action.
///
/// * 48dp tall (minimum touch target); fills the available width with equal
///   segments when [expand] is true.
/// * Selection cannot be cleared: tapping the selected option keeps it.
/// * Inner corners squish on press and the selected segment morphs to a
///   pill (m3e spring); with reduce motion the springs are critically damped.
///
/// Built from m3e's public [M3EToggleButton] in connected mode rather than
/// `M3EToggleButtonGroup`: the group renders an invisible measuring copy of
/// every button that stays keyboard-focusable, so Tab visited each segment
/// twice.
class ConnectedToggleGroup<T> extends StatelessWidget {
  const ConnectedToggleGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.expand = true,
    this.semanticLabel,
  });

  final List<ToggleOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool expand;

  /// Label of the whole group for screen readers.
  final String? semanticLabel;

  /// Gap between connected segments (M3E connected button group).
  static const double gap = 2;
  static const double height = 48;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);

    Widget row(double? width) {
      final size = M3EButtonSize.fromBase(
        M3EButtonSize.sm,
        height: height,
        width: width,
      );
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: gap),
            M3EToggleButton(
              style: M3EButtonStyle.tonal,
              size: size,
              isGroupConnected: true,
              isFirstInGroup: i == 0,
              isLastInGroup: i == options.length - 1,
              checked: options[i].value == selected,
              decoration: M3EToggleButtonDecoration(motion: motion.spatial),
              icon: options[i].icon == null ? null : Icon(options[i].icon),
              label: Text(
                options[i].label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onCheckedChange: (checked) {
                if (checked) onChanged(options[i].value);
              },
            ),
          ],
        ],
      );
    }

    final group = !expand
        ? row(null)
        : LayoutBuilder(
            builder: (context, c) {
              if (!c.hasBoundedWidth) return row(null);
              final w =
                  (c.maxWidth - gap * (options.length - 1)) / options.length;
              return row(w.floorToDouble());
            },
          );
    return Semantics(container: true, label: semanticLabel, child: group);
  }
}
