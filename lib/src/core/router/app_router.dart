import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/register_page.dart';
import '../../features/order/presentation/order_ticket_page.dart';
import '../../features/portfolio/application/portfolio_controller.dart';
import '../../features/shell/presentation/app_shell_page.dart';
import '../../features/splash/presentation/splash_page.dart';
import '../../features/stock_detail/presentation/stock_detail_page.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: SplashPage.route,
    routes: [
      GoRoute(
        path: SplashPage.route,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: LoginPage.route,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: RegisterPage.route,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: AppShellPage.route,
        builder: (context, state) => const AppShellPage(),
      ),
      GoRoute(
        path: StockDetailPage.route,
        builder: (context, state) {
          return StockDetailPage(
            symbol: state.pathParameters['symbol'] ?? '',
          );
        },
      ),
      GoRoute(
        path: OrderTicketPage.stockRoute,
        builder: (context, state) {
          final side = state.uri.queryParameters['side'] == 'sell'
              ? OrderSide.sell
              : OrderSide.buy;
          return OrderTicketPage(
            initialSymbol: state.pathParameters['symbol'],
            initialSide: side,
          );
        },
      ),
    ],
  );
});
