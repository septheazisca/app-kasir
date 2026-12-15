import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'movement_widgets.dart';
import 'stock_providers.dart';
import 'stock_sheets.dart';

class StockDetailScreen extends ConsumerWidget {
  const StockDetailScreen({super.key, required this.productId});
  final int productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productAsync = ref.watch(stockProductProvider(productId));
    final movements = ref.watch(movementsProvider(productId));
    final scheme = Theme.of(context).colorScheme;

    return productAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Error: $e')),
      ),
      data: (p) {
        if (p == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Barang tidak ditemukan')),
          );
        }
        final low = p.minStock > 0 && p.stock <= p.minStock;

        return Scaffold(
          appBar: AppBar(title: Text(p.name)),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text('Stok saat ini',
                            style: Theme.of(context).textTheme.labelLarge),
                        Text(
                          '${p.stock} ${p.unit}',
                          style: Theme.of(context).textTheme.displaySmall,
                        ),
                        if (p.minStock > 0)
                          Text('Batas minimum: ${p.minStock}'),
                        if (p.stock == 0)
                          Text('Stok habis',
                              style: TextStyle(color: scheme.error))
                        else if (low)
                          Text('Stok menipis',
                              style: TextStyle(color: scheme.error)),
                        if (!p.isActive)
                          const Text('Barang nonaktif'),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: p.isActive
                            ? () => showAddStockSheet(context, p)
                            : null,
                        icon: const Icon(Icons.add),
                        label: const Text('Tambah'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52)),
                        onPressed: p.isActive
                            ? () => showAdjustStockSheet(context, p)
                            : null,
                        icon: const Icon(Icons.tune),
                        label: const Text('Koreksi'),
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: Text('Riwayat pergerakan',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const Divider(height: 1),
              Expanded(
                child: movements.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (list) => MovementList(entries: list),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}