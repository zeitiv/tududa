import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/motion.dart';

/// Shows [builder] in a Material 3 Expressive modal bottom sheet: drag
/// handle, 28dp top corners, `surfaceContainerHigh` and a spring entrance.
///
/// With reduce motion the sheet appears without the route slide and without
/// the spring entrance. Content is laid out edge to edge (list tiles keep
/// their own 16dp insets); only a small bottom gap is added.
Future<T?> showTaskSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  EdgeInsetsGeometry padding = const EdgeInsets.only(bottom: 8),
}) {
  final motion = AppMotion.of(context);
  return showM3EModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: motion.reduced ? AnimationStyle.noAnimation : null,
    builder: (ctx) => M3EBottomSheet(
      animateEntrance: !motion.reduced,
      style: M3EBottomSheetStyle(motion: motion.spatialDefault),
      padding: padding,
      child: builder(ctx),
    ),
  );
}

/// The M3E bottom-sheet drag handle (32 x 4dp, `onSurfaceVariant` at 40 %),
/// for sheet surfaces that are not shown through [showTaskSheet].
class TaskSheetDragHandle extends StatelessWidget {
  const TaskSheetDragHandle({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Container(
          width: 32,
          height: 4,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.onSurfaceVariant
                .withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    ),
  );
}
