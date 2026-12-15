import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_mobile/data/database/app_database.dart';
import 'package:kasir_mobile/data/repositories/report_repository.dart';
import 'package:kasir_mobile/data/repositories/transaction_repository.dart';

void main() {
  late AppDatabase db;
  late TransactionRepository tx;
  late ReportRepository report;
  late int gulaId;
  late int minyakId;

  SaleLine gula(int qty) => SaleLine(
      productId: gulaId,
      productName: 'Gula',
      qty: qty,
      sellPrice: 15000,
      buyPrice: 12000);

  SaleLine minyak(int qty) => SaleLine(
      productId: minyakId,
      productName: 'Minyak',
      qty: qty,
      sellPrice: 20000,
      buyPrice: 17000);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    tx = TransactionRepository(db);
    report = ReportRepository(db);
    gulaId = await db.into(db.products).insert(ProductsCompanion.insert(
        name: 'Gula', sellPrice: 15000, stock: const Value(100)));
    minyakId = await db.into(db.products).insert(ProductsCompanion.insert(
        name: 'Minyak', sellPrice: 20000, stock: const Value(100)));
  });

  tearDown(() async => db.close());

  test('rekap harian, bulanan, dan void konsisten', () async {
    // 10 Des: gula x2 + minyak x1 = 50.000 (modal 41.000)
    await tx.checkout(
        lines: [gula(2), minyak(1)],
        paidAmount: 50000,
        now: DateTime(2026, 12, 10, 10));
    // 11 Des: gula x1 = 15.000 (modal 12.000)
    await tx.checkout(
        lines: [gula(1)], paidAmount: 15000, now: DateTime(2026, 12, 11, 9));
    // 11 Des: minyak x1 lalu dibatalkan
    final voided = await tx.checkout(
        lines: [minyak(1)], paidAmount: 20000, now: DateTime(2026, 12, 11, 12));
    await tx.voidTransaction(voided.id);

    final d10 = await report.period(DateTime(2026, 12, 10), DateTime(2026, 12, 11));
    expect(d10.txCount, 1);
    expect(d10.revenue, 50000);
    expect(d10.cost, 41000);
    expect(d10.profit, 9000);
    expect(d10.itemsSold, 3);

    final d11 = await report.period(DateTime(2026, 12, 11), DateTime(2026, 12, 12));
    expect(d11.txCount, 1); // yang void tidak dihitung
    expect(d11.revenue, 15000);
    expect(d11.profit, 3000);

    final month = await report.period(DateTime(2026, 12), DateTime(2027, 1));
    expect(month.txCount, 2);
    expect(month.revenue, 65000);
    expect(month.profit, 12000);
    expect(month.days.length, 2);

    // bulanan == jumlah harian
    expect(month.txCount, d10.txCount + d11.txCount);
    expect(month.revenue, d10.revenue + d11.revenue);
    expect(month.cost, d10.cost + d11.cost);

    expect(month.topProducts.first.name, 'Gula');
    expect(month.topProducts.first.qty, 3);
    expect(month.bestDay!.date, DateTime(2026, 12, 10));
  });

  test('periode kosong menghasilkan nol', () async {
    final r = await report.period(DateTime(2026, 11), DateTime(2026, 12));
    expect(r.isEmpty, isTrue);
    expect(r.revenue, 0);
    expect(r.bestDay, isNull);
  });
}