import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../products/product_providers.dart';
import '../../data/providers.dart';
import '../../data/repositories/transaction_repository.dart';

class CashierQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String q) => state = q;
}

final cashierQueryProvider =
    NotifierProvider<CashierQueryNotifier, String>(CashierQueryNotifier.new);

final cashierProductsProvider = StreamProvider<List<Product>>((ref) {
  final q = ref.watch(cashierQueryProvider);
  return ref.watch(productRepositoryProvider).watchProducts(query: q);
});

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepository(ref.watch(databaseProvider)),
);

