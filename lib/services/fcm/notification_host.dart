import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/orders/order_repository.dart';
import '../../core/router/app_routes.dart';
import '../../core/router/route_guard.dart';
import '../../features/auth/auth_controller.dart';
import 'notification_coordinator.dart';
import 'push_notification_service.dart';

/// Lives above routed screens so a banner survives navigation and locale changes.
class NotificationHost extends StatefulWidget {
  const NotificationHost({
    super.key,
    required this.service,
    required this.auth,
    required this.orders,
    required this.router,
    required this.child,
  });
  final PushNotificationService service;
  final AuthController auth;
  final OrderRepository orders;
  final GoRouter router;
  final Widget child;
  @override
  State<NotificationHost> createState() => _NotificationHostState();
}

class _NotificationHostState extends State<NotificationHost> {
  late final _coordinator = NotificationCoordinator(
    orders: widget.orders,
    navigate: _navigate,
    unavailable: _unavailable,
  );
  StreamSubscription<PushMessage>? _foreground;
  StreamSubscription<PushMessage>? _opened;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _coordinator.addListener(_changed);
    widget.auth.addListener(_sessionChanged);
    _foreground = widget.service.foreground.listen(
      _coordinator.receive,
      onError: (Object _) {},
    );
    _opened = widget.service.opened.listen(
      _coordinator.open,
      onError: (Object _) {},
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sessionChanged();
      unawaited(_initial());
    });
  }

  Future<void> _initial() async {
    try {
      final message = await widget.service.initialMessage();
      if (mounted && message != null) await _coordinator.open(message);
    } catch (_) {}
  }

  void _sessionChanged() {
    // Let GoRouter apply its session redirect before resolving a queued tap.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _coordinator.setSession(widget.auth.session);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _changed() {
    if (!mounted) return;
    _dismissTimer?.cancel();
    if (_coordinator.banner != null) {
      _dismissTimer = Timer(const Duration(seconds: 8), _coordinator.dismiss);
    }
    setState(() {});
  }

  void _unavailable() {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).trackingUnavailable)),
    );
  }

  void _navigate(NotificationTarget target) {
    final router = widget.router;
    if (target.kind == NotificationTargetKind.vendorStatus) {
      router.go(homePathFor(widget.auth.session));
      return;
    }
    final cook = target.kind == NotificationTargetKind.cookOrder;
    final path = cook
        ? '/cook/orders/${target.orderId}'
        : '/orders/${target.orderId}';
    if (router.routerDelegate.currentConfiguration.last.matchedLocation ==
        path) {
      return;
    }
    router.go(cook ? AppPaths.cookDashboard : AppPaths.customerHome);
    unawaited(router.push<void>(path));
  }

  @override
  void dispose() {
    widget.auth.removeListener(_sessionChanged);
    unawaited(_foreground?.cancel());
    unawaited(_opened?.cancel());
    _dismissTimer?.cancel();
    _coordinator.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final intent = _coordinator.banner;
    final l = AppLocalizations.of(context);
    return Stack(
      children: [
        widget.child,
        if (intent != null)
          PositionedDirectional(
            top: 0,
            start: 12,
            end: 12,
            child: SafeArea(
              child: Material(
                key: const Key('notification-banner'),
                elevation: 8,
                borderRadius: BorderRadius.circular(16),
                color: Theme.of(context).colorScheme.surfaceContainerHigh,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              intent.message.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(intent.message.body),
                          ],
                        ),
                      ),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        children: [
                          TextButton(
                            key: const Key('notification-dismiss'),
                            onPressed: _coordinator.dismiss,
                            child: Text(l.close),
                          ),
                          FilledButton(
                            key: const Key('notification-view'),
                            onPressed: () => _coordinator.open(intent.message),
                            child: Text(l.notificationView),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
