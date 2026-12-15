import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../data/database/app_database.dart';
import 'cart_provider.dart';
import 'cashier_providers.dart';

class OrderScreen extends ConsumerStatefulWidget {
  const OrderScreen({super.key});

  @override
  ConsumerState<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends ConsumerState<OrderScreen> {
  @override
  void initState() {
    super.initState();
    // pencarian selalu mulai kosong
    Future.microtask(() {
      if (mounted) ref.read(cashierQueryProvider.notifier).set('');
    });
  }

  Future<void> _clear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kosongkan pesanan?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Kosongkan')),
        ],
      ),
    );
    if (ok == true) ref.read(cartProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(cashierProductsProvider);
    final cart = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);
    final count = ref.watch(cartCountProvider);
    final scheme = Theme.of(context).colorScheme;
    final qtyOf = {for (final e in cart) e.productId: e.qty};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan Baru'),
        actions: [
          if (cart.isNotEmpty)
            IconButton(
              tooltip: 'Kosongkan',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: _clear,
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: ref.read(cashierQueryProvider.notifier).set,
              decoration: const InputDecoration(
                hintText: 'Cari barang',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: products.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (list) {
                if (list.isEmpty) {
                  return const Center(child: Text('Barang tidak ditemukan'));
                }
                return ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final p = list[i];
                    return _OrderRow(product: p, qty: qtyOf[p.id] ?? 0);
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: Material(
        elevation: 8,
        color: scheme.surface,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total ($count barang)',
                          style: Theme.of(context).textTheme.labelMedium),
                      Text(
                        formatRupiah(total),
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 170,
                  child: FilledButton(
                    onPressed: cart.isEmpty ? null : () => context.push('/bayar'),
                    child: const Text('Lanjut'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderRow extends ConsumerWidget {
  const _OrderRow({required this.product, required this.qty});
  final Product product;
  final int qty;

  Future<void> _typeQty(BuildContext context, WidgetRef ref) async {
    final c = TextEditingController(text: qty > 0 ? '$qty' : '');
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(product.name),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(labelText: 'Jumlah (${product.unit})'),
          onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v) ?? 0),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, int.tryParse(c.text) ?? 0),
              child: const Text('OK')),
        ],
      ),
    );
    c.dispose();
    if (result != null) {
      ref.read(cartProvider.notifier).setQtyFor(product, result);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(cartProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final over = qty > product.stock;

    return Container(
      color: qty > 0 ? scheme.primaryContainer.withOpacity(0.25) : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name,
                    style: Theme.of(context).textTheme.titleMedium),
                Text('${formatRupiah(product.sellPrice)} / ${product.unit}'
                    '  ·  Stok ${product.stock}'),
                if (over)
                  Text('Melebihi stok',
                      style: TextStyle(color: scheme.error, fontSize: 12)),
              ],
            ),
          ),
          if (qty > 0)
            IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              onPressed: () => notifier.setQtyFor(product, qty - 1),
            ),
          InkWell(
            onTap: () => _typeQty(context, ref),
            child: Container(
              constraints: const BoxConstraints(minWidth: 40),
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: over ? scheme.error : scheme.outline),
                ),
              ),
              child: Text(
                '$qty',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: over ? scheme.error : null,
                    ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => notifier.setQtyFor(product, qty + 1),
          ),
        ],
      ),
    );
  }
}