import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../holdings/presentation/holdings_page.dart';
import '../../market/presentation/live_prices_page.dart';
import '../../order/presentation/order_ticket_page.dart';
import '../../watchlist/presentation/watchlist_page.dart';

class AppShellPage extends StatefulWidget {
  const AppShellPage({super.key});

  static const route = '/app';

  @override
  State<AppShellPage> createState() => _AppShellPageState();
}

class _AppShellPageState extends State<AppShellPage> {
  var _index = 0;

  static const _pages = [
    WatchlistPage(),
    LivePricesPage(),
    OrderTicketPage(),
    HoldingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (value) => setState(() => _index = value),
        items: const [
          BottomNavigationBarItem(
            icon: FaIcon(FontAwesomeIcons.star, size: 16),
            activeIcon: FaIcon(FontAwesomeIcons.solidStar, size: 16),
            label: 'Watchlist',
          ),
          BottomNavigationBarItem(
            icon: FaIcon(FontAwesomeIcons.chartSimple, size: 16),
            label: 'Live',
          ),
          BottomNavigationBarItem(
            icon: FaIcon(FontAwesomeIcons.fileLines, size: 16),
            activeIcon: FaIcon(FontAwesomeIcons.solidFileLines, size: 16),
            label: 'Order',
          ),
          BottomNavigationBarItem(
            icon: FaIcon(FontAwesomeIcons.wallet, size: 16),
            activeIcon: FaIcon(FontAwesomeIcons.wallet, size: 16),
            label: 'Holdings',
          ),
        ],
      ),
      backgroundColor: AppColors.chrome,
    );
  }
}
