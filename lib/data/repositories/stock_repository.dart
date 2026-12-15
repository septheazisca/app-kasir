import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

class StockException implements Exception {
  StockException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Satu baris riwayat pergerakan beserta nama barangnya.
class MovementEntry {
  MovementEntry(this.movement, this.productName);
  final StockMovement movement;
  final String productName;
}

class StockRepository {
  StockRepository(this._db);
  final AppDatabase _db;

  // ---------- READ ----------

  Stream<List<Product>> watchStockList({
    String query = '',
    bool onlyLow = false,
  }) {
    final q = _db.select(_db.products)
      ..where((t) {
        Expression<bool> c = t.isActive.equals(true);
        final text = query.trim();
        if (text.isNotEmpty) c = c & t.name.like('%$text%');
        if (onlyLow) {
          c = c &
              t.minStock.isBiggerThanValue(0) &
              t.stock.isSmallerOrEqual(t.minStock);
        }
        return c;
      })
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return q.watch();
  }

  Stream<Product?> watchProduct(int id) =>
      (_db.select(_db.products)..where((t) => t.id.equals(id)))
          .watchSingleOrNull();

  /// productId null = semua barang. Dibatasi 200 baris terbaru.
  Stream<List<MovementEntry>> watchMovements({int? productId, int limit = 200}) {
    final m = _db.stockMovements;
    final p = _db.products;

    final q = _db.select(m).join([
      innerJoin(p, p.id.equalsExp(m.productId)),
    ])
      ..orderBy([
        OrderingTerm.desc(m.createdAt),
        OrderingTerm.desc(m.id),
      ])
      ..limit(limit);

    if (productId != null) q.where(m.productId.equals(productId));

    return q.watch().map(
          (rows) => rows
              .map((r) => MovementEntry(r.readTable(m), r.readTable(p).name))
              .toList(),
        );
  }

  // ---------- WRITE ----------

  /// Barang masuk: stok bertambah [qty].
  Future<void> addStock({
    required int productId,
    required int qty,
    DateTime? date,
    String? note,
  }) async {
    if (qty <= 0) throw StockException('Jumlah harus lebih dari 0');

    await _db.transaction(() async {
      final p = await _getProduct(productId);

      await (_db.update(_db.products)..where((t) => t.id.equals(productId)))
          .write(ProductsCompanion(
        stock: Value(p.stock + qty),
        updatedAt: Value(DateTime.now()),
      ));

      await _db.into(_db.stockMovements).insert(
            StockMovementsCompanion.insert(
              productId: productId,
              type: StockMovementType.stockIn,
              qty: qty,
              note: Value(_clean(note)),
              createdAt: Value(date ?? DateTime.now()),
            ),
          );
    });
  }

  /// Koreksi (stock opname): set stok ke [newStock].
  Future<void> adjustStock({
    required int productId,
    required int newStock,
    required String reason,
  }) async {
    if (newStock < 0) throw StockException('Stok tidak boleh negatif');
    if (reason.trim().isEmpty) {
      throw StockException('Alasan koreksi wajib diisi');
    }

    await _db.transaction(() async {
      final p = await _getProduct(productId);
      final diff = newStock - p.stock;
      if (diff == 0) {
        throw StockException('Stok sudah sama, tidak ada yang diubah');
      }

      await (_db.update(_db.products)..where((t) => t.id.equals(productId)))
          .write(ProductsCompanion(
        stock: Value(newStock),
        updatedAt: Value(DateTime.now()),
      ));

      await _db.into(_db.stockMovements).insert(
            StockMovementsCompanion.insert(
              productId: productId,
              type: StockMovementType.adjustment,
              qty: diff,
              note: Value('${reason.trim()} (${p.stock} → $newStock)'),
            ),
          );
    });
  }

  // ---------- helper ----------

  Future<Product> _getProduct(int id) async {
    final p = await (_db.select(_db.products)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (p == null) throw StockException('Barang tidak ditemukan');
    return p;
  }

  String? _clean(String? s) {
    final t = s?.trim() ?? '';
    return t.isEmpty ? null : t;
  }
}