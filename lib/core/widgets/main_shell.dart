import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.point_of_sale), label: 'Kasir'),
          NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined), label: 'Barang'),
          NavigationDestination(
              icon: Icon(Icons.warehouse_outlined), label: 'Stok'),
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Riwayat'),
          NavigationDestination(icon: Icon(Icons.menu), label: 'Lainnya'),
        ],
      ),
    );
  }
}