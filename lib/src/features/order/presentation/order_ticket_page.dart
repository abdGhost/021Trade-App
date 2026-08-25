import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/formatters/money_formatter.dart';
import '../../market/data/mock_quotes.dart';
import '../../market/domain/stock_quote.dart';
import '../../portfolio/application/portfolio_controller.dart';

class OrderTicketPage extends ConsumerStatefulWidget {
  const OrderTicketPage({
    super.key,
    this.initialSymbol,
    this.initialSide = OrderSide.buy,
  });

  static const stockRoute = '/order/:symbol';

  static String routeFor(String symbol, {OrderSide side = OrderSide.buy}) {
    return '/order/${Uri.encodeComponent(symbol)}?side=${side.name}';
  }

  final String? initialSymbol;
  final OrderSide initialSide;

  @override
  ConsumerState<OrderTicketPage> createState() => _OrderTicketPageState();
}

class _OrderTicketPageState extends ConsumerState<OrderTicketPage> {
  late final TextEditingController _quantityController;
  late final TextEditingController _limitPriceController;
  late final TextEditingController _triggerPriceController;
  late String _symbol;
  late OrderSide _side;
  var _orderTypeIndex = 0;
  var _productIndex = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    final selectedSymbol = widget.initialSymbol == null
        ? 'TCS'
        : Uri.decodeComponent(widget.initialSymbol!).toUpperCase();
    _symbol = mockQuotes.any((quote) => quote.symbol == selectedSymbol)
        ? selectedSymbol
        : 'TCS';
    _side = widget.initialSide;
    _quantityController = TextEditingController(text: '10');
    _limitPriceController = TextEditingController();
    _triggerPriceController = TextEditingController();
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _limitPriceController.dispose();
    _triggerPriceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = ref.watch(portfolioControllerProvider);
    final quote = mockQuotes.firstWhere((item) => item.symbol == _symbol);
    final quantity = int.tryParse(_quantityController.text) ?? 0;
    final orderValue = quantity * quote.ltp;
    final heldQty = portfolio.quantityFor(_symbol);
    final positive = quote.changePercent >= 0;
    final changeColor = positive ? AppColors.green : AppColors.red;
    final sign = positive ? '+' : '';

