import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../products/product_providers.dart';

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