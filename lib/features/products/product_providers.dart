import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/product_repository.dart';

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepository(ref.watch(databaseProvider)),
);

class ProductFilter {
  const ProductFilter({
    this.query = '',
    this.category,
    this.showInactive = false,
  });

  final String query;
  final String? category;
  final bool showInactive;

  @override
  bool operator ==(Object other) =>
      other is ProductFilter &&
      other.query == query &&
      other.category == category &&
      other.showInactive == showInactive;

  @override
  int get hashCode => Object.hash(query, category, showInactive);
}

class ProductFilterNotifier extends Notifier<ProductFilter> {
  @override
  ProductFilter build() => const ProductFilter();

  void setQuery(String q) => state = ProductFilter(
      query: q, category: state.category, showInactive: state.showInactive);

  void setCategory(String? c) => state = ProductFilter(
      query: state.query, category: c, showInactive: state.showInactive);

  void setShowInactive(bool v) => state = ProductFilter(
      query: state.query, category: state.category, showInactive: v);
}

final productFilterProvider =
    NotifierProvider<ProductFilterNotifier, ProductFilter>(
        ProductFilterNotifier.new);

final productsProvider = StreamProvider<List<Product>>((ref) {
  final f = ref.watch(productFilterProvider);
  return ref.watch(productRepositoryProvider).watchProducts(
        query: f.query,
        category: f.category,
        showInactive: f.showInactive,
      );
});

final categoriesProvider = StreamProvider<List<String>>(
  (ref) => ref.watch(productRepositoryProvider).watchCategories(),
);