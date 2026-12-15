import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'movement_widgets.dart';
import 'stock_providers.dart';

class MovementHistoryScreen extends ConsumerWidget {
  const MovementHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movements = ref.watch(movementsProvider(null));
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Stok')),
      body: movements.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (list) => MovementList(entries: list, showProduct: true),
      ),
    );
  }
}