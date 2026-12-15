import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/report_repository.dart';
import '../cashier/cashier_providers.dart';
import '../stock/stock_providers.dart';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(ref.watch(databaseProvider)),
);

class SelectedDayNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => dateOnly(DateTime.now());
  void set(DateTime d) => state = dateOnly(d);
  void shift(int days) =>
      state = DateTime(state.year, state.month, state.day + days);
  void reset() => state = dateOnly(DateTime.now());
}

final selectedDayProvider =
    NotifierProvider<SelectedDayNotifier, DateTime>(SelectedDayNotifier.new);

class SelectedMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final n = DateTime.now();
    return DateTime(n.year, n.month);
  }

  void set(DateTime d) => state = DateTime(d.year, d.month);
  void shift(int months) => state = DateTime(state.year, state.month + months);
  void reset() {
    final n = DateTime.now();
    state = DateTime(n.year, n.month);
  }
}

final selectedMonthProvider =
    NotifierProvider<SelectedMonthNotifier, DateTime>(
        SelectedMonthNotifier.new);

final dailyReportProvider = StreamProvider<PeriodReport>((ref) {
  final d = ref.watch(selectedDayProvider);
  return ref
      .watch(reportRepositoryProvider)
      .watchPeriod(d, DateTime(d.year, d.month, d.day + 1));
});

final dailyTransactionsProvider = StreamProvider<List<SaleTransaction>>((ref) {
  final d = ref.watch(selectedDayProvider);
  return ref
      .watch(transactionRepositoryProvider)
      .watchTransactions(from: d, to: DateTime(d.year, d.month, d.day + 1));
});

final monthlyReportProvider = StreamProvider<PeriodReport>((ref) {
  final m = ref.watch(selectedMonthProvider);
  return ref
      .watch(reportRepositoryProvider)
      .watchPeriod(m, DateTime(m.year, m.month + 1));
});

final lowStockProvider = StreamProvider<List<Product>>(
  (ref) => ref.watch(stockRepositoryProvider).watchStockList(onlyLow: true),
);

