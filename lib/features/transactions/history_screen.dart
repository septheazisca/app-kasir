import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import 'transaction_providers.dart';
import 'transaction_tile.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  Future<void> _pick(
      BuildContext context, WidgetRef ref, DateTimeRange? current) async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: current,
    );
    if (r != null && context.mounted) {
      ref.read(historyRangeProvider.notifier).set(r);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(historyRangeProvider);
    final list = ref.watch(historyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Transaksi'),
        actions: [
          IconButton(
            tooltip: 'Filter tanggal',
            icon: const Icon(Icons.date_range),
            onPressed: () => _pick(context, ref, range),
          ),
        ],
      ),
      body: Column(
        children: [
          if (range != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Chip(
                  label: Text('${formatTanggalSaja(range.start)} – '
                      '${formatTanggalSaja(range.end)}'),
                  onDeleted: () =>
                      ref.read(historyRangeProvider.notifier).set(null),
                ),
              ),
            ),
          Expanded(
            child: list.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (txs) {
                if (txs.isEmpty) {
                  return Center(
                    child: Text(range == null
                        ? 'Belum ada transaksi'
                        : 'Tidak ada transaksi pada rentang ini'),
                  );
                }
                return ListView.separated(
                  itemCount: txs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) => TransactionTile(tx: txs[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
