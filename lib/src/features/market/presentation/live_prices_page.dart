import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/formatters/money_formatter.dart';
import '../../stock_detail/presentation/stock_detail_page.dart';
import '../application/live_market_controller.dart';
import '../data/mock_quotes.dart';
import '../domain/stock_quote.dart';

class LivePricesPage extends ConsumerStatefulWidget {
  const LivePricesPage({super.key});

  @override
  ConsumerState<LivePricesPage> createState() => _LivePricesPageState();
}

class _LivePricesPageState extends ConsumerState<LivePricesPage> {
  late final TextEditingController _searchController;
  var _searchOpen = false;
  var _query = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(liveMarketControllerProvider);
    final controller = ref.read(liveMarketControllerProvider.notifier);
    final rows = _filteredAndSortedQuotes(state, _query);
    final gainers = rows.where((quote) => quote.changePercent >= 0).length;
    final turnover = rows.fold<double>(0, (sum, quote) => sum + quote.ltp);

    return Scaffold(
      appBar: AppBar(
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _searchOpen
              ? _LiveSearchField(
                  key: const ValueKey('live_search'),
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                )
              : Row(
                  key: const ValueKey('live_title'),
                  children: [
                    const Text('Live'),
                    const SizedBox(width: 8),
                    Text(
                      '${rows.length}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
        ),
        titleSpacing: 16,
        actions: [
          IconButton(
            tooltip: _searchOpen ? 'Close search' : 'Search',
            onPressed: () {
              setState(() {
                _searchOpen = !_searchOpen;
                if (!_searchOpen) {
                  _query = '';
                  _searchController.clear();
                }
              });
            },
            icon: FaIcon(
              _searchOpen
                  ? FontAwesomeIcons.xmark
                  : FontAwesomeIcons.magnifyingGlass,
              size: 13,
            ),
          ),
          PopupMenuButton<LiveMarketSort>(
            icon: const FaIcon(FontAwesomeIcons.sliders, size: 13),
            onSelected: controller.selectSort,
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: LiveMarketSort.marketCap,
                child: Text('Sort by value'),
              ),
              PopupMenuItem(
                value: LiveMarketSort.price,
                child: Text('Sort by LTP'),
              ),
              PopupMenuItem(
                value: LiveMarketSort.change,
                child: Text('Sort by 24H'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _SummaryCards(
            count: rows.length,
            gainers: gainers,
            turnover: turnover,
          ),
          _MarketTabs(
            selected: state.category,
            onSelected: controller.selectCategory,
          ),
          const _HeaderRow(),
          Expanded(
            child: rows.isEmpty
                ? const _EmptyMarket()
                : ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (context, index) {
                      return _MarketTableRow(
                        quote: rows[index],
                        index: index,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  List<StockQuote> _filteredAndSortedQuotes(
    LiveMarketState state,
    String query,
  ) {
    final normalizedQuery = query.trim().toLowerCase();
    final filtered = mockQuotes.where((quote) {
      final categoryMatch = switch (state.category) {
        LiveMarketCategory.all => true,
        LiveMarketCategory.banking => const {
            'HDFCBANK',
            'ICICIBANK',
            'SBIN',
            'AXISBANK',
          }.contains(quote.symbol),
        LiveMarketCategory.it => const {'TCS', 'INFY'}.contains(quote.symbol),
        LiveMarketCategory.gainers => quote.changePercent >= 0,
        LiveMarketCategory.losers => quote.changePercent < 0,
      };
      final searchMatch = normalizedQuery.isEmpty ||
          quote.symbol.toLowerCase().contains(normalizedQuery) ||
          quote.name.toLowerCase().contains(normalizedQuery);
      return categoryMatch && searchMatch;
    }).toList();

    filtered.sort((a, b) {
      return switch (state.sort) {
        LiveMarketSort.marketCap => _marketValue(b).compareTo(_marketValue(a)),
        LiveMarketSort.price => b.ltp.compareTo(a.ltp),
        LiveMarketSort.change => b.changePercent.compareTo(a.changePercent),
      };
    });
    return filtered;
  }

  double _marketValue(StockQuote quote) {
    return quote.ltp * _mockFloatShares[quote.symbol]!;
  }
}

const _mockFloatShares = <String, double>{
  'RELIANCE': 204,
  'TCS': 158,
  'INFY': 121,
  'HDFCBANK': 176,
  'ICICIBANK': 132,
  'SBIN': 146,
  'ITC': 188,
  'LT': 92,
  'BHARTIARTL': 108,
  'AXISBANK': 116,
};

class _LiveSearchField extends StatelessWidget {
  const _LiveSearchField({
    required super.key,
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: TextField(
        controller: controller,
        autofocus: true,
        onChanged: onChanged,
        decoration: const InputDecoration(
          hintText: 'Search stocks',
          prefixIcon: Padding(
            padding: EdgeInsets.only(left: 12, right: 8),
            child: FaIcon(FontAwesomeIcons.magnifyingGlass, size: 12),
          ),
          prefixIconConstraints: BoxConstraints(minWidth: 34),
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        ),
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _SummaryCards extends StatelessWidget {
  const _SummaryCards({
    required this.count,
    required this.gainers,
    required this.turnover,
  });

  final int count;
  final int gainers;
  final double turnover;

  @override
  Widget build(BuildContext context) {
    final gainersPercent = count == 0 ? 0.0 : gainers / count * 100;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: _SummaryCard(
              label: 'Market Cap',
              value: compactRupee(turnover * 1000000),
              subValue: '+5.7%',
              showArrow: true,
              position: _SummaryCardPosition.first,
            ),
          ),
          Expanded(
            child: _SummaryCard(
              label: 'Volume',
              value: '${(turnover / 1000).toStringAsFixed(2)} M',
              subValue: '${gainersPercent.toStringAsFixed(1)}% breadth',
              position: _SummaryCardPosition.middle,
            ),
          ),
          Expanded(
            child: _SummaryCard(
              label: 'Stocks',
              value: count.toString(),
              subValue: '$gainers gainers',
              showArrow: true,
              position: _SummaryCardPosition.last,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.subValue,
    required this.position,
    this.showArrow = false,
  });

  final String label;
  final String value;
  final String subValue;
  final _SummaryCardPosition position;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    final radius = switch (position) {
      _SummaryCardPosition.first => const BorderRadius.horizontal(
          left: Radius.circular(8),
        ),
      _SummaryCardPosition.middle => BorderRadius.zero,
      _SummaryCardPosition.last => const BorderRadius.horizontal(
          right: Radius.circular(8),
        ),
    };
    final border = switch (position) {
      _SummaryCardPosition.first => const Border(
          left: BorderSide(color: AppColors.line),
          top: BorderSide(color: AppColors.line),
          right: BorderSide(color: AppColors.line),
          bottom: BorderSide(color: AppColors.line),
        ),
      _SummaryCardPosition.middle => const Border(
          top: BorderSide(color: AppColors.line),
          right: BorderSide(color: AppColors.line),
          bottom: BorderSide(color: AppColors.line),
        ),
      _SummaryCardPosition.last => const Border(
          top: BorderSide(color: AppColors.line),
          right: BorderSide(color: AppColors.line),
          bottom: BorderSide(color: AppColors.line),
        ),
    };

    return Container(
      height: 82,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.chrome,
        border: border,
        borderRadius: radius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              if (showArrow) ...[
                const Icon(
                  Icons.arrow_upward_rounded,
                  color: AppColors.primary,
                  size: 12,
                ),
                const SizedBox(width: 3),
              ],
              Expanded(
                child: Text(
                  subValue,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _SummaryCardPosition { first, middle, last }

class _MarketTabs extends StatelessWidget {
  const _MarketTabs({
    required this.selected,
    required this.onSelected,
  });

  final LiveMarketCategory selected;
  final ValueChanged<LiveMarketCategory> onSelected;

  @override
  Widget build(BuildContext context) {
    const tabs = [
      (LiveMarketCategory.all, 'All Coins'),
      (LiveMarketCategory.banking, 'Banking'),
      (LiveMarketCategory.it, 'IT'),
      (LiveMarketCategory.gainers, 'Top Gainers'),
      (LiveMarketCategory.losers, 'Losers'),
    ];

    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 22),
        itemBuilder: (context, index) {
          final (category, label) = tabs[index];
          final active = category == selected;
          return InkWell(
            onTap: () => onSelected(category),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: active ? AppColors.primary : AppColors.muted,
                    fontSize: 11,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 2,
                  width: active ? 30 : 0,
                  color: AppColors.primary,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.line),
          bottom: BorderSide(color: AppColors.line),
        ),
      ),
      child: const Row(
        children: [
          _TableHeaderCell(label: '#', width: 26),
          _ColumnGap(),
          Expanded(
            flex: 5,
            child: Padding(
              padding: EdgeInsets.only(left: 27),
              child: _TableHeaderText(label: 'Stock'),
            ),
          ),
          _ColumnGap(),
          _TableHeaderCell(label: 'LTP', flex: 2, alignRight: true),
          _ColumnGap(),
          _TableHeaderCell(label: '24H', flex: 2, alignRight: true),
          _ColumnGap(),
          _TableHeaderCell(label: 'Value', flex: 2, alignRight: true),
        ],
      ),
    );
  }
}

class _ColumnGap extends StatelessWidget {
  const _ColumnGap();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(width: 8);
  }
}

class _TableHeaderCell extends StatelessWidget {
  const _TableHeaderCell({
    required this.label,
    this.flex,
    this.width,
    this.alignRight = false,
  });

  final String label;
  final int? flex;
  final double? width;
  final bool alignRight;

  @override
  Widget build(BuildContext context) {
    final child = _TableHeaderText(
      label: label,
      alignRight: alignRight,
    );

    if (width != null) {
      return SizedBox(width: width, child: child);
    }

    return Expanded(flex: flex ?? 1, child: child);
  }
}

class _TableHeaderText extends StatelessWidget {
  const _TableHeaderText({
    required this.label,
    this.alignRight = false,
  });

  final String label;
  final bool alignRight;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      overflow: TextOverflow.ellipsis,
      textAlign: alignRight ? TextAlign.right : TextAlign.left,
      style: const TextStyle(
        color: AppColors.text,
        fontSize: 11,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _MarketTableRow extends StatelessWidget {
  const _MarketTableRow({
    required this.quote,
    required this.index,
  });

  final StockQuote quote;
  final int index;

  @override
  Widget build(BuildContext context) {
    final positive = quote.changePercent >= 0;
    final color = positive ? AppColors.green : AppColors.red;
    final sign = positive ? '+' : '';
    final value = quote.ltp * _mockFloatShares[quote.symbol]!;

    return InkWell(
      onTap: () => context.push(StockDetailPage.routeFor(quote.symbol)),
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: Text(
                '${index + 1}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
            const _ColumnGap(),
            Expanded(
              flex: 5,
              child: Row(
                children: [
                  _StockAvatar(symbol: quote.symbol),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          quote.symbol,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        const Text(
                          'NSE',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const _ColumnGap(),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    compactRupee(quote.ltp),
                    maxLines: 1,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
            const _ColumnGap(),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$sign${quote.changePercent.toStringAsFixed(2)}%',
                    maxLines: 1,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
            const _ColumnGap(),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    compactRupee(value),
                    maxLines: 1,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StockAvatar extends StatelessWidget {
  const _StockAvatar({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final color = _avatarColor(symbol);

    return Container(
      width: 21,
      height: 21,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.45), width: 0.4),
      ),
      child: Text(
        symbol.characters.first,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Color _avatarColor(String symbol) {
    final colors = [
      AppColors.primary,
      AppColors.green,
      const Color(0xFF4DA3FF),
      const Color(0xFFB884FF),
      const Color(0xFFFFB86B),
    ];
    return colors[symbol.codeUnits.fold<int>(0, (sum, unit) => sum + unit) %
        colors.length];
  }
}

class _EmptyMarket extends StatelessWidget {
  const _EmptyMarket();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'No symbols match this filter',
        style: TextStyle(color: AppColors.muted),
      ),
    );
  }
}
