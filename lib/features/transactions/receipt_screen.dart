import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../data/database/tables.dart';
import '../../data/repositories/settings_repository.dart';
import '../settings/settings_providers.dart';
import 'transaction_providers.dart';

class ReceiptScreen extends ConsumerWidget {
  const ReceiptScreen({super.key, required this.id, this.fromCheckout = false});
  final int id;
  final bool fromCheckout; // true: baru selesai bayar, tampilkan Transaksi Baru

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txAsync = ref.watch(transactionProvider(id));
    final items = ref.watch(transactionItemsProvider(id)).value ?? const [];
    final profile =
        ref.watch(storeProfileProvider).value ?? StoreProfile.defaults;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Struk')),
      body: txAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (tx) {
          if (tx == null) {
            return const Center(child: Text('Transaksi tidak ditemukan'));
          }
          final voided = tx.status == TransactionStatus.voided;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(profile.name,
                            textAlign: TextAlign.center,
                            style: text.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        if (profile.address.isNotEmpty)
                          Text(profile.address, textAlign: TextAlign.center),
                        if (profile.phone.isNotEmpty)
                          Text('Telp ${profile.phone}',
                              textAlign: TextAlign.center),
                        const Divider(height: 24),
                        if (voided)
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(8),
                            color: scheme.errorContainer,
                            child: Text(
                              'DIBATALKAN',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: scheme.onErrorContainer,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        _line('No', tx.invoiceNo),
                        _line('Tanggal', formatTanggal(tx.createdAt)),
                        const Divider(height: 24),
                        for (final it in items) ...[
                          Text(it.productName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                          _line('${it.qty} x ${formatRupiah(it.sellPrice)}',
                              formatRupiah(it.subtotal)),
                          const SizedBox(height: 8),
                        ],
                        const Divider(height: 24),
                        _line('Total', formatRupiah(tx.totalAmount),
                            bold: true),
                        _line('Bayar', formatRupiah(tx.paidAmount)),
                        _line('Kembali', formatRupiah(tx.changeAmount)),
                        if (profile.receiptFooter.isNotEmpty) ...[
                          const Divider(height: 24),
                          Text(profile.receiptFooter,
                              textAlign: TextAlign.center),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: fromCheckout
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: () => context.go('/kasir'),
                  child: const Text('Transaksi Baru'),
                ),
              ),
            )
          : null,
    );
  }

  Widget _line(String left, String right, {bool bold = false}) {
    final style = bold
        ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(child: Text(left, style: style)),
          const SizedBox(width: 12),
          Text(right, style: style),
        ],
      ),
    );
  }
}