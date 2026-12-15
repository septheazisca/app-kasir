import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_mobile/data/database/app_database.dart';
import 'package:kasir_mobile/data/database/tables.dart';
import 'package:kasir_mobile/data/repositories/transaction_repository.dart';

void main() {
  late AppDatabase db;
  late TransactionRepository repo;
  late int gulaId;
  late int minyakId;

  Future<int> stockOf(int id) async => (await (db.select(db.products)
            ..where((t) => t.id.equals(id)))
          .getSingle())
      .stock;

  Future<int> countTx() async =>
      (await db.select(db.transactions).get()).length;

  // gula x2 (15.000) + minyak x1 (20.000) = 50.000
  List<SaleLine> cart() => [
        SaleLine(
            productId: gulaId,
            productName: 'Gula',
            qty: 2,
            sellPrice: 15000,
            buyPrice: 12000),
        SaleLine(
            productId: minyakId,
            productName: 'Minyak',
            qty: 1,
            sellPrice: 20000,
            buyPrice: 17000),
      ];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = TransactionRepository(db);
    gulaId = await db.into(db.products).insert(ProductsCompanion.insert(
        name: 'Gula',
        sellPrice: 15000,
        buyPrice: const Value(12000),
        stock: const Value(10)));
    minyakId = await db.into(db.products).insert(ProductsCompanion.insert(
        name: 'Minyak',
        sellPrice: 20000,
        buyPrice: const Value(17000),
        stock: const Value(5)));
  });

  tearDown(() async => db.close());

  test('checkout gula x2 + minyak x1 tersimpan dengan benar', () async {
    final tx = await repo.checkout(lines: cart(), paidAmount: 100000);

    expect(tx.totalAmount, 50000);
    expect(tx.paidAmount, 100000);
    expect(tx.changeAmount, 50000);
    expect(tx.status, TransactionStatus.completed);
    expect(tx.invoiceNo, matches(RegExp(r'^TRX-\d{8}-0001$')));

    final items = await db.select(db.transactionItems).get();
    expect(items.length, 2);
    expect(items.fold<int>(0, (s, e) => s + e.subtotal), 50000);

    expect(await stockOf(gulaId), 8);
    expect(await stockOf(minyakId), 4);

    final moves = await db.select(db.stockMovements).get();
    expect(moves.length, 2);
    expect(
      moves.every((m) =>
          m.type == StockMovementType.outSale &&
          m.qty < 0 &&
          m.refTransactionId == tx.id),
      isTrue,
    );
  });

  test('uang bayar kurang ditolak dan tidak ada yang tersimpan', () async {
    await expectLater(
      repo.checkout(lines: cart(), paidAmount: 49999),
      throwsA(isA<TransactionException>()),
    );
    expect(await countTx(), 0);
    expect(await stockOf(gulaId), 10);
  });

  test('gagal di tengah proses: semuanya dibatalkan (atomik)', () async {
    final lines = [
      ...cart(),
      const SaleLine(
          productId: 9999,
          productName: 'Barang hantu',
          qty: 1,
          sellPrice: 1000,
          buyPrice: 500),
    ];

    await expectLater(
      repo.checkout(lines: lines, paidAmount: 100000),
      throwsA(isA<TransactionException>()),
    );

    expect(await countTx(), 0);
    expect((await db.select(db.transactionItems).get()).length, 0);
    expect((await db.select(db.stockMovements).get()).length, 0);
    expect(await stockOf(gulaId), 10);
    expect(await stockOf(minyakId), 5);
  });

  test('nomor invoice berurutan', () async {
    final a = await repo.checkout(lines: cart(), paidAmount: 50000);
    final b = await repo.checkout(lines: cart(), paidAmount: 50000);
    expect(a.invoiceNo, endsWith('-0001'));
    expect(b.invoiceNo, endsWith('-0002'));
  });

  test('perubahan harga setelah transaksi tidak mengubah riwayat', () async {
    await repo.checkout(lines: cart(), paidAmount: 50000);

    await (db.update(db.products)..where((t) => t.id.equals(gulaId)))
        .write(const ProductsCompanion(sellPrice: Value(99999)));

    final items = await db.select(db.transactionItems).get();
    final gula = items.firstWhere((e) => e.productId == gulaId);
    expect(gula.sellPrice, 15000);
    expect(gula.buyPrice, 12000);
  });

  test('void mengembalikan stok dan menandai transaksi batal', () async {
    final tx = await repo.checkout(lines: cart(), paidAmount: 50000);
    expect(await stockOf(gulaId), 8);

    await repo.voidTransaction(tx.id);

    expect(await stockOf(gulaId), 10);
    expect(await stockOf(minyakId), 5);

    final after = await repo.getById(tx.id);
    expect(after!.status, TransactionStatus.voided);

    final returns = (await db.select(db.stockMovements).get())
        .where((m) => m.type == StockMovementType.voidReturn)
        .toList();
    expect(returns.length, 2);
    expect(returns.every((m) => m.qty > 0), isTrue);

    // void dua kali ditolak, stok tidak berubah lagi
    await expectLater(
      repo.voidTransaction(tx.id),
      throwsA(isA<TransactionException>()),
    );
    expect(await stockOf(gulaId), 10);
  });
}