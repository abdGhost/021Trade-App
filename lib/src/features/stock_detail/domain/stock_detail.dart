class StockDetail {
  const StockDetail({
    required this.symbol,
    required this.rank,
    required this.marketCap,
    required this.marketDominance,
    required this.circulatingSupply,
    required this.maxSupply,
    required this.totalSupply,
    required this.totalVolume,
    required this.rating,
    required this.reviews,
    required this.points,
  });

  final String symbol;
  final int rank;
  final double marketCap;
  final double marketDominance;
  final double circulatingSupply;
  final double maxSupply;
  final double totalSupply;
  final double totalVolume;
  final double rating;
  final int reviews;
  final List<PricePoint> points;
}

class PricePoint {
  const PricePoint({
    required this.timeLabel,
    required this.price,
  });

  final String timeLabel;
  final double price;
}
