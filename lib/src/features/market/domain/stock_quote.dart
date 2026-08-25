class StockQuote {
  const StockQuote({
    required this.symbol,
    required this.name,
    required this.ltp,
    required this.change,
    required this.changePercent,
  });

  final String symbol;
  final String name;
  final double ltp;
  final double change;
  final double changePercent;
}