    return Scaffold(
      appBar: AppBar(title: const Text('Order')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _StockSelector(
            quote: quote,
            changeColor: changeColor,
            changeText:
                '$sign${quote.change.toStringAsFixed(2)} ($sign${quote.changePercent.toStringAsFixed(2)}%)',
            onSelect: _selectStock,
          ),
          const SizedBox(height: 16),
          _SideSelector(
            side: _side,
            onChanged: (side) => setState(() {
              _side = side;
              _error = null;
            }),
          ),
          const SizedBox(height: 20),
          _SegmentedOptions(
            labels: const ['Market', 'Limit', 'SL', 'SL-M'],
            selectedIndex: _orderTypeIndex,
            onSelected: (index) => setState(() {
              _orderTypeIndex = index;
              _error = null;
              if (_limitPriceController.text.isEmpty) {
                _limitPriceController.text = quote.ltp.toStringAsFixed(2);
              }
              if (_triggerPriceController.text.isEmpty) {
                final trigger = _side == OrderSide.buy
                    ? quote.ltp * 1.005
                    : quote.ltp * 0.995;
                _triggerPriceController.text = trigger.toStringAsFixed(2);
              }
            }),
          ),
          const SizedBox(height: 18),
          _ReadOnlyField(label: 'Market Price', value: compactRupee(quote.ltp)),
          if (_orderTypeIndex == 1 || _orderTypeIndex == 2) ...[
            const SizedBox(height: 14),
            _PriceField(
              label: 'Limit Price',
              controller: _limitPriceController,
              onChanged: () => setState(() => _error = null),
            ),
          ],
          if (_orderTypeIndex == 2 || _orderTypeIndex == 3) ...[
            const SizedBox(height: 14),
            _PriceField(
              label: 'Trigger Price',
              controller: _triggerPriceController,
              onChanged: () => setState(() => _error = null),
            ),
          ],
          const SizedBox(height: 14),
          _QuantityField(
            controller: _quantityController,
            onChanged: () => setState(() => _error = null),
            onStep: _stepQuantity,
          ),
          const SizedBox(height: 12),
          _QuickQuantityButtons(
            onSelected: (qty) => setState(() {
              _quantityController.text = qty.toString();
              _error = null;
            }),
          ),
          const SizedBox(height: 18),
          _InfoBox(label: 'Order Value', value: compactRupee(orderValue)),
          const SizedBox(height: 16),
          _BalanceRows(
            balance: portfolio.balance,
            heldQty: heldQty,
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            _InlineError(message: _error!),
          ],
          const SizedBox(height: 24),
          const Text('Product', style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 10),
          _SegmentedOptions(
            labels: const ['Delivery', 'Intraday', 'MTF'],
            selectedIndex: _productIndex,
            onSelected: (index) => setState(() {
              _productIndex = index;
              _error = null;
            }),
          ),
          const SizedBox(height: 30),
          FilledButton(
            onPressed: () => _submit(quote),
            style: FilledButton.styleFrom(
              backgroundColor:
                  _side == OrderSide.buy ? AppColors.green : AppColors.red,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              _side == OrderSide.buy ? 'CONFIRM BUY' : 'CONFIRM SELL',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectStock() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.chrome,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              const Text(
                'Select stock',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              for (final quote in mockQuotes)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(quote.symbol),
                  subtitle: Text(quote.name),
                  trailing: Text(compactRupee(quote.ltp)),
                  onTap: () => Navigator.of(context).pop(quote.symbol),
                ),
            ],
          ),
        );
      },
    );

    if (selected == null) return;
    setState(() {
      _symbol = selected;
      _error = null;
    });
  }

  void _stepQuantity(int delta) {
    final current = int.tryParse(_quantityController.text) ?? 0;
    final next = current + delta;
    setState(() {
      _quantityController.text = next <= 0 ? '1' : next.toString();
      _error = null;
    });
  }

  void _submit(StockQuote quote) {
    final quantity = int.tryParse(_quantityController.text);
    if (quantity == null || quantity <= 0) {
      setState(() => _error = 'Enter a valid whole quantity');
      return;
    }
    if ((_orderTypeIndex == 1 || _orderTypeIndex == 2) &&
        _priceValue(_limitPriceController.text) == null) {
      setState(() => _error = 'Enter a valid limit price');
      return;
    }
    if ((_orderTypeIndex == 2 || _orderTypeIndex == 3) &&
        _priceValue(_triggerPriceController.text) == null) {
      setState(() => _error = 'Enter a valid trigger price');
      return;
    }

    final executionPrice = _executionPrice(quote);
    final order = TradeOrder(
      symbol: quote.symbol,
      side: _side,
      quantity: quantity,
      price: executionPrice,
    );
    final error =
        ref.read(portfolioControllerProvider.notifier).placeOrder(order);
    if (error != null) {
      setState(() => _error = error);
      return;
    }

    setState(() => _error = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${_side == OrderSide.buy ? 'Bought' : 'Sold'} $quantity ${quote.symbol} at ${compactRupee(executionPrice)}',
        ),
      ),
    );
  }

  double _executionPrice(StockQuote quote) {
    if (_orderTypeIndex == 1 || _orderTypeIndex == 2) {
      return _priceValue(_limitPriceController.text) ?? quote.ltp;
    }
    return quote.ltp;
  }

  double? _priceValue(String value) {
    final parsed = double.tryParse(value.trim());
    if (parsed == null || parsed <= 0) return null;
    return parsed;
  }
}

class _StockSelector extends StatelessWidget {
  const _StockSelector({
    required this.quote,
    required this.changeColor,
    required this.changeText,
    required this.onSelect,
  });

