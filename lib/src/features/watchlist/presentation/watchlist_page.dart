import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/stock_symbols.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/formatters/money_formatter.dart';
import '../../auth/presentation/login_page.dart';
import '../../auth/application/auth_controller.dart';
import '../../market/data/mock_quotes.dart';
import '../../market/domain/stock_quote.dart';
import '../../stock_detail/presentation/stock_detail_page.dart';
import '../application/watchlist_controller.dart';

class WatchlistPage extends ConsumerWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(watchlistControllerProvider);
    final controller = ref.read(watchlistControllerProvider.notifier);
    final selected = state.selected;
    final quotesBySymbol = {
      for (final quote in mockQuotes) quote.symbol: quote
    };
    final rows = [
      for (final symbol in selected.symbols)
        if (quotesBySymbol[symbol] != null) quotesBySymbol[symbol]!,
    ];
    final gainers = rows.where((quote) => quote.changePercent >= 0).length;
    final turnover = rows.fold<double>(0, (sum, quote) => sum + quote.ltp);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('Watchlist'),
            const SizedBox(width: 8),
            Text(
              '${rows.length}',
              style: const TextStyle(color: AppColors.muted, fontSize: 14),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Add stock',
            onPressed: () => _showStockPicker(context, ref),
            icon: const Icon(Icons.add),
          ),
          PopupMenuButton<_WatchlistAction>(
            icon: const Icon(Icons.more_vert),
            onSelected: (action) async {
              switch (action) {
                case _WatchlistAction.create:
                  _showNameDialog(context, onSubmit: controller.create);
                case _WatchlistAction.rename:
                  _showNameDialog(
                    context,
                    initialValue: selected.name,
                    onSubmit: controller.renameSelected,
                  );
                case _WatchlistAction.delete:
                  _confirmDelete(context, ref);
                case _WatchlistAction.logout:
                  await ref.read(authControllerProvider.notifier).logout();
                  if (!context.mounted) return;
                  context.go(LoginPage.route);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _WatchlistAction.create,
                child: Text('Create watchlist'),
              ),
              PopupMenuItem(
                value: _WatchlistAction.rename,
                child: Text('Rename watchlist'),
              ),
              PopupMenuItem(
                value: _WatchlistAction.delete,
                child: Text('Delete watchlist'),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: _WatchlistAction.logout,
                child: Text('Logout'),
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
          SizedBox(
            height: 42,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: state.watchlists.length,
              separatorBuilder: (_, __) => const SizedBox(width: 22),
              itemBuilder: (context, index) {
                final watchlist = state.watchlists[index];
                return _WatchlistTab(
                  label: watchlist.name,
                  count: watchlist.symbols.length,
                  active: watchlist.id == state.selectedId,
                  onTap: () => controller.select(watchlist.id),
                );
              },
            ),
          ),
          const _HeaderRow(),
          Expanded(
            child: rows.isEmpty
                ? const _EmptyWatchlist()
                : ReorderableListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: rows.length,
                    onReorder: controller.reorder,
                    proxyDecorator: (child, index, animation) {
                      return Material(
                        color: AppColors.chrome,
                        child: child,
                      );
                    },
                    itemBuilder: (context, index) {
                      final quote = rows[index];
                      return _WatchlistRow(
                        key: ValueKey('${selected.id}_${quote.symbol}'),
                        quote: quote,
                        index: index,
                        onRemove: () => controller.removeSymbol(quote.symbol),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

enum _WatchlistAction { create, rename, delete, logout }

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
              label: 'Stocks',
              value: count.toString(),
              subValue: '$gainers gainers',
              showArrow: true,
              position: _SummaryCardPosition.first,
            ),
          ),
          Expanded(
            child: _SummaryCard(
              label: 'Breadth',
              value: '${gainersPercent.toStringAsFixed(1)}%',
              subValue: 'green list',
              position: _SummaryCardPosition.middle,
            ),
          ),
          Expanded(
            child: _SummaryCard(
              label: 'LTP Sum',
              value: compactRupee(turnover),
              subValue: 'watch value',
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

class _WatchlistTab extends StatelessWidget {
  const _WatchlistTab({
    required this.label,
    required this.count,
    required this.active,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: active ? AppColors.primary : AppColors.muted,
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                count.toString(),
                style: TextStyle(
                  color: active ? AppColors.primary : AppColors.muted,
                  fontSize: 12,
                ),
              ),
            ],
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

class _WatchlistRow extends StatelessWidget {
  const _WatchlistRow({
    required super.key,
    required this.quote,
    required this.index,
    required this.onRemove,
  });

  final StockQuote quote;
  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final positive = quote.changePercent >= 0;
    final color = positive ? AppColors.green : AppColors.red;
    final sign = positive ? '+' : '';

    return Dismissible(
      key: ValueKey('dismiss_${quote.symbol}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppColors.red.withValues(alpha: 0.16),
        child: const Icon(Icons.delete_outline, color: AppColors.red),
      ),
      child: InkWell(
        onTap: () => context.push(StockDetailPage.routeFor(quote.symbol)),
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: SizedBox(
                  width: 26,
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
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
                      compactRupee(quote.change.abs()),
                      maxLines: 1,
                      style: const TextStyle(
                        color: AppColors.text,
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
      ),
    );
  }
}

class _EmptyWatchlist extends ConsumerWidget {
  const _EmptyWatchlist();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_border,
                      color: AppColors.primary,
                      size: 30,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'No stocks yet',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Add symbols from the picker to build this watchlist.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () => _showStockPicker(context, ref),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Add stock'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

Future<void> _showStockPicker(BuildContext context, WidgetRef ref) async {
  final state = ref.read(watchlistControllerProvider);
  final controller = ref.read(watchlistControllerProvider.notifier);
  final selectedSymbols = state.selected.symbols.toSet();

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.chrome,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            const Text(
              'Add stock',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            if (selectedSymbols.length == stockSymbols.length) ...[
              const SizedBox(height: 8),
              const Text(
                'All demo stocks are already added to this watchlist.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
            const SizedBox(height: 10),
            for (final symbol in stockSymbols)
              ListTile(
                contentPadding: EdgeInsets.zero,
                enabled: true,
                title: Text(symbol),
                subtitle: Text(
                  mockQuotes.firstWhere((quote) => quote.symbol == symbol).name,
                ),
                trailing: selectedSymbols.contains(symbol)
                    ? const Icon(Icons.check, color: AppColors.green)
                    : const Icon(Icons.add, color: AppColors.primary),
                onTap: selectedSymbols.contains(symbol)
                    ? () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('$symbol is already in this list'),
                          ),
                        );
                      }
                    : () {
                        controller.addSymbol(symbol);
                        Navigator.of(context).pop();
                      },
              ),
          ],
        ),
      );
    },
  );
}

Future<void> _showNameDialog(
  BuildContext context, {
  String? initialValue,
  required ValueChanged<String> onSubmit,
}) async {
  final textController = TextEditingController(text: initialValue);
  final title = initialValue == null ? 'Create watchlist' : 'Rename watchlist';

  await showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(title),
        content: TextField(
          controller: textController,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Watchlist name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              onSubmit(textController.text);
              Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      );
    },
  );
}

Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
  final controller = ref.read(watchlistControllerProvider.notifier);
  final state = ref.read(watchlistControllerProvider);
  if (state.watchlists.length == 1) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('At least one watchlist is required')),
    );
    return;
  }

  await showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Delete watchlist?'),
        content: Text('Delete "${state.selected.name}" and its symbols?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              controller.deleteSelected();
              Navigator.of(context).pop();
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );
}
