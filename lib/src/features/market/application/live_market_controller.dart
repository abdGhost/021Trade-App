import 'package:flutter_riverpod/flutter_riverpod.dart';

enum LiveMarketCategory { all, banking, it, gainers, losers }

enum LiveMarketSort { marketCap, price, change }

class LiveMarketState {
  const LiveMarketState({
    required this.category,
    required this.sort,
  });

  final LiveMarketCategory category;
  final LiveMarketSort sort;

  LiveMarketState copyWith({
    LiveMarketCategory? category,
    LiveMarketSort? sort,
  }) {
    return LiveMarketState(
      category: category ?? this.category,
      sort: sort ?? this.sort,
    );
  }
}

final liveMarketControllerProvider =
    NotifierProvider<LiveMarketController, LiveMarketState>(
  LiveMarketController.new,
);

class LiveMarketController extends Notifier<LiveMarketState> {
  @override
  LiveMarketState build() {
    return const LiveMarketState(
      category: LiveMarketCategory.all,
      sort: LiveMarketSort.marketCap,
    );
  }

  void selectCategory(LiveMarketCategory category) {
    state = state.copyWith(category: category);
  }

  void selectSort(LiveMarketSort sort) {
    state = state.copyWith(sort: sort);
  }
}
