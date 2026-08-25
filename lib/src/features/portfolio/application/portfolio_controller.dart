import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_storage_service.dart';
import '../../holdings/data/mock_holdings.dart';
import '../../holdings/domain/holding.dart';

enum OrderSide { buy, sell }

class TradeOrder {
  const TradeOrder({
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
  });

  final String symbol;
  final OrderSide side;
  final int quantity;
  final double price;

  double get value => quantity * price;

  factory TradeOrder.fromJson(Map<String, dynamic> json) {
    final sideName = json['side'] as String? ?? OrderSide.buy.name;
    return TradeOrder(
      symbol: json['symbol'] as String? ?? '',
      side: sideName == OrderSide.sell.name ? OrderSide.sell : OrderSide.buy,
      quantity: json['quantity'] as int? ?? 0,
      price: (json['price'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'side': side.name,
      'quantity': quantity,
      'price': price,
    };
  }
}

class PortfolioState {
  const PortfolioState({
    required this.balance,
    required this.holdings,
    required this.orders,
  });

  final double balance;
  final List<Holding> holdings;
  final List<TradeOrder> orders;

  int quantityFor(String symbol) {
    return holdings
        .where((holding) => holding.symbol == symbol)
        .fold(0, (sum, holding) => sum + holding.quantity);
  }

  PortfolioState copyWith({
    double? balance,
    List<Holding>? holdings,
    List<TradeOrder>? orders,
  }) {
    return PortfolioState(
      balance: balance ?? this.balance,
      holdings: holdings ?? this.holdings,
      orders: orders ?? this.orders,
    );
  }
}

final portfolioControllerProvider =
    NotifierProvider<PortfolioController, PortfolioState>(
  PortfolioController.new,
);

class PortfolioController extends Notifier<PortfolioState> {
  static const _storageKey = 'portfolio_state';

  @override
  PortfolioState build() {
    final saved = ref.read(localStorageServiceProvider).getJson(_storageKey);
    if (saved != null) {
      return PortfolioState(
        balance: (saved['balance'] as num?)?.toDouble() ?? 125000,
        holdings: [
          for (final item in saved['holdings'] as List? ?? const [])
            if (item is Map<String, dynamic>) Holding.fromJson(item),
        ].where((holding) => holding.symbol.isNotEmpty).toList(),
        orders: [
          for (final item in saved['orders'] as List? ?? const [])
            if (item is Map<String, dynamic>) TradeOrder.fromJson(item),
        ].where((order) => order.symbol.isNotEmpty).toList(),
      );
    }

    return const PortfolioState(
      balance: 125000,
      holdings: mockHoldings,
      orders: [],
    );
  }

  String? placeOrder(TradeOrder order) {
    if (order.quantity <= 0) {
      return 'Enter a valid quantity';
    }

    return switch (order.side) {
      OrderSide.buy => _buy(order),
      OrderSide.sell => _sell(order),
    };
  }

  String? _buy(TradeOrder order) {
    if (order.value > state.balance) {
      return 'Insufficient balance';
    }

    final current = _holdingFor(order.symbol);
    final holdings = [...state.holdings];
    if (current == null) {
      holdings.add(
        Holding(
          symbol: order.symbol,
          quantity: order.quantity,
          avgCost: order.price,
        ),
      );
    } else {
      final totalQty = current.quantity + order.quantity;
      final totalCost = current.quantity * current.avgCost + order.value;
      final updated = Holding(
        symbol: order.symbol,
        quantity: totalQty,
        avgCost: totalCost / totalQty,
      );
      final index =
          holdings.indexWhere((holding) => holding.symbol == order.symbol);
      holdings[index] = updated;
    }

    state = state.copyWith(
      balance: state.balance - order.value,
      holdings: holdings,
      orders: [order, ...state.orders],
    );
    _save();
    return null;
  }

  String? _sell(TradeOrder order) {
    final current = _holdingFor(order.symbol);
    if (current == null || order.quantity > current.quantity) {
      return 'Not enough quantity in holdings';
    }

    final holdings = [...state.holdings];
    final index =
        holdings.indexWhere((holding) => holding.symbol == order.symbol);
    final remaining = current.quantity - order.quantity;
    if (remaining == 0) {
      holdings.removeAt(index);
    } else {
      holdings[index] = Holding(
        symbol: current.symbol,
        quantity: remaining,
        avgCost: current.avgCost,
      );
    }

    state = state.copyWith(
      balance: state.balance + order.value,
      holdings: holdings,
      orders: [order, ...state.orders],
    );
    _save();
    return null;
  }

  Holding? _holdingFor(String symbol) {
    for (final holding in state.holdings) {
      if (holding.symbol == symbol) return holding;
    }
    return null;
  }

  void _save() {
    ref.read(localStorageServiceProvider).setJson(_storageKey, {
      'balance': state.balance,
      'holdings': [for (final holding in state.holdings) holding.toJson()],
      'orders': [for (final order in state.orders) order.toJson()],
    });
  }
}
