import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'stock_providers.dart';

class StockListScreen extends ConsumerWidget {
  const StockListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(stockFilterProvider);
    final notifier = ref.read(stockFilterProvider.notifier);
    final products = ref.watch(stockListProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stok'),
        actions: [
          IconButton(
            tooltip: 'Riwayat pergerakan stok',
            icon: const Icon(Icons.history),
            onPressed: () => context.push('/stok/riwayat'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              onChanged: notifier.setQuery,
              decoration: const InputDecoration(
                hintText: 'Cari nama barang',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                avatar: const Icon(Icons.warning_amber_rounded, size: 18),
                label: const Text('Stok menipis'),
                selected: filter.onlyLow,
                onSelected: notifier.setOnlyLow,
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
                  return Center(
                    child: Text(filter.onlyLow
                        ? 'Tidak ada barang dengan stok menipis'
                        : 'Belum ada barang'),
                  );
                }
                return ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final p = list[i];
                    final low = p.minStock > 0 && p.stock <= p.minStock;
                    final empty = p.stock == 0;
                    return ListTile(
                      title: Text(p.name),
                      subtitle: Text(
                        p.minStock > 0
                            ? 'Batas minimum: ${p.minStock} ${p.unit}'
                            : p.unit,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (empty)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Chip(
                                label: const Text('Habis'),
                                backgroundColor: scheme.errorContainer,
                                visualDensity: VisualDensity.compact,
                              ),
                            )
                          else if (low)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Icon(Icons.warning_amber_rounded,
                                  color: scheme.error),
                            ),
                          Text(
                            '${p.stock}',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ],
                      ),
                      onTap: () => context.push('/stok/${p.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}