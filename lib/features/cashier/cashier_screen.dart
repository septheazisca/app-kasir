import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import 'cart_provider.dart';
import 'cart_sheet.dart';
import 'cashier_providers.dart';

class CashierScreen extends ConsumerWidget {
  const CashierScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(cashierProductsProvider);
    final cart = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);
    final count = ref.watch(cartCountProvider);
    final scheme = Theme.of(context).colorScheme;

    // jumlah per barang di keranjang, untuk badge di daftar
    final qtyInCart = {for (final e in cart) e.productId: e.qty};

    return Scaffold(
      appBar: AppBar(title: const Text('Kasir')),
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
                    final inCart = qtyInCart[p.id] ?? 0;
                    final empty = p.stock <= 0;
                    return ListTile(
                      title: Text(p.name),
                      subtitle: Text(
                        '${formatRupiah(p.sellPrice)} / ${p.unit}'
                        '  ·  Stok ${p.stock}',
                      ),
                      trailing: inCart > 0
                          ? Badge(
                              label: Text('$inCart'),
                              child: const Icon(Icons.shopping_cart),
                            )
                          : (empty
                              ? Text('Habis',
                                  style: TextStyle(
                                      color: scheme.error,
                                      fontWeight: FontWeight.bold))
                              : null),
                      onTap: () {
                        if (empty) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(SnackBar(
                              content: Text(
                                  'Stok ${p.name} habis di sistem. '
                                  'Ditambahkan, cek stok fisiknya.'),
                            ));
                        }
                        ref.read(cartProvider.notifier).add(p);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : Material(
              elevation: 8,
              color: scheme.surface,
              child: SafeArea(
                top: false,
                child: InkWell(
                  onTap: () => showCartSheet(context),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: Row(
                      children: [
                        Badge(
                          label: Text('$count'),
                          child: const Icon(Icons.shopping_cart, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Total',
                                  style:
                                      Theme.of(context).textTheme.labelMedium),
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
                        const Icon(Icons.keyboard_arrow_up),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}