import 'package:flutter/material.dart';
import 'logger.dart';

class AppNavigatorObserver extends NavigatorObserver {
  static final AppNavigatorObserver instance = AppNavigatorObserver._();
  AppNavigatorObserver._();

  final List<String> _stackNames = [];

  String _formatRoute(Route<dynamic>? route) {
    if (route == null) return 'None';
    final name = route.settings.name;
    if (name != null && name.isNotEmpty) return name;
    return route.runtimeType.toString();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    final name = _formatRoute(route);
    _stackNames.add(name);
    AppLogger.d(
      '➡️ [NAV PUSH] Opened: $name | Stack Depth: ${_stackNames.length} | Active Stack: ${_stackNames.join(" -> ")}',
    );
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    final name = _formatRoute(route);
    if (_stackNames.isNotEmpty) {
      _stackNames.removeLast();
    }
    AppLogger.d(
      '⬅️ [NAV POP] Popped: $name | Stack Depth: ${_stackNames.length} | Active Stack: ${_stackNames.join(" -> ")}',
    );
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    final oldName = _formatRoute(oldRoute);
    final newName = _formatRoute(newRoute);
    if (_stackNames.isNotEmpty) {
      _stackNames.removeLast();
    }
    _stackNames.add(newName);
    AppLogger.d(
      '🔄 [NAV REPLACE] Replaced: $oldName -> $newName | Stack Depth: ${_stackNames.length} | Active Stack: ${_stackNames.join(" -> ")}',
    );
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    final name = _formatRoute(route);
    _stackNames.remove(name);
    AppLogger.d(
      '❌ [NAV REMOVE] Removed: $name | Stack Depth: ${_stackNames.length} | Active Stack: ${_stackNames.join(" -> ")}',
    );
  }
}
