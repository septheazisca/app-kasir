import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../data/database/app_database.dart';
import '../../data/database/tables.dart';
import '../../data/repositories/transaction_repository.dart';
import '../cashier/cashier_providers.dart';
import 'transaction_providers.dart';

class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txAsync = ref.watch(transactionProvider(id));
    final items = ref.watch(transactionItemsProvider(id)).value ?? const [];
    final scheme = Theme.of(context).colorScheme;

    return txAsync.when(
      loading: () => Scaffold(
          appBar: AppBar(),
          body: const Center(child: CircularProgressIndicator())),
      error: (e, _) =>
          Scaffold(appBar: AppBar(), body: Center(child: Text('Error: $e'))),
      data: (tx) {
        if (tx == null) {
          return Scaffold(
              appBar: AppBar(),
              body: const Center(child: Text('Transaksi tidak ditemukan')));
        }
        final voided = tx.status == TransactionStatus.voided;

        return Scaffold(
          appBar: AppBar(title: Text(tx.invoiceNo)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (voided)
                Card(
                  color: scheme.errorContainer,
                  child: ListTile(
                    leading:
                        Icon(Icons.cancel, color: scheme.onErrorContainer),
                    title: Text('Transaksi ini dibatalkan',
                        style: TextStyle(color: scheme.onErrorContainer)),
                  ),
                ),
              Text(formatTanggal(tx.createdAt)),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      for (final it in items)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text('${it.productName}\n'
                                    '${it.qty} x ${formatRupiah(it.sellPrice)}'),
                              ),
                              Text(formatRupiah(it.subtotal)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _row(context, 'Total', formatRupiah(tx.totalAmount), bold: true),
              _row(context, 'Uang bayar', formatRupiah(tx.paidAmount)),
              _row(context, 'Kembalian', formatRupiah(tx.changeAmount)),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: () => context.push('/struk/${tx.id}'),
                    icon: const Icon(Icons.receipt_long),
                    label: const Text('Lihat Struk'),
                  ),
                  if (!voided) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scheme.error,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: () => _void(context, ref, tx),
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Batalkan Transaksi'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _row(BuildContext context, String l, String r, {bool bold = false}) {
    final style = bold
        ? Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.bold)
        : Theme.of(context).textTheme.bodyLarge;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(l, style: style), Text(r, style: style)],
      ),
    );
  }

  Future<void> _void(
      BuildContext context, WidgetRef ref, SaleTransaction tx) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan transaksi?'),
        content: Text('${tx.invoiceNo} akan ditandai batal dan stok semua '
            'barangnya dikembalikan. Tindakan ini tidak bisa diurungkan.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Tidak')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ya, batalkan')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(transactionRepositoryProvider).voidTransaction(tx.id);
      messenger.showSnackBar(const SnackBar(
          content: Text('Transaksi dibatalkan, stok dikembalikan')));
    } on TransactionException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}