import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../data/database/app_database.dart';
import '../../data/database/tables.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.tx});
  final SaleTransaction tx;

  @override
  Widget build(BuildContext context) {
    final voided = tx.status == TransactionStatus.voided;
    final scheme = Theme.of(context).colorScheme;

    return ListTile(
      title: Text(tx.invoiceNo),
      subtitle: Text(formatTanggal(tx.createdAt)),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            formatRupiah(tx.totalAmount),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              decoration: voided ? TextDecoration.lineThrough : null,
            ),
          ),
          if (voided)
            Text('Dibatalkan',
                style: TextStyle(color: scheme.error, fontSize: 12)),
        ],
      ),
      onTap: () => context.push('/transaksi/${tx.id}'),
    );
  }
}