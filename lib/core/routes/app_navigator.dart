import 'package:flutter/widgets.dart';
import 'package:tabib_app/core/routes/routes.dart';

/// Global navigator access for code that runs outside a widget (e.g. the
/// incoming-call manager reacting to a socket event on any screen).
class AppNavigator {
  AppNavigator._();

  static final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();

  static final CallRouteObserver callRoutes = CallRouteObserver();

  static NavigatorState? get state => key.currentState;
}

/// Tracks whether an active call screen is open, so an incoming call can be
/// declined as "busy" instead of stacking a ringing screen on top of a call.
class CallRouteObserver extends NavigatorObserver {
  int _activeCalls = 0;

  bool get inCall => _activeCalls > 0;

  bool _isCall(Route<dynamic>? route) =>
      route?.settings.name == AppRoutes.videoCallView;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isCall(route)) _activeCalls++;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isCall(route)) _decrement();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isCall(route)) _decrement();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (_isCall(oldRoute)) _decrement();
    if (_isCall(newRoute)) _activeCalls++;
  }

  void _decrement() {
    if (_activeCalls > 0) _activeCalls--;
  }
}
