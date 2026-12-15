import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../cashier/cashier_providers.dart';

class HistoryRangeNotifier extends Notifier<DateTimeRange?> {
  @override
  DateTimeRange? build() => null;
  void set(DateTimeRange? r) => state = r;
}

final historyRangeProvider =
    NotifierProvider<HistoryRangeNotifier, DateTimeRange?>(
        HistoryRangeNotifier.new);

final historyProvider = StreamProvider<List<SaleTransaction>>((ref) {
  final r = ref.watch(historyRangeProvider);
  return ref.watch(transactionRepositoryProvider).watchTransactions(
        from: r == null
            ? null
            : DateTime(r.start.year, r.start.month, r.start.day),
        to: r == null
            ? null
            : DateTime(r.end.year, r.end.month, r.end.day + 1),
      );
});

final transactionProvider = StreamProvider.family<SaleTransaction?, int>(
  (ref, id) => ref.watch(transactionRepositoryProvider).watchById(id),
);

final transactionItemsProvider =
    StreamProvider.family<List<TransactionItem>, int>(
  (ref, id) => ref.watch(transactionRepositoryProvider).watchItems(id),
);