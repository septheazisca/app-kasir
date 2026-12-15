import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../data/database/tables.dart';
import '../../data/repositories/stock_repository.dart';

class MovementTile extends StatelessWidget {
  const MovementTile({super.key, required this.entry, this.showProduct = false});
  final MovementEntry entry;
  final bool showProduct;

  @override
  Widget build(BuildContext context) {
    final m = entry.movement;
    final scheme = Theme.of(context).colorScheme;

    final (label, icon) = switch (m.type) {
      StockMovementType.stockIn => ('Barang masuk', Icons.add_circle_outline),
      StockMovementType.outSale => ('Terjual', Icons.shopping_cart_outlined),
      StockMovementType.adjustment => ('Koreksi stok', Icons.tune),
      StockMovementType.voidReturn =>
        ('Transaksi dibatalkan', Icons.undo),
    };

    final positive = m.qty > 0;
    final color = positive ? Colors.green.shade700 : scheme.error;
    final hasNote = m.note != null && m.note!.isNotEmpty;

    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(showProduct ? '${entry.productName} · $label' : label),
      isThreeLine: hasNote,
      subtitle: Text([
        formatTanggal(m.createdAt),
        if (hasNote) m.note!,
      ].join('\n')),
      trailing: Text(
        positive ? '+${m.qty}' : '${m.qty}',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }
}

class MovementList extends StatelessWidget {
  const MovementList({super.key, required this.entries, this.showProduct = false});
  final List<MovementEntry> entries;
  final bool showProduct;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const Center(child: Text('Belum ada pergerakan stok'));
    }
    return ListView.separated(
      itemCount: entries.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) =>
          MovementTile(entry: entries[i], showProduct: showProduct),
    );
  }
}