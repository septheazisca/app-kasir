import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

class ProductException implements Exception {
  ProductException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ProductRepository {
  ProductRepository(this._db);
  final AppDatabase _db;

  // ---------- READ ----------

  Stream<List<Product>> watchProducts({
    String query = '',
    String? category,
    bool showInactive = false,
  }) {
    final q = _db.select(_db.products)
      ..where((t) {
        Expression<bool> cond = const Constant(true);
        // showInactive = true -> hanya tampilkan yang nonaktif
        cond = cond & t.isActive.equals(!showInactive);
        final text = query.trim();
        if (text.isNotEmpty) cond = cond & t.name.like('%$text%');
        if (category != null) cond = cond & t.category.equals(category);
        return cond;
      })
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return q.watch();
  }

  Stream<List<String>> watchCategories() {
    final p = _db.products;
    final q = _db.selectOnly(p, distinct: true)
      ..addColumns([p.category])
      ..where(p.category.isNotNull() & p.isActive.equals(true))
      ..orderBy([OrderingTerm.asc(p.category)]);
    return q.watch().map(
          (rows) => rows.map((r) => r.read(p.category)!).toList(),
        );
  }

  Future<Product?> getById(int id) =>
      (_db.select(_db.products)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  // ---------- CREATE ----------

  Future<int> create({
    required String name,
    String? category,
    required String unit,
    required int buyPrice,
    required int sellPrice,
    required int stock,
    required int minStock,
    String? barcode,
  }) async {
    final n = name.trim();
    _validate(n, buyPrice, sellPrice, stock, minStock);
    await _ensureNameFree(n);

    return _db.transaction(() async {
      final id = await _db.into(_db.products).insert(
            ProductsCompanion.insert(
              name: n,
              sellPrice: sellPrice,
              category: Value(category),
              unit: Value(unit.trim().isEmpty ? 'pcs' : unit.trim()),
              buyPrice: Value(buyPrice),
              stock: Value(stock),
              minStock: Value(minStock),
              barcode: Value(barcode),
            ),
          );
      if (stock > 0) {
        await _db.into(_db.stockMovements).insert(
              StockMovementsCompanion.insert(
                productId: id,
                type: StockMovementType.stockIn,
                qty: stock,
                note: const Value('Stok awal'),
              ),
            );
      }
      return id;
    });
  }

  // ---------- UPDATE ----------

  /// Stok sengaja tidak bisa diubah di sini (lewat modul Stok).
  Future<void> updateProduct(
    int id, {
    required String name,
    String? category,
    required String unit,
    required int buyPrice,
    required int sellPrice,
    required int minStock,
    String? barcode,
  }) async {
    final n = name.trim();
    _validate(n, buyPrice, sellPrice, 0, minStock);
    await _ensureNameFree(n, exceptId: id);

    await (_db.update(_db.products)..where((t) => t.id.equals(id))).write(
      ProductsCompanion(
        name: Value(n),
        category: Value(category),
        unit: Value(unit.trim().isEmpty ? 'pcs' : unit.trim()),
        buyPrice: Value(buyPrice),
        sellPrice: Value(sellPrice),
        minStock: Value(minStock),
        barcode: Value(barcode),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> setActive(int id, bool active) async {
    await (_db.update(_db.products)..where((t) => t.id.equals(id))).write(
      ProductsCompanion(
        isActive: Value(active),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // ---------- DELETE ----------

  /// Return true jika dihapus permanen, false jika hanya dinonaktifkan.
  Future<bool> deleteProduct(int id) {
    return _db.transaction(() async {
      final used = await (_db.select(_db.transactionItems)
            ..where((t) => t.productId.equals(id))
            ..limit(1))
          .get();

      if (used.isNotEmpty) {
        await setActive(id, false);
        return false;
      }

      await (_db.delete(_db.stockMovements)
            ..where((t) => t.productId.equals(id)))
          .go();
      await (_db.delete(_db.products)..where((t) => t.id.equals(id))).go();
      return true;
    });
  }

  // ---------- helper ----------

  void _validate(String name, int buy, int sell, int stock, int minStock) {
    if (name.isEmpty) throw ProductException('Nama barang wajib diisi');
    if (name.length > 100) throw ProductException('Nama maksimal 100 karakter');
    if (sell <= 0) throw ProductException('Harga jual harus lebih dari 0');
    if (buy < 0 || stock < 0 || minStock < 0) {
      throw ProductException('Angka tidak boleh negatif');
    }
  }

  Future<void> _ensureNameFree(String name, {int? exceptId}) async {
    final q = _db.select(_db.products)
      ..where((t) => t.name.lower().equals(name.toLowerCase()));
    if (exceptId != null) {
      q.where((t) => t.id.equals(exceptId).not());
    }
    final found = await q.get();
    if (found.isEmpty) return;
    throw ProductException(
      found.first.isActive
          ? 'Nama barang sudah dipakai'
          : 'Barang "$name" sudah ada tapi nonaktif. '
              'Aktifkan lewat chip "Nonaktif" di daftar barang.',
    );
  }
}