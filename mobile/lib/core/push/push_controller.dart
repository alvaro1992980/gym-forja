import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/admin/checkins/presentation/live_checkins_providers.dart';
import '../../features/admin/members/presentation/members_providers.dart';
import '../../features/admin/reports/presentation/reports_providers.dart';
import '../../features/member/home/presentation/member_home_providers.dart';
import '../../features/notifications/data/notifications_repository.dart';
import '../../features/notifications/presentation/inbox_providers.dart';
import '../auth/session_controller.dart';
import '../models/enums.dart';
import '../network/api_exception.dart';
import '../router/app_router.dart';
import '../utils/preferences.dart';
import 'notification_routing.dart';
import 'push_permission_dialog.dart';
import 'push_service.dart';
import 'push_token.dart';

part 'push_controller.g.dart';

/// Push notifications on the device (section 9.8):
///  - after login, a short explanation and then the system permission
///    request (asked once per install);
///  - registers the FCM token (`POST /me/devices`) on login and on refresh;
///  - foreground pushes show an in-app banner and refresh the inbox badge;
///  - taps (background, terminated or banner) open the screen from `data`.
/// The state is whether push works on this build (Firebase configured).
@Riverpod(keepAlive: true)
class PushController extends _$PushController {
  static const askedKey = 'push.permissionAsked';

  /// Two opens of the same notification closer than this are one tap
  /// (some Android builds deliver the open event twice).
  static const duplicateOpenWindow = Duration(seconds: 3);

  Map<String, String>? _pending;
  final _subs = <StreamSubscription<Object?>>[];
  bool _initialized = false;
  String? _registeredFor;
  AppLifecycleListener? _lifecycle;
  String? _lastOpenedKey;
  DateTime? _lastOpenedAt;

  PushService get _push => ref.read(pushServiceProvider);

  @override
  bool build() {
    // Pushes that arrived while the app was in the background (or that the
    // OS delivered late) change the badge and the visible data: reload them
    // when the app comes back (QA 2026-12-01 #8, #12).
    _lifecycle = AppLifecycleListener(onResume: _refreshAfterPush);
    ref.onDispose(() {
      _lifecycle?.dispose();
      for (final s in _subs) {
        unawaited(s.cancel());
      }
    });
    ref.listen(sessionControllerProvider, (_, s) => unawaited(_onSession(s)));
    unawaited(_init());
    return false;
  }

  Future<void> _init() async {
    await _push.init();
    _initialized = true;
    if (!ref.mounted) return;
    state = _push.available;
    if (_push.available) {
      _subs
        ..add(_push.foreground.listen(_onForeground))
        ..add(_push.opened.listen(open))
        ..add(_push.tokenRefresh.listen((t) => unawaited(_register(t))));
      _pending = await _push.launchData();
    }
    await _onSession(ref.read(sessionControllerProvider));
  }

  CurrentRole? get _role {
    final s = ref.read(sessionControllerProvider);
    return s is SessionSignedIn && !s.user.mustChangePassword
        ? CurrentRole(s.user.id, s.user.role)
        : null;
  }

  Future<void> _onSession(SessionState session) async {
    if (!_initialized) return;
    final role = _role;
    if (role == null) {
      _registeredFor = null;
      ref.read(registeredPushTokenProvider.notifier).set(null);
      return;
    }
    // Let the router replace the splash/login page with the role home first:
    // a dialog or route added before that would be dropped with the old page.
    await SchedulerBinding.instance.endOfFrame;
    await SchedulerBinding.instance.endOfFrame;
    if (!ref.mounted) return;
    if (_registeredFor != role.userId) {
      _registeredFor = role.userId;
      await _setUp();
    }
    final pending = _pending;
    if (pending != null) {
      _pending = null;
      open(pending);
    }
  }

  Future<void> _setUp() async {
    // Kiosk accounts never receive notifications (section 7), so don't ask
    // for the permission or register the device (QA 2026-12-01 #2).
    if (!_push.available || _role?.role == Role.kiosk) return;
    var permission = await _push.permission();
    if (permission == PushPermission.notDetermined) {
      final prefs = ref.read(preferencesProvider);
      if (await prefs.getBool(askedKey) ?? false) return;
      await prefs.setBool(askedKey, true);
      final accepted = await showPushExplanation();
      if (!accepted) return;
      permission = await _push.requestPermission();
    }
    if (permission != PushPermission.granted) return;
    final token = await _push.token();
    if (token != null) await _register(token);
  }

  Future<void> _register(String token) async {
    if (_role == null) return;
    try {
      await ref
          .read(notificationsRepositoryProvider)
          .registerDevice(token, _push.platform);
      ref.read(registeredPushTokenProvider.notifier).set(token);
    } on ApiException {
      // Retried on the next login or token refresh.
    }
  }

  void _onForeground(PushMessage message) {
    unawaited(_push.showBanner(message));
    _refreshAfterPush();
  }

  /// Reloads what a push may have changed: the badge, the inbox and the
  /// role's home data. Providers nobody watches reload when next shown.
  void _refreshAfterPush() {
    final role = _role?.role;
    if (role == null) return;
    ref
      ..invalidate(unreadCountProvider)
      ..invalidate(inboxProvider);
    switch (role) {
      case Role.member:
        ref.invalidate(memberHomeProvider);
      case Role.admin:
        ref
          ..invalidate(recentCheckinsProvider)
          ..invalidate(dashboardStatsProvider);
      case Role.trainer || Role.kiosk:
    }
  }

  /// Opens the screen for a notification's [data] (also used by the
  /// inbox). Before login it waits until the user is signed in.
  ///
  /// [fromInbox]: the inbox already marked it read, and Back should return
  /// to the inbox, so the target is pushed on top of it.
  void open(Map<String, dynamic> data, {bool fromInbox = false}) {
    final role = _role;
    if (role == null) {
      _pending = data.map((k, v) => MapEntry(k, '$v'));
      return;
    }
    if (_isDuplicateOpen(data)) return;
    final id = data['notificationId'];
    if (id is String && !fromInbox) unawaited(_markRead(id));
    // The screen opens with the data the push is about (QA 2026-12-01 #9).
    _refreshAfterPush();
    final target = targetFor(role.role, data);
    if (target.location.startsWith('/admin/members/')) {
      ref.invalidate(memberDetailProvider(target.location.split('/').last));
    }
    if (target.membersFilter case final filter?) {
      ref.read(memberFiltersControllerProvider.notifier).show(filter);
    }
    final router = ref.read(routerProvider);
    final home = Routes.homeFor(role.role);
    if (fromInbox && target.location.startsWith('/admin/members/')) {
      unawaited(router.push(target.location));
      return;
    }
    router.go(home);
    if (target.location != home) {
      if (target.location.startsWith('/admin/members/')) {
        unawaited(router.push(target.location));
      } else {
        router.go(target.location);
      }
    }
  }

  bool _isDuplicateOpen(Map<String, dynamic> data) {
    final key = '${data['notificationId'] ?? data}';
    final now = DateTime.now();
    final last = _lastOpenedAt;
    final duplicate =
        key == _lastOpenedKey &&
        last != null &&
        now.difference(last) < duplicateOpenWindow;
    _lastOpenedKey = key;
    _lastOpenedAt = now;
    return duplicate;
  }

  Future<void> _markRead(String id) async {
    try {
      await ref.read(notificationsRepositoryProvider).markRead(id);
      ref.invalidate(unreadCountProvider);
    } on ApiException {
      // Best effort.
    }
  }
}

class CurrentRole {
  const CurrentRole(this.userId, this.role);
  final String userId;
  final Role role;
}
