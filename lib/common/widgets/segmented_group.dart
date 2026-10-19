import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/motion.dart';

/// Geometry of the app's M3E segmented (grouped) lists: separate rounded
/// containers with a small gap, large outer corners on the first/last item
/// and small inner corners.
abstract final class SegmentedListStyle {
  /// Corner radius of the group's outer corners.
  static const double outerRadius = 20;

  /// Corner radius between adjoining items.
  static const double innerRadius = 4;

  /// Gap between items.
  static const double gap = 2;

  /// Item surface colour.
  static Color color(BuildContext context) =>
      Theme.of(context).colorScheme.surfaceContainer;
}

/// A titled M3E segmented group of rows (settings, "more" menus, small
/// lists). Children are usually [ListTile]s / [SwitchListTile]s that keep
/// their own `onTap`, semantics and keys; the group only provides the
/// rounded, gapped containers (ink is clipped to each container).
///
/// Hide a child without breaking the corner radii with [isVisible].
class SegmentedGroup extends StatelessWidget {
  const SegmentedGroup({
    super.key,
    this.title,
    required this.children,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
    this.isVisible,
  });

  /// Optional section header shown above the group.
  final String? title;
  final List<Widget> children;
  final EdgeInsetsGeometry margin;
  final bool Function(int index)? isVisible;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final group = M3ESegmentedColumn(
      outerRadius: SegmentedListStyle.outerRadius,
      innerRadius: SegmentedListStyle.innerRadius,
      gap: SegmentedListStyle.gap,
      color: SegmentedListStyle.color(context),
      padding: EdgeInsets.zero,
      margin: margin,
      isVisible: isVisible,
      motion: motion.spatial,
      pressedMotion: motion.spatial,
      children: children,
    );
    final clipped = _rectInk(group);
    if (title == null) return clipped;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SegmentedGroupHeader(title: title!),
        clipped,
      ],
    );
  }
}

/// Section header above a [SegmentedGroup]: `labelLarge` in primary, as in
/// M3 settings lists. Marked as a semantic header.
class SegmentedGroupHeader extends StatelessWidget {
  const SegmentedGroupHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 8),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

/// Lazy sliver variant for long data lists (projects, areas): each item is
/// built on demand. When [onTap] is set the whole segment is the tap target
/// and its corners morph on press (skipped with reduce motion); leave it null
/// when the child handles taps itself (e.g. a [ListTile] with menus).
class SliverSegmentedList extends StatelessWidget {
  const SliverSegmentedList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.onTap,
    this.semanticLabelBuilder,
    this.padding = EdgeInsets.zero,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final void Function(int index)? onTap;
  final String Function(int index)? semanticLabelBuilder;

  /// Inner padding of every segment.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    return _rectInk(
      SliverM3ESegmentedList(
        itemCount: itemCount,
        itemBuilder: itemBuilder,
        outerRadius: SegmentedListStyle.outerRadius,
        innerRadius: SegmentedListStyle.innerRadius,
        gap: SegmentedListStyle.gap,
        color: SegmentedListStyle.color(context),
        padding: padding,
        onTap: onTap,
        semanticLabelBuilder: semanticLabelBuilder,
        pressedRadius: onTap == null || motion.reduced
            ? null
            : SegmentedListStyle.outerRadius,
        motion: motion.spatial,
        pressedMotion: motion.spatial,
      ),
    );
  }
}

/// List tiles inside a segment draw rectangular ink; the segment container
/// clips it to the segment's own corners.
Widget _rectInk(Widget child) =>
    ListTileTheme.merge(shape: const RoundedRectangleBorder(), child: child);
