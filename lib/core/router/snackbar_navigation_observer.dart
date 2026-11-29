import 'package:material_ui/material_ui.dart';

/// Removes the current and queued snackbars without waiting for an exit
/// animation, so they cannot overlay the next route.
void dismissSnackBars(BuildContext context) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..clearSnackBars()
    ..removeCurrentSnackBar();
}

/// Clears transient snackbars when the active navigator route changes.
///
/// GoRouter forwards its root observers to shell branch navigators while
/// `StatefulShellRoute.notifyRootObserver` is enabled (the default).
class SnackBarNavigationObserver extends NavigatorObserver {
  void _dismissSnackBars() {
    final context = navigator?.context;
    if (context == null) return;
    // Navigator emits these callbacks during its build. ScaffoldMessenger
    // updates state while removing a snackbar, so wait until this frame ends.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) dismissSnackBars(context);
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _dismissSnackBars();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _dismissSnackBars();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _dismissSnackBars();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _dismissSnackBars();
  }
}
