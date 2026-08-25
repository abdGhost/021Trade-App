import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/formatters/money_formatter.dart';
import '../../market/data/mock_quotes.dart';
import '../../portfolio/application/portfolio_controller.dart';
import '../../stock_detail/presentation/stock_detail_page.dart';
import '../application/holdings_controller.dart';

class HoldingsPage extends ConsumerWidget {
  const HoldingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolio = ref.watch(portfolioControllerProvider);
    final view = ref.watch(holdingsControllerProvider);
    final controller = ref.read(holdingsControllerProvider.notifier);
    final allRows = portfolio.holdings.map((holding) {
      final quote = mockQuotes.firstWhere((q) => q.symbol == holding.symbol);
      final invested = holding.quantity * holding.avgCost;
      final current = holding.quantity * quote.ltp;
      final pnl = current - invested;
      final pnlPercent = invested == 0 ? 0.0 : pnl / invested * 100;
      return _HoldingRowData(
        symbol: holding.symbol,
        quantity: holding.quantity,
        avgCost: holding.avgCost,
        ltp: quote.ltp,
        invested: invested,
        currentValue: current,
        pnl: pnl,
        pnlPercent: pnlPercent,
      );
    }).toList();

    final rows = _filteredAndSortedRows(allRows, view);
    final invested = allRows.fold<double>(0, (sum, row) => sum + row.invested);
    final current =
        allRows.fold<double>(0, (sum, row) => sum + row.currentValue);
    final pnl = current - invested;
    final pnlPercent = invested == 0 ? 0.0 : pnl / invested * 100;
    final positiveCount = allRows.where((row) => row.pnl >= 0).length;
    final negativeCount = allRows.length - positiveCount;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('Holdings'),
            const SizedBox(width: 8),
            Text(
              '${allRows.length}',
              style: const TextStyle(color: AppColors.muted, fontSize: 14),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<HoldingsSort>(
            icon: const FaIcon(FontAwesomeIcons.sliders, size: 13),
            onSelected: controller.selectSort,
            itemBuilder: (context) => const [
              PopupMenuItem(
                  value: HoldingsSort.pnl, child: Text('Sort by P&L')),
              PopupMenuItem(
                value: HoldingsSort.symbol,
                child: Text('Sort by symbol'),
              ),
              PopupMenuItem(
                value: HoldingsSort.value,
                child: Text('Sort by value'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _SummaryCards(
            invested: invested,
            current: current,
            pnl: pnl,
            pnlPercent: pnlPercent,
          ),
          _FilterTabs(
            selected: view.filter,
            total: allRows.length,
            positive: positiveCount,
            negative: negativeCount,
            onSelected: controller.selectFilter,
          ),
          const _HeaderRow(),
          Expanded(
            child: rows.isEmpty
                ? const _EmptyHoldings()
                : ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (context, index) {
                      return _HoldingTableRow(row: rows[index], index: index);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  List<_HoldingRowData> _filteredAndSortedRows(
    List<_HoldingRowData> rows,
    HoldingsViewState view,
  ) {
    final filtered = rows.where((row) {
      return switch (view.filter) {
        HoldingsFilter.all => true,
        HoldingsFilter.positive => row.pnl >= 0,
        HoldingsFilter.negative => row.pnl < 0,
      };
    }).toList();

    filtered.sort((a, b) {
      return switch (view.sort) {
        HoldingsSort.pnl => b.pnl.compareTo(a.pnl),
        HoldingsSort.symbol => a.symbol.compareTo(b.symbol),
        HoldingsSort.value => b.currentValue.compareTo(a.currentValue),
      };
    });
    return filtered;
  }
}

class _HoldingRowData {
  const _HoldingRowData({
    required this.symbol,
    required this.quantity,
    required this.avgCost,
    required this.ltp,
    required this.invested,
    required this.currentValue,
    required this.pnl,
    required this.pnlPercent,
  });

  final String symbol;
  final int quantity;
  final double avgCost;
  final double ltp;
  final double invested;
  final double currentValue;
  final double pnl;
  final double pnlPercent;
}

class _SummaryCards extends StatelessWidget {
  const _SummaryCards({
    required this.invested,
    required this.current,
    required this.pnl,
    required this.pnlPercent,
  });

  final double invested;
  final double current;
  final double pnl;
  final double pnlPercent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: _SummaryCard(
              label: 'Invested',
              value: compactRupee(invested),
              subValue: 'avg cost',
              position: _SummaryCardPosition.first,
            ),
          ),
          Expanded(
            child: _SummaryCard(
              label: 'Current',
              value: compactRupee(current),
              subValue: 'market value',
              position: _SummaryCardPosition.middle,
            ),
          ),
          Expanded(
            child: _SummaryCard(
              label: 'P&L',
              value: '${pnl >= 0 ? '+' : ''}${compactRupee(pnl)}',
              subValue: '${pnlPercent >= 0 ? '+' : ''}'
                  '${pnlPercent.toStringAsFixed(2)}%',
              positiveValue: pnl >= 0,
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
    this.positiveValue,
    this.showArrow = false,
  });

  final String label;
  final String value;
  final String subValue;
  final _SummaryCardPosition position;
  final bool? positiveValue;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    final valueColor = switch (positiveValue) {
      true => AppColors.green,
      false => AppColors.red,
      null => AppColors.text,
    };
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
              style: TextStyle(
                color: valueColor,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              if (showArrow) ...[
                Icon(
                  positiveValue == false
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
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

class _FilterTabs extends StatelessWidget {
  const _FilterTabs({
    required this.selected,
    required this.total,
    required this.positive,
    required this.negative,
    required this.onSelected,
  });

  final HoldingsFilter selected;
  final int total;
  final int positive;
  final int negative;
  final ValueChanged<HoldingsFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      (HoldingsFilter.all, 'All ($total)'),
      (HoldingsFilter.positive, 'Positive ($positive)'),
      (HoldingsFilter.negative, 'Negative ($negative)'),
    ];

    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 22),
        itemBuilder: (context, index) {
          final (filter, label) = tabs[index];
          final active = filter == selected;
          return InkWell(
            onTap: () => onSelected(filter),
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
            flex: 4,
            child: Padding(
              padding: EdgeInsets.only(left: 27),
              child: _TableHeaderText(label: 'Stock'),
            ),
          ),
          _ColumnGap(),
          _TableHeaderCell(label: 'Avg', flex: 2, alignRight: true),
          _ColumnGap(),
          _TableHeaderCell(label: 'LTP', flex: 2, alignRight: true),
          _ColumnGap(),
          _TableHeaderCell(label: 'P&L', flex: 3, alignRight: true),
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

class _HoldingTableRow extends StatelessWidget {
  const _HoldingTableRow({required this.row, required this.index});

  final _HoldingRowData row;
  final int index;

  @override
  Widget build(BuildContext context) {
    final color = row.pnl >= 0 ? AppColors.green : AppColors.red;
    final sign = row.pnl >= 0 ? '+' : '';

    return InkWell(
      onTap: () => context.push(StockDetailPage.routeFor(row.symbol)),
      child: Container(
        height: 58,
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
              flex: 4,
              child: Row(
                children: [
                  _StockAvatar(symbol: row.symbol),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          row.symbol,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          'Qty ${row.quantity}',
                          style: const TextStyle(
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
                    compactRupee(row.avgCost),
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
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        compactRupee(row.ltp),
                        maxLines: 1,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        compactRupee(row.currentValue),
                        maxLines: 1,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const _ColumnGap(),
            Expanded(
              flex: 3,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$sign${compactRupee(row.pnl)}',
                        maxLines: 1,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$sign${row.pnlPercent.toStringAsFixed(2)}%',
                        maxLines: 1,
                        style: TextStyle(color: color, fontSize: 10),
                      ),
                    ),
                  ),
                ],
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

class _EmptyHoldings extends StatelessWidget {
  const _EmptyHoldings();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FaIcon(
              FontAwesomeIcons.wallet,
              color: AppColors.primary,
              size: 34,
            ),
            SizedBox(height: 14),
            Text(
              'No holdings',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            SizedBox(height: 6),
            Text(
              'Buy a stock from the Order screen to build your portfolio.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
