import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import 'cart_provider.dart';

class CashierScreen extends ConsumerWidget {
  const CashierScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);
    final count = ref.watch(cartCountProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Kasir')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (cart.isNotEmpty) ...[
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.shopping_cart),
                    title: const Text('Pesanan belum selesai'),
                    subtitle: Text('$count barang · ${formatRupiah(total)}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/pesanan'),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => ref.read(cartProvider.notifier).clear(),
                  child: const Text('Batalkan pesanan ini'),
                ),
                const SizedBox(height: 24),
              ],
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(72),
                    textStyle: const TextStyle(fontSize: 20)),
                onPressed: () {
                  ref.read(cartProvider.notifier).clear(); // pesanan baru = kosong
                  context.push('/pesanan');
                },
                icon: const Icon(Icons.add_shopping_cart, size: 28),
                label: const Text('Tambah Pesanan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}