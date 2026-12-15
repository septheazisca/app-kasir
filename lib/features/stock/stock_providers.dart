import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/stock_repository.dart';

final stockRepositoryProvider = Provider<StockRepository>(
  (ref) => StockRepository(ref.watch(databaseProvider)),
);

typedef StockFilter = ({String query, bool onlyLow});

class StockFilterNotifier extends Notifier<StockFilter> {
  @override
  StockFilter build() => (query: '', onlyLow: false);

  void setQuery(String q) => state = (query: q, onlyLow: state.onlyLow);
  void setOnlyLow(bool v) => state = (query: state.query, onlyLow: v);
}

final stockFilterProvider =
    NotifierProvider<StockFilterNotifier, StockFilter>(StockFilterNotifier.new);

final stockListProvider = StreamProvider<List<Product>>((ref) {
  final f = ref.watch(stockFilterProvider);
  return ref
      .watch(stockRepositoryProvider)
      .watchStockList(query: f.query, onlyLow: f.onlyLow);
});

final stockProductProvider = StreamProvider.family<Product?, int>(
  (ref, id) => ref.watch(stockRepositoryProvider).watchProduct(id),
);

/// productId null = semua barang
final movementsProvider = StreamProvider.family<List<MovementEntry>, int?>(
  (ref, productId) =>
      ref.watch(stockRepositoryProvider).watchMovements(productId: productId),
);