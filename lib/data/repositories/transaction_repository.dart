import 'package:drift/drift.dart';
import 'package:intl/intl.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

class TransactionException implements Exception {
  TransactionException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Satu baris belanja yang akan disimpan (nilai sudah berupa snapshot).
class SaleLine {
  const SaleLine({
    required this.productId,
    required this.productName,
    required this.qty,
    required this.sellPrice,
    required this.buyPrice,
  });

  final int productId;
  final String productName;
  final int qty;
  final int sellPrice;
  final int buyPrice;

  int get subtotal => sellPrice * qty;
}

class TransactionRepository {
  TransactionRepository(this._db);
  final AppDatabase _db;

  // ---------- CHECKOUT ----------

  Future<SaleTransaction> checkout({
    required List<SaleLine> lines,
    required int paidAmount,
    DateTime? now,
  }) async {
    if (lines.isEmpty) throw TransactionException('Keranjang kosong');
    if (lines.any((l) => l.qty <= 0)) {
      throw TransactionException('Jumlah barang tidak valid');
    }

    final total = lines.fold<int>(0, (s, l) => s + l.subtotal);
    if (paidAmount < total) {
      throw TransactionException('Uang bayar kurang dari total');
    }
    final time = now ?? DateTime.now();

    return _db.transaction(() async {
      final invoiceNo = await _nextInvoiceNo(time);

      final txId = await _db
          .into(_db.transactions)
          .insert(
            TransactionsCompanion.insert(
              invoiceNo: invoiceNo,
              totalAmount: total,
              paidAmount: paidAmount,
              changeAmount: paidAmount - total,
              status: TransactionStatus.completed,
              createdAt: Value(time),
            ),
          );

      for (final l in lines) {
        final p = await (_db.select(
          _db.products,
        )..where((t) => t.id.equals(l.productId))).getSingleOrNull();
        if (p == null || !p.isActive) {
          throw TransactionException(
            'Barang "${l.productName}" tidak tersedia',
          );
        }

        await _db
            .into(_db.transactionItems)
            .insert(
              TransactionItemsCompanion.insert(
                transactionId: txId,
                productId: l.productId,
                productName: l.productName,
                qty: l.qty,
                sellPrice: l.sellPrice,
                buyPrice: l.buyPrice,
                subtotal: l.subtotal,
              ),
            );

        await (_db.update(_db.products)..where((t) => t.id.equals(p.id))).write(
          ProductsCompanion(
            stock: Value(p.stock - l.qty),
            updatedAt: Value(time),
          ),
        );

        await _db
            .into(_db.stockMovements)
            .insert(
              StockMovementsCompanion.insert(
                productId: p.id,
                type: StockMovementType.outSale,
                qty: -l.qty,
                refTransactionId: Value(txId),
                createdAt: Value(time),
              ),
            );
      }

      return (_db.select(
        _db.transactions,
      )..where((t) => t.id.equals(txId))).getSingle();
    });
  }

  // ---------- VOID ----------

  /// Batalkan transaksi: status jadi VOID, stok dikembalikan.
  Future<void> voidTransaction(int id) async {
    await _db.transaction(() async {
      final tx = await (_db.select(
        _db.transactions,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (tx == null) throw TransactionException('Transaksi tidak ditemukan');
      if (tx.status == TransactionStatus.voided) {
        throw TransactionException('Transaksi sudah dibatalkan');
      }

      final items = await (_db.select(
        _db.transactionItems,
      )..where((t) => t.transactionId.equals(id))).get();
      final now = DateTime.now();

      await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
        const TransactionsCompanion(status: Value(TransactionStatus.voided)),
      );

      for (final it in items) {
        final p = await (_db.select(
          _db.products,
        )..where((t) => t.id.equals(it.productId))).getSingle();

        await (_db.update(_db.products)..where((t) => t.id.equals(p.id))).write(
          ProductsCompanion(
            stock: Value(p.stock + it.qty),
            updatedAt: Value(now),
          ),
        );

        await _db
            .into(_db.stockMovements)
            .insert(
              StockMovementsCompanion.insert(
                productId: p.id,
                type: StockMovementType.voidReturn,
                qty: it.qty,
                note: Value('Batal ${tx.invoiceNo}'),
                refTransactionId: Value(id),
                createdAt: Value(now),
              ),
            );
      }
    });
  }

  // ---------- READ (dipakai Day 6) ----------

  Future<SaleTransaction?> getById(int id) => (_db.select(
    _db.transactions,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<TransactionItem>> getItems(int transactionId) => (_db.select(
    _db.transactionItems,
  )..where((t) => t.transactionId.equals(transactionId))).get();

  Stream<SaleTransaction?> watchById(int id) => (_db.select(
    _db.transactions,
  )..where((t) => t.id.equals(id))).watchSingleOrNull();

  Stream<List<TransactionItem>> watchItems(int transactionId) =>
      (_db.select(_db.transactionItems)
            ..where((t) => t.transactionId.equals(transactionId))
            ..orderBy([(t) => OrderingTerm.asc(t.id)]))
          .watch();

  /// [from] inklusif, [to] eksklusif. Keduanya opsional. Termasuk yang VOID.
  Stream<List<SaleTransaction>> watchTransactions({
    DateTime? from,
    DateTime? to,
    int limit = 500,
  }) {
    final q = _db.select(_db.transactions)
      ..where((t) {
        Expression<bool> c = const Constant(true);
        if (from != null) c = c & t.createdAt.isBiggerOrEqualValue(from);
        if (to != null) c = c & t.createdAt.isSmallerThanValue(to);
        return c;
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.createdAt),
        (t) => OrderingTerm.desc(t.id),
      ])
      ..limit(limit);
    return q.watch();
  }

  // ---------- helper ----------

  Future<String> _nextInvoiceNo(DateTime t) async {
    final prefix = 'TRX-${DateFormat('yyyyMMdd').format(t)}-';
    final cnt = _db.transactions.id.count();
    final row =
        await (_db.selectOnly(_db.transactions)
              ..addColumns([cnt])
              ..where(_db.transactions.invoiceNo.like('$prefix%')))
            .getSingle();
    final next = (row.read(cnt) ?? 0) + 1;
    return '$prefix${next.toString().padLeft(4, '0')}';
  }
}
