import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/transaction_repository.dart';
import 'cart_provider.dart';
import 'cashier_providers.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  // Salinan keranjang saat layar dibuka. Keranjang asli dikosongkan
  // setelah transaksi sukses, tapi layar ini tidak ikut berubah.
  late final List<CartItem> _items;
  late final int _total;

  final _paid = TextEditingController();
  bool _saving = false;
  String? _error;

  static const _quick = [5000, 10000, 20000, 50000, 100000];

  @override
  void initState() {
    super.initState();
    _items = ref.read(cartProvider);
    _total = _items.fold(0, (s, e) => s + e.subtotal);
    if (_items.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/kasir');
      });
    }
  }

  @override
  void dispose() {
    _paid.dispose();
    super.dispose();
  }

  int get _paidValue => int.tryParse(_paid.text) ?? 0;

  void _setPaid(int v) {
    final s = v.toString();
    setState(() {
      _paid.value = TextEditingValue(
        text: s,
        selection: TextSelection.collapsed(offset: s.length),
      );
    });
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final tx = await ref.read(transactionRepositoryProvider).checkout(
            lines: [
              for (final e in _items)
                SaleLine(
                  productId: e.productId,
                  productName: e.name,
                  qty: e.qty,
                  sellPrice: e.sellPrice,
                  buyPrice: e.buyPrice,
                ),
            ],
            paidAmount: _paidValue,
          );

      // Segera kosongkan keranjang supaya tidak bisa terbayar dua kali.
      ref.read(cartProvider.notifier).clear();

      if (!mounted) return;
      await _showSuccess(tx);
      if (mounted) context.go('/kasir'); // Day 6: ganti ke layar struk
    } on TransactionException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal menyimpan transaksi: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _showSuccess(SaleTransaction tx) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.check_circle,
            color: Colors.green.shade700, size: 56),
        title: const Text('Transaksi berhasil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tx.invoiceNo),
            const SizedBox(height: 16),
            const Text('Kembalian'),
            Text(
              formatRupiah(tx.changeAmount),
              style: Theme.of(ctx)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Transaksi Baru'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final paid = _paidValue;
    final enough = _total > 0 && paid >= _total;
    final diff = (paid - _total).abs();
    final anyOver = _items.any((e) => e.overStock);

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Pembayaran')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        for (final e in _items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${e.name}\n'
                                    '${e.qty} x ${formatRupiah(e.sellPrice)}',
                                  ),
                                ),
                                Text(formatRupiah(e.subtotal)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (anyOver) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Ada barang yang jumlahnya melebihi stok di sistem. '
                    'Stok barang itu akan menjadi minus.',
                    style: TextStyle(color: scheme.error),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total belanja',
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      formatRupiah(_total),
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonal(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48)),
                      onPressed: () => _setPaid(_total),
                      child: const Text('Uang Pas'),
                    ),
                    for (final v in _quick)
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48)),
                        onPressed: () => _setPaid(v),
                        child: Text(formatRupiah(v)),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _paid,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(9),
                  ],
                  onChanged: (_) => setState(() {}),
                  style: Theme.of(context).textTheme.headlineSmall,
                  decoration: const InputDecoration(
                    labelText: 'Uang dibayar',
                    prefixText: 'Rp ',
                  ),
                ),
                const SizedBox(height: 16),
                if (paid > 0)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: enough
                          ? Colors.green.shade50
                          : scheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          enough ? 'Kembalian' : 'Kurang',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          formatRupiah(diff),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: enough
                                    ? Colors.green.shade800
                                    : scheme.error,
                              ),
                        ),
                      ],
                    ),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: TextStyle(color: scheme.error)),
                ],
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: (enough && !_saving) ? _finish : null,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Selesai'),
            ),
          ),
        ),
      ),
    );
  }
}