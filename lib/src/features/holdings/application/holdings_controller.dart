import 'package:flutter_riverpod/flutter_riverpod.dart';

enum HoldingsFilter { all, positive, negative }

enum HoldingsSort { pnl, symbol, value }

class HoldingsViewState {
  const HoldingsViewState({
    required this.filter,
    required this.sort,
  });

  final HoldingsFilter filter;
  final HoldingsSort sort;

  HoldingsViewState copyWith({
    HoldingsFilter? filter,
    HoldingsSort? sort,
  }) {
    return HoldingsViewState(
      filter: filter ?? this.filter,
      sort: sort ?? this.sort,
    );
  }
}

final holdingsControllerProvider =
    NotifierProvider<HoldingsController, HoldingsViewState>(
  HoldingsController.new,
);

class HoldingsController extends Notifier<HoldingsViewState> {
  @override
  HoldingsViewState build() {
    return const HoldingsViewState(
      filter: HoldingsFilter.all,
      sort: HoldingsSort.pnl,
    );
  }

  void selectFilter(HoldingsFilter filter) {
    state = state.copyWith(filter: filter);
  }

  void selectSort(HoldingsSort sort) {
    state = state.copyWith(sort: sort);
  }
}
