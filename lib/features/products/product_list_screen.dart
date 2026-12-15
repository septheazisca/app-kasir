import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import 'product_providers.dart';

class ProductListScreen extends ConsumerWidget {
  const ProductListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(productFilterProvider);
    final notifier = ref.read(productFilterProvider.notifier);
    final products = ref.watch(productsProvider);
    final categories = ref.watch(categoriesProvider).value ?? const <String>[];
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Barang')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/barang/tambah'),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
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
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _chip('Semua', filter.category == null,
                    () => notifier.setCategory(null)),
                for (final c in categories)
                  _chip(c, filter.category == c, () => notifier.setCategory(c)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    label: const Text('Nonaktif'),
                    selected: filter.showInactive,
                    onSelected: notifier.setShowInactive,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: products.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (list) {
                if (list.isEmpty) {
                  return const Center(child: Text('Belum ada barang'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 88), // ruang FAB
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final p = list[i];
                    final low = p.isActive &&
                        p.minStock > 0 &&
                        p.stock <= p.minStock;
                    return ListTile(
                      isThreeLine: true,
                      title: Text(
                        p.name,
                        style: p.isActive
                            ? null
                            : TextStyle(
                                color: Theme.of(context).disabledColor,
                                decoration: TextDecoration.lineThrough,
                              ),
                      ),
                      subtitle: Text(
                        '${formatRupiah(p.sellPrice)} / ${p.unit}\n'
                        'Stok: ${p.stock}'
                        '${p.category != null ? '  ·  ${p.category}' : ''}',
                      ),
                      trailing: low
                          ? Icon(Icons.warning_amber_rounded,
                              color: scheme.error)
                          : (!p.isActive ? const Text('Nonaktif') : null),
                      onTap: () => context.push('/barang/${p.id}'),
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

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
        ),
      );
}