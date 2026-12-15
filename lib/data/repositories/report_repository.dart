import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

class DaySummary {
  const DaySummary({
    required this.date,
    required this.txCount,
    required this.revenue,
    required this.cost,
    required this.itemsSold,
  });

  final DateTime date; // tanggal lokal, jam 00:00
  final int txCount;
  final int revenue; // omzet
  final int cost; // modal (HPP)
  final int itemsSold;

  int get profit => revenue - cost;
}

class TopProduct {
  const TopProduct({required this.name, required this.qty, required this.revenue});
  final String name;
  final int qty;
  final int revenue;
}

class PeriodReport {
  const PeriodReport({required this.days, required this.topProducts});

  /// Hanya hari yang punya transaksi, urut tanggal.
  final List<DaySummary> days;

  /// Urut dari yang paling banyak terjual.
  final List<TopProduct> topProducts;

  int get txCount => days.fold<int>(0, (s, d) => s + d.txCount);
  int get revenue => days.fold<int>(0, (s, d) => s + d.revenue);
  int get cost => days.fold<int>(0, (s, d) => s + d.cost);
  int get itemsSold => days.fold<int>(0, (s, d) => s + d.itemsSold);
  int get profit => revenue - cost;
  bool get isEmpty => txCount == 0;

  DaySummary? get bestDay {
    if (days.isEmpty) return null;
    return days.reduce((a, b) => b.revenue > a.revenue ? b : a);
  }
}

class _DayAcc {
  int txCount = 0, revenue = 0, cost = 0, itemsSold = 0;
}

class _ProdAcc {
  _ProdAcc(this.name);
  final String name;
  int qty = 0, revenue = 0;
}

class ReportRepository {
  ReportRepository(this._db);
  final AppDatabase _db;

  /// Emit ulang otomatis saat tabel transaksi berubah (transaksi baru / void).
  Stream<PeriodReport> watchPeriod(DateTime from, DateTime to) => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {_db.transactions, _db.transactionItems},
      )
      .watch()
      .asyncMap((_) => period(from, to));

  /// [from] inklusif, [to] eksklusif. Hanya transaksi COMPLETED.
  Future<PeriodReport> period(DateTime from, DateTime to) async {
    final t = _db.transactions;
    final i = _db.transactionItems;

    final inRange = t.status.equalsValue(TransactionStatus.completed) &
        t.createdAt.isBiggerOrEqualValue(from) &
        t.createdAt.isSmallerThanValue(to);

    final txs = await (_db.select(t)..where((_) => inRange)).get();
    final rows = await (_db.select(i).join([
      innerJoin(t, t.id.equalsExp(i.transactionId)),
    ])
          ..where(inRange))
        .get();

    DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

    final byDay = <DateTime, _DayAcc>{};
    for (final tx in txs) {
      final a = byDay.putIfAbsent(dayOf(tx.createdAt), _DayAcc.new);
      a.txCount++;
      a.revenue += tx.totalAmount;
    }

    final byProduct = <int, _ProdAcc>{};
    for (final r in rows) {
      final item = r.readTable(i);
      final tx = r.readTable(t);

      final a = byDay.putIfAbsent(dayOf(tx.createdAt), _DayAcc.new);
      a.cost += item.buyPrice * item.qty;
      a.itemsSold += item.qty;

      final p = byProduct.putIfAbsent(
          item.productId, () => _ProdAcc(item.productName));
      p.qty += item.qty;
      p.revenue += item.subtotal;
    }

    final days = [
      for (final e in byDay.entries)
        DaySummary(
          date: e.key,
          txCount: e.value.txCount,
          revenue: e.value.revenue,
          cost: e.value.cost,
          itemsSold: e.value.itemsSold,
        ),
    ]..sort((a, b) => a.date.compareTo(b.date));

    final top = [
      for (final p in byProduct.values)
        TopProduct(name: p.name, qty: p.qty, revenue: p.revenue),
    ]..sort((a, b) {
        final c = b.qty.compareTo(a.qty);
        return c != 0 ? c : a.name.compareTo(b.name);
      });

    return PeriodReport(days: days, topProducts: top);
  }
}