import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_controller.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/setup_screen.dart';
import '../../features/more/more_screen.dart';
import '../../features/products/product_form_screen.dart';
import '../../features/products/product_list_screen.dart';
import '../widgets/main_shell.dart';
import '../widgets/placeholder_screen.dart';
import '../../features/stock/movement_history_screen.dart';
import '../../features/stock/stock_detail_screen.dart';
import '../../features/stock/stock_list_screen.dart';
import '../../features/cashier/cashier_screen.dart';
import '../../features/cashier/payment_screen.dart';
import '../../features/reports/report_screen.dart';
import '../../features/transactions/history_screen.dart';
import '../../features/transactions/receipt_screen.dart';
import '../../features/transactions/transaction_detail_screen.dart';
import '../../features/settings/change_password_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/cashier/order_screen.dart';

final _rootKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final loc = state.matchedLocation;

      if (auth.isLoading) return loc == '/splash' ? null : '/splash';

      switch (auth.value ?? AuthStatus.loggedOut) {
        case AuthStatus.needsSetup:
          return loc == '/setup' ? null : '/setup';
        case AuthStatus.loggedOut:
          return loc == '/login' ? null : '/login';
        case AuthStatus.loggedIn:
          const authPages = ['/login', '/setup', '/splash', '/'];
          return authPages.contains(loc) ? '/kasir' : null;
      }
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, __) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/setup', builder: (_, __) => const SetupScreen()),
      GoRoute(path: '/bayar', builder: (_, __) => const PaymentScreen()),
      GoRoute(path: '/pesanan', builder: (_, __) => const OrderScreen()),
      GoRoute(
        path: '/struk/:id',
        builder: (_, state) => ReceiptScreen(
          id: int.parse(state.pathParameters['id']!),
          fromCheckout: state.uri.queryParameters['baru'] == '1',
        ),
      ),
      GoRoute(
        path: '/transaksi/:id',
        builder: (_, state) =>
            TransactionDetailScreen(id: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(path: '/laporan', builder: (_, __) => const ReportScreen()),
      GoRoute(
        path: '/pengaturan',
        builder: (_, __) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'password',
            builder: (_, __) => const ChangePasswordScreen(),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/kasir',
                builder: (_, __) => const CashierScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/barang',
                builder: (_, __) => const ProductListScreen(),
                routes: [
                  // 'tambah' harus di atas ':id'
                  GoRoute(
                    path: 'tambah',
                    parentNavigatorKey: _rootKey, // tampil tanpa bottom nav
                    builder: (_, __) => const ProductFormScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: _rootKey,
                    builder: (_, state) => ProductFormScreen(
                      productId: int.parse(state.pathParameters['id']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/stok',
                builder: (_, __) => const StockListScreen(),
                routes: [
                  // 'riwayat' harus di atas ':id'
                  GoRoute(
                    path: 'riwayat',
                    parentNavigatorKey: _rootKey,
                    builder: (_, __) => const MovementHistoryScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: _rootKey,
                    builder: (_, state) => StockDetailScreen(
                      productId: int.parse(state.pathParameters['id']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/riwayat',
                builder: (_, __) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/lainnya', builder: (_, __) => const MoreScreen()),
            ],
          ),
        ],
      ),
    ],
  );
});
