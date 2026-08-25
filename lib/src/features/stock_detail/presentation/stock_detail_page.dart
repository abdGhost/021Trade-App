import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/formatters/money_formatter.dart';
import '../../holdings/domain/holding.dart';
import '../../market/data/mock_quotes.dart';
import '../../market/domain/stock_quote.dart';
import '../../order/presentation/order_ticket_page.dart';
import '../../portfolio/application/portfolio_controller.dart';
import '../data/mock_stock_details.dart';
import '../domain/stock_detail.dart';

class StockDetailPage extends ConsumerStatefulWidget {
  const StockDetailPage({super.key, required this.symbol});

  static const route = '/stock/:symbol';

  static String routeFor(String symbol) =>
      '/stock/${Uri.encodeComponent(symbol)}';

  final String symbol;

  @override
  ConsumerState<StockDetailPage> createState() => _StockDetailPageState();
}

class _StockDetailPageState extends ConsumerState<StockDetailPage> {
  var _tab = _DetailTab.about;

  @override
  Widget build(BuildContext context) {
    final quote = _quoteFor(widget.symbol);
    if (quote == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Stock')),
        body: const Center(
          child:
              Text('Stock not found', style: TextStyle(color: AppColors.muted)),
        ),
      );
    }

    final detail = mockStockDetails[quote.symbol]!;
    final portfolio = ref.watch(portfolioControllerProvider);
    final holding = _holdingFor(portfolio.holdings, quote.symbol);
    final quantity = portfolio.quantityFor(quote.symbol);
    final positive = quote.changePercent >= 0;
    final movementColor = positive ? AppColors.green : AppColors.red;
    final sign = positive ? '+' : '';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: _TitleSymbol(quote: quote),
        actions: [
          IconButton(
            tooltip: 'Share',
            onPressed: () => _showMessage('Share link copied'),
            icon: const FaIcon(FontAwesomeIcons.shareNodes, size: 13),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      compactRupee(quote.ltp),
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    _ChangeBadge(
                      color: movementColor,
                      positive: positive,
                      label:
                          '$sign${quote.change.toStringAsFixed(2)}  $sign${quote.changePercent.toStringAsFixed(2)}%',
                    ),
                  ],
                ),
              ),
              _Rating(detail: detail),
            ],
          ),
          const SizedBox(height: 12),
          _PriceChart(points: detail.points, color: movementColor),
          const SizedBox(height: 14),
          _DetailTabs(
            selected: _tab,
            onSelected: (tab) => setState(() => _tab = tab),
          ),
          const SizedBox(height: 12),
          _TabContent(
            tab: _tab,
            quote: quote,
            detail: detail,
            holding: holding,
            quantity: quantity,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: AppColors.chrome,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => context.push(
                    OrderTicketPage.routeFor(quote.symbol, side: OrderSide.buy),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('BUY'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => context.push(
                    OrderTicketPage.routeFor(quote.symbol,
                        side: OrderSide.sell),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.red,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('SELL'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  StockQuote? _quoteFor(String symbol) {
    final decoded = Uri.decodeComponent(symbol).toUpperCase();
    for (final quote in mockQuotes) {
      if (quote.symbol == decoded) return quote;
    }
    return null;
  }

  Holding? _holdingFor(List<Holding> holdings, String symbol) {
    for (final holding in holdings) {
      if (holding.symbol == symbol) return holding;
    }
    return null;
  }
}

class _TitleSymbol extends StatelessWidget {
  const _TitleSymbol({required this.quote});

  final StockQuote quote;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StockAvatar(symbol: quote.symbol),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                quote.symbol,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w900),
              ),
              Text(
                quote.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Rating extends StatelessWidget {
  const _Rating({required this.detail});

  final StockDetail detail;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              detail.rating.toStringAsFixed(1),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(width: 4),
            const FaIcon(
              FontAwesomeIcons.solidStar,
              size: 11,
              color: AppColors.primary,
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '${detail.reviews} reviews',
          style: const TextStyle(color: AppColors.muted, fontSize: 10),
        ),
      ],
    );
  }
}

class _ChangeBadge extends StatelessWidget {
  const _ChangeBadge({
    required this.color,
    required this.positive,
    required this.label,
  });

  final Color color;
  final bool positive;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 0.4),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FaIcon(
            positive
                ? FontAwesomeIcons.arrowTrendUp
                : FontAwesomeIcons.arrowTrendDown,
            color: color,
            size: 11,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceChart extends StatelessWidget {
  const _PriceChart({required this.points, required this.color});

  final List<PricePoint> points;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final chartPoints = _densePoints(points);
    return SizedBox(
      height: 205,
      child: CustomPaint(
        painter: _PriceChartPainter(
          points: chartPoints,
          labels: points,
          color: color,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _PriceChartPainter extends CustomPainter {
  const _PriceChartPainter({
    required this.points,
    required this.labels,
    required this.color,
  });

  final List<PricePoint> points;
  final List<PricePoint> labels;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 43.0;
    const right = 5.0;
    const top = 4.0;
    const bottom = 22.0;
    final chart =
        Rect.fromLTRB(left, top, size.width - right, size.height - bottom);
    final minPrice = points.map((item) => item.price).reduce(math.min);
    final maxPrice = points.map((item) => item.price).reduce(math.max);
    final padding = (maxPrice - minPrice) * 0.18;
    final minY = minPrice - padding;
    final maxY = maxPrice + padding;
    final spread = maxY - minY == 0 ? 1.0 : maxY - minY;

    final gridPaint = Paint()
      ..color = AppColors.line.withValues(alpha: 0.7)
      ..strokeWidth = 0.4;
    final borderPaint = Paint()
      ..color = AppColors.line.withValues(alpha: 0.9)
      ..strokeWidth = 0.4
      ..style = PaintingStyle.stroke;
    final labelPainter = TextPainter(textDirection: TextDirection.ltr);

    canvas.drawRect(chart, borderPaint);

    for (var i = 0; i <= 4; i++) {
      final y = chart.top + chart.height * i / 4;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
      final value = maxY - spread * i / 4;
      labelPainter.text = TextSpan(
        text: value.toStringAsFixed(2),
        style: const TextStyle(color: AppColors.muted, fontSize: 9),
      );
      labelPainter.layout();
      labelPainter.paint(canvas, Offset(0, y - labelPainter.height / 2));
    }

    for (var i = 0; i < labels.length; i++) {
      final x = chart.left + chart.width * i / (labels.length - 1);
      canvas.drawLine(Offset(x, chart.top), Offset(x, chart.bottom), gridPaint);
      labelPainter.text = TextSpan(
        text: labels[i].timeLabel,
        style: const TextStyle(color: AppColors.muted, fontSize: 9),
      );
      labelPainter.layout();
      labelPainter.paint(
        canvas,
        Offset(x - labelPainter.width / 2, chart.bottom + 8),
      );
    }

    final path = Path();
    final fillPath = Path();
    for (var i = 0; i < points.length; i++) {
      final x = chart.left + chart.width * i / (points.length - 1);
      final y =
          chart.bottom - ((points[i].price - minY) / spread * chart.height);
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, chart.bottom);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath
      ..lineTo(chart.right, chart.bottom)
      ..close();

    final currentY =
        chart.bottom - ((points.last.price - minY) / spread * chart.height);
    canvas.drawLine(
      Offset(chart.left, currentY),
      Offset(chart.right, currentY),
      Paint()
        ..color = color.withValues(alpha: 0.22)
        ..strokeWidth = 0.8,
    );

    canvas.drawPath(
      fillPath,
      Paint()..color = color.withValues(alpha: 0.08),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 1.7
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.drawCircle(
      Offset(chart.right, currentY),
      3,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _PriceChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.labels != labels ||
        oldDelegate.color != color;
  }
}

class _DetailTabs extends StatelessWidget {
  const _DetailTabs({required this.selected, required this.onSelected});

  final _DetailTab selected;
  final ValueChanged<_DetailTab> onSelected;

  @override
  Widget build(BuildContext context) {
    const tabs = [
      (_DetailTab.about, 'About'),
      (_DetailTab.links, 'Links'),
      (_DetailTab.description, 'Description'),
      (_DetailTab.reviews, 'Reviews'),
    ];

    return SizedBox(
      height: 42,
      child: Row(
        children: [
          for (final (tab, label) in tabs)
            Expanded(
              child: InkWell(
                onTap: () => onSelected(tab),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected == tab
                            ? AppColors.primary
                            : AppColors.text,
                        fontSize: 11,
                        fontWeight:
                            selected == tab ? FontWeight.w900 : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 2,
                      width: selected == tab ? 34 : 0,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabContent extends StatelessWidget {
  const _TabContent({
    required this.tab,
    required this.quote,
    required this.detail,
    required this.holding,
    required this.quantity,
  });

  final _DetailTab tab;
  final StockQuote quote;
  final StockDetail detail;
  final Holding? holding;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    return switch (tab) {
      _DetailTab.about => _InfoTable(
          rows: [
            _InfoRow('Rank', 'No. ${detail.rank}'),
            _InfoRow('Market Cap', _compactLargeRupee(detail.marketCap)),
            _InfoRow('Market Dominance',
                '${detail.marketDominance.toStringAsFixed(2)}%'),
            _InfoRow(
                'Circulating Supply', _compactNumber(detail.circulatingSupply)),
            _InfoRow('Max Supply', _compactNumber(detail.maxSupply)),
            _InfoRow('Total Supply', _compactNumber(detail.totalSupply)),
            _InfoRow('Total Volume', _compactLargeRupee(detail.totalVolume)),
          ],
        ),
      _DetailTab.links => const _InfoTable(
          rows: [
            _InfoRow('Exchange', 'NSE'),
            _InfoRow('Trading Pair', 'INR'),
            _InfoRow('Website', 'Demo company profile'),
            _InfoRow('Reports', 'Quarterly results'),
          ],
        ),
      _DetailTab.description => _InfoTable(
          rows: [
            _InfoRow('Name', quote.name),
            const _InfoRow('Type', 'Equity'),
            _InfoRow('Sector', _sectorFor(quote.symbol)),
            const _InfoRow('Status', 'Live demo data'),
          ],
        ),
      _DetailTab.reviews => _InfoTable(
          rows: [
            _InfoRow('Rating', '${detail.rating.toStringAsFixed(1)} / 5'),
            _InfoRow('Reviews', detail.reviews.toString()),
            _InfoRow('Holding Qty', quantity.toString()),
            _InfoRow(
              'Avg Cost',
              holding == null ? '-' : compactRupee(holding!.avgCost),
            ),
          ],
        ),
    };
  }
}

class _InfoTable extends StatelessWidget {
  const _InfoTable({required this.rows});

  final List<_InfoRow> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.chrome,
        border: Border.all(color: AppColors.line, width: 0.4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              constraints: const BoxConstraints(minHeight: 37),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                border: i == rows.length - 1
                    ? null
                    : const Border(
                        bottom: BorderSide(color: AppColors.line, width: 0.4),
                      ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rows[i].label,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Flexible(
                    child: Text(
                      rows[i].value,
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StockAvatar extends StatelessWidget {
  const _StockAvatar({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.14),
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.55),
          width: 0.4,
        ),
      ),
      child: Text(
        symbol.characters.first,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

enum _DetailTab { about, links, description, reviews }

class _InfoRow {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;
}

String _compactLargeRupee(double value) {
  if (value >= 1000000000000) {
    return '${compactRupee(value / 1000000000000)}T';
  }
  if (value >= 1000000000) {
    return '${compactRupee(value / 1000000000)}B';
  }
  if (value >= 10000000) {
    return '${compactRupee(value / 10000000)}Cr';
  }
  return compactRupee(value);
}

String _compactNumber(double value) {
  if (value >= 1000000000) return '${(value / 1000000000).toStringAsFixed(2)}B';
  if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(2)}M';
  return value.toStringAsFixed(0);
}

String _sectorFor(String symbol) {
  const sectors = {
    'RELIANCE': 'Energy',
    'TCS': 'Information Technology',
    'INFY': 'Information Technology',
    'HDFCBANK': 'Banking',
    'ICICIBANK': 'Banking',
    'SBIN': 'Banking',
    'ITC': 'Consumer Goods',
    'LT': 'Infrastructure',
    'BHARTIARTL': 'Telecom',
    'AXISBANK': 'Banking',
  };
  return sectors[symbol] ?? 'Equity';
}

List<PricePoint> _densePoints(List<PricePoint> source) {
  if (source.length < 2) return source;

  final expanded = <PricePoint>[];
  for (var i = 0; i < source.length - 1; i++) {
    final current = source[i];
    final next = source[i + 1];
    expanded.add(current);

    for (var step = 1; step <= 5; step++) {
      final t = step / 6;
      final smoothT = t * t * (3 - 2 * t);
      final base = current.price + (next.price - current.price) * smoothT;
      final volatility = math.sin((i * 5 + step) * 1.7) *
          current.price *
          (0.0016 + i * 0.00012);
      expanded.add(
        PricePoint(
          timeLabel: '',
          price: base + volatility,
        ),
      );
    }
  }
  expanded.add(source.last);
  return expanded;
}
