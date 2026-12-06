import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/supa.dart';
import 'demo/demo_data.dart';
import 'features/auth/login_page.dart';
import 'features/chat/channel_page.dart';
import 'features/chat/channels_page.dart';
import 'features/home/shell.dart';
import 'features/orders/order_detail_page.dart';
import 'features/orders/order_form_page.dart';
import 'features/orders/orders_page.dart';
import 'features/team/team_page.dart';

class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh() {
    _sub = supa.auth.onAuthStateChange.listen((_) => notifyListeners());
  }
  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh();
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/chat',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loggedIn = demoMode || supa.auth.currentSession != null;
      final atLogin = state.matchedLocation == '/login';
      if (!loggedIn) return atLogin ? null : '/login';
      if (atLogin) return '/chat';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                path: '/chat',
                builder: (_, _) => const ChannelsPage(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, s) => ChannelPage(channelId: int.parse(s.pathParameters['id']!)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                path: '/orders',
                builder: (_, _) => const OrdersPage(),
                routes: [
                  GoRoute(path: 'new', builder: (_, _) => const OrderFormPage()),
                  GoRoute(
                    path: ':id',
                    builder: (_, s) => OrderDetailPage(orderId: int.parse(s.pathParameters['id']!)),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (_, s) => OrderFormPage(orderId: int.parse(s.pathParameters['id']!)),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            preload: true,
            routes: [GoRoute(path: '/team', builder: (_, _) => const TeamPage())],
          ),
        ],
      ),
    ],
  );
});