  final StockQuote quote;
  final Color changeColor;
  final String changeText;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onSelect,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.chrome,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.line, width: 0.4),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        quote.symbol,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const FaIcon(
                        FontAwesomeIcons.chevronDown,
                        color: AppColors.muted,
                        size: 10,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    quote.name.toUpperCase(),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  compactRupee(quote.ltp),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(changeText, style: TextStyle(color: changeColor)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SideSelector extends StatelessWidget {
  const _SideSelector({
    required this.side,
    required this.onChanged,
  });

  final OrderSide side;
  final ValueChanged<OrderSide> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.chrome,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.line, width: 0.4),
      ),
      child: Row(
        children: [
          _SideButton(
            label: 'Buy',
            active: side == OrderSide.buy,
            color: AppColors.green,
            onTap: () => onChanged(OrderSide.buy),
          ),
          _SideButton(
            label: 'Sell',
            active: side == OrderSide.sell,
            color: AppColors.red,
            onTap: () => onChanged(OrderSide.sell),
          ),
        ],
      ),
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : AppColors.muted,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _SegmentedOptions extends StatelessWidget {
  const _SegmentedOptions({
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: InkWell(
              onTap: () => onSelected(i),
              borderRadius: BorderRadius.circular(6),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                height: 34,
                margin: EdgeInsets.only(right: i == labels.length - 1 ? 0 : 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selectedIndex == i
                      ? AppColors.primary.withValues(alpha: 0.10)
                      : Colors.transparent,
                  border: Border.all(
                    color:
                        selectedIndex == i ? AppColors.primary : AppColors.line,
                    width: selectedIndex == i ? 0.6 : 0.4,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    color:
                        selectedIndex == i ? AppColors.primary : AppColors.text,
                    fontWeight:
                        selectedIndex == i ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return _FieldFrame(
      label: label,
      child: Text(value, style: const TextStyle(fontSize: 17)),
    );
  }
}

class _PriceField extends StatelessWidget {
  const _PriceField({
    required this.label,
    required this.controller,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return _FieldFrame(
      label: label,
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
        ],
        onChanged: (_) => onChanged(),
        decoration: const InputDecoration(
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          fillColor: Colors.transparent,
          contentPadding: EdgeInsets.zero,
        ),
        style: const TextStyle(fontSize: 17),
      ),
    );
  }
}

class _QuantityField extends StatelessWidget {
  const _QuantityField({
    required this.controller,
    required this.onChanged,
    required this.onStep,
  });

  final TextEditingController controller;
  final VoidCallback onChanged;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    return _FieldFrame(
      label: 'Quantity',
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => onChanged(),
              decoration: const InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                fillColor: Colors.transparent,
                contentPadding: EdgeInsets.zero,
              ),
              style: const TextStyle(fontSize: 17),
            ),
          ),
          IconButton(
            onPressed: () => onStep(-1),
            icon: const FaIcon(FontAwesomeIcons.minus, size: 12),
          ),
          const VerticalDivider(color: AppColors.line, width: 0.4),
          IconButton(
            onPressed: () => onStep(1),
            icon: const FaIcon(FontAwesomeIcons.plus, size: 12),
          ),
        ],
      ),
    );
  }
}

class _FieldFrame extends StatelessWidget {
  const _FieldFrame({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.muted)),
        const SizedBox(height: 8),
        Container(
          height: 52,
          padding: const EdgeInsets.only(left: 14),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line, width: 0.4),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Align(alignment: Alignment.centerLeft, child: child),
        ),
      ],
    );
  }
}

class _QuickQuantityButtons extends StatelessWidget {
  const _QuickQuantityButtons({required this.onSelected});

  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const quantities = [1, 5, 10, 25];
    return Row(
      children: [
        for (final qty in quantities)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: qty == quantities.last ? 0 : 8),
              child: OutlinedButton(
                onPressed: () => onSelected(qty),
                child: Text(qty.toString()),
              ),
            ),
          ),
      ],
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.line, width: 0.4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _BalanceRows extends StatelessWidget {
  const _BalanceRows({
    required this.balance,
    required this.heldQty,
  });

  final double balance;
  final int heldQty;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _MetaRow(label: 'Available Balance', value: compactRupee(balance)),
        const SizedBox(height: 10),
        _MetaRow(label: 'Held Quantity', value: heldQty.toString()),
      ],
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: const TextStyle(color: AppColors.muted)),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.red.withValues(alpha: 0.12),
        border: Border.all(
          color: AppColors.red.withValues(alpha: 0.35),
          width: 0.4,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const FaIcon(
            FontAwesomeIcons.circleExclamation,
            color: AppColors.red,
            size: 14,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
  }
}
