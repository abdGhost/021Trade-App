import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/stock_symbols.dart';
import '../../../core/storage/local_storage_service.dart';
import '../domain/watchlist.dart';

class WatchlistState {
  const WatchlistState({
    required this.watchlists,
    required this.selectedId,
  });

  final List<Watchlist> watchlists;
  final String selectedId;

  Watchlist get selected {
    return watchlists.firstWhere(
      (watchlist) => watchlist.id == selectedId,
      orElse: () => watchlists.first,
    );
  }

  WatchlistState copyWith({
    List<Watchlist>? watchlists,
    String? selectedId,
  }) {
    return WatchlistState(
      watchlists: watchlists ?? this.watchlists,
      selectedId: selectedId ?? this.selectedId,
    );
  }
}

final watchlistControllerProvider =
    NotifierProvider<WatchlistController, WatchlistState>(
  WatchlistController.new,
);

class WatchlistController extends Notifier<WatchlistState> {
  static const _storageKey = 'watchlist_state';

  @override
  WatchlistState build() {
    final saved = ref.read(localStorageServiceProvider).getJson(_storageKey);
    if (saved != null) {
      final watchlists = [
        for (final item in saved['watchlists'] as List? ?? const [])
          if (item is Map<String, dynamic>) Watchlist.fromJson(item),
      ].where((watchlist) => watchlist.id.isNotEmpty).toList();
      final selectedId = saved['selectedId'] as String?;
      if (watchlists.isNotEmpty) {
        final safeSelectedId = watchlists.any((item) => item.id == selectedId)
            ? selectedId!
            : watchlists.first.id;
        return WatchlistState(
          selectedId: safeSelectedId,
          watchlists: watchlists,
        );
      }
    }

    return _defaultState;
  }

  static const _defaultState = WatchlistState(
    selectedId: 'default',
    watchlists: [
      Watchlist(
        id: 'default',
        name: 'My Watchlist',
        symbols: stockSymbols,
      ),
      Watchlist(
        id: 'banking',
        name: 'Banking',
        symbols: ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
      ),
      Watchlist(
        id: 'it',
        name: 'IT',
        symbols: ['TCS', 'INFY'],
      ),
    ],
  );

  void select(String id) {
    state = state.copyWith(selectedId: id);
    _save();
  }

  void create(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final id = 'watchlist_${DateTime.now().microsecondsSinceEpoch}';
    state = WatchlistState(
      watchlists: [
        ...state.watchlists,
        Watchlist(id: id, name: trimmed, symbols: const []),
      ],
      selectedId: id,
    );
    _save();
  }

  void renameSelected(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    state = state.copyWith(
      watchlists: [
        for (final watchlist in state.watchlists)
          if (watchlist.id == state.selectedId)
            watchlist.copyWith(name: trimmed)
          else
            watchlist,
      ],
    );
    _save();
  }

  void deleteSelected() {
    if (state.watchlists.length == 1) return;

    final remaining = [
      for (final watchlist in state.watchlists)
        if (watchlist.id != state.selectedId) watchlist,
    ];
    state = WatchlistState(
      watchlists: remaining,
      selectedId: remaining.first.id,
    );
    _save();
  }

  void addSymbol(String symbol) {
    final selected = state.selected;
    if (selected.symbols.contains(symbol)) return;

    _updateSelected([...selected.symbols, symbol]);
  }

  void removeSymbol(String symbol) {
    _updateSelected([
      for (final current in state.selected.symbols)
        if (current != symbol) current,
    ]);
  }

  void reorder(int oldIndex, int newIndex) {
    final symbols = [...state.selected.symbols];
    if (newIndex > oldIndex) newIndex -= 1;
    final symbol = symbols.removeAt(oldIndex);
    symbols.insert(newIndex, symbol);
    _updateSelected(symbols);
  }

  void _updateSelected(List<String> symbols) {
    state = state.copyWith(
      watchlists: [
        for (final watchlist in state.watchlists)
          if (watchlist.id == state.selectedId)
            watchlist.copyWith(symbols: symbols)
          else
            watchlist,
      ],
    );
    _save();
  }

  void _save() {
    ref.read(localStorageServiceProvider).setJson(_storageKey, {
      'selectedId': state.selectedId,
      'watchlists': [
        for (final watchlist in state.watchlists) watchlist.toJson()
      ],
    });
  }
}
