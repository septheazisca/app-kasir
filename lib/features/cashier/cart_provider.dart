import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';

class CartItem {
  const CartItem({
    required this.productId,
    required this.name,
    required this.unit,
    required this.sellPrice,
    required this.buyPrice,
    required this.stock,
    required this.qty,
  });

  final int productId;
  final String name;
  final String unit;
  final int sellPrice;
  final int buyPrice;
  final int stock; // stok saat ditambahkan, untuk peringatan
  final int qty;

  int get subtotal => sellPrice * qty;
  bool get overStock => qty > stock;

  CartItem copyWith({int? qty}) => CartItem(
    productId: productId,
    name: name,
    unit: unit,
    sellPrice: sellPrice,
    buyPrice: buyPrice,
    stock: stock,
    qty: qty ?? this.qty,
  );
}

class CartNotifier extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() => const [];

  /// Tap barang: jumlah +1 (atau masuk keranjang dengan jumlah 1).
  void add(Product p) {
    final i = state.indexWhere((e) => e.productId == p.id);
    if (i == -1) {
      state = [
        ...state,
        CartItem(
          productId: p.id,
          name: p.name,
          unit: p.unit,
          sellPrice: p.sellPrice,
          buyPrice: p.buyPrice,
          stock: p.stock,
          qty: 1,
        ),
      ];
    } else {
      setQty(p.id, state[i].qty + 1);
    }
  }

  /// Set jumlah suatu barang langsung. Barang masuk keranjang jika belum ada.
  void setQtyFor(Product p, int qty) {
    final i = state.indexWhere((e) => e.productId == p.id);
    if (i == -1) {
      if (qty <= 0) return;
      state = [
        ...state,
        CartItem(
          productId: p.id,
          name: p.name,
          unit: p.unit,
          sellPrice: p.sellPrice,
          buyPrice: p.buyPrice,
          stock: p.stock,
          qty: qty,
        ),
      ];
    } else {
      setQty(p.id, qty);
    }
  }

  /// qty <= 0 menghapus item dari keranjang.
  void setQty(int productId, int qty) {
    if (qty <= 0) {
      remove(productId);
      return;
    }
    state = [
      for (final e in state)
        if (e.productId == productId) e.copyWith(qty: qty) else e,
    ];
  }

  void remove(int productId) {
    state = state.where((e) => e.productId != productId).toList();
  }

  void clear() => state = const [];
}

final cartProvider = NotifierProvider<CartNotifier, List<CartItem>>(
  CartNotifier.new,
);

final cartTotalProvider = Provider<int>(
  (ref) => ref.watch(cartProvider).fold(0, (sum, e) => sum + e.subtotal),
);

final cartCountProvider = Provider<int>(
  (ref) => ref.watch(cartProvider).fold(0, (sum, e) => sum + e.qty),
);
