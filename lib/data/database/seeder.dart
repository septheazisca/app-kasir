import 'dart:math';

import 'package:bcrypt/bcrypt.dart';
import 'package:drift/drift.dart';

import '../repositories/transaction_repository.dart';
import 'app_database.dart';
import 'tables.dart';

const demoUsername = 'admin';
const demoPassword = 'admin123';

/// Buat akun demo kalau belum ada akun sama sekali.
/// Kalau akun sudah ada dan [resetPassword] true, password-nya dikembalikan
/// ke [demoPassword]. Mengembalikan username yang berlaku.
Future<String> seedOwner(AppDatabase db, {bool resetPassword = false}) async {
  final hash = BCrypt.hashpw(demoPassword, BCrypt.gensalt());
  final users = await db.select(db.users).get();

  if (users.isEmpty) {
    await db.into(db.users).insert(
          UsersCompanion.insert(username: demoUsername, passwordHash: hash),
        );
    return demoUsername;
  }

  if (resetPassword) {
    await (db.update(db.users)..where((t) => t.id.equals(users.first.id)))
        .write(UsersCompanion(passwordHash: Value(hash)));
  }
  return users.first.username;
}

/// Barang contoh. Dilewati kalau tabel products sudah berisi.
Future<void> seedProducts(AppDatabase db) async {
  final existing = await db.select(db.products).get();
  if (existing.isNotEmpty) return;

  // (nama, kategori, satuan, harga beli, harga jual, stok, batas minimum)
  const items = [
    ('Gula Pasir 1 kg', 'Sembako', 'kg', 13000, 15000, 120, 20),
    ('Minyak Goreng 1 L', 'Sembako', 'liter', 16000, 18500, 100, 20),
    ('Beras 5 kg', 'Sembako', 'pcs', 62000, 68000, 60, 10),
    ('Telur', 'Sembako', 'kg', 26000, 29000, 80, 15),
    ('Kopi Sachet', 'Minuman', 'pcs', 1200, 2000, 200, 50),
    ('Teh Botol', 'Minuman', 'botol', 3500, 5000, 150, 30),
    ('Air Mineral 600 ml', 'Minuman', 'botol', 2000, 3500, 180, 40),
    ('Mie Instan', 'Makanan', 'pcs', 2800, 3500, 200, 50),
    ('Biskuit', 'Makanan', 'bungkus', 5000, 7000, 90, 20),
    ('Sabun Mandi', 'Kebersihan', 'pcs', 3000, 4500, 70, 15),
    ('Detergen 800 g', 'Kebersihan', 'bungkus', 14000, 17000, 5, 10), // menipis
    ('Rokok', 'Lainnya', 'bungkus', 24000, 27000, 0, 10), // habis
  ];

  for (final (name, cat, unit, buy, sell, stock, min) in items) {
    final id = await db.into(db.products).insert(
          ProductsCompanion.insert(
            name: name,
            sellPrice: sell,
            category: Value(cat),
            unit: Value(unit),
            buyPrice: Value(buy),
            stock: Value(stock),
            minStock: Value(min),
          ),
        );
    if (stock > 0) {
      await db.into(db.stockMovements).insert(
            StockMovementsCompanion.insert(
              productId: id,
              type: StockMovementType.stockIn,
              qty: stock,
              note: const Value('Stok awal'),
            ),
          );
    }
  }
}

/// Transaksi contoh 14 hari terakhir (supaya laporan ada isinya).
/// Dilewati kalau sudah ada transaksi.
Future<void> seedTransactions(AppDatabase db) async {
  if ((await db.select(db.transactions).get()).isNotEmpty) return;

  final products = await (db.select(db.products)
        ..where((t) => t.isActive.equals(true) & t.stock.isBiggerThanValue(0)))
      .get();
  if (products.isEmpty) return;

  final repo = TransactionRepository(db);
  final rnd = Random(42); // seed tetap: hasilnya selalu sama
  final today = DateTime.now();

  for (var daysAgo = 14; daysAgo >= 1; daysAgo--) {
    final txPerDay = 2 + rnd.nextInt(4);
    for (var k = 0; k < txPerDay; k++) {
      final picked = [...products]..shuffle(rnd);
      final lines = [
        for (final p in picked.take(1 + rnd.nextInt(3)))
          SaleLine(
            productId: p.id,
            productName: p.name,
            qty: 1 + rnd.nextInt(3),
            sellPrice: p.sellPrice,
            buyPrice: p.buyPrice,
          ),
      ];
      final total = lines.fold<int>(0, (s, l) => s + l.subtotal);
      final paid = ((total + 4999) ~/ 5000) * 5000; // bulatkan ke atas

      await repo.checkout(
        lines: lines,
        paidAmount: paid,
        now: DateTime(today.year, today.month, today.day - daysAgo,
            8 + k, rnd.nextInt(60)),
      );
    }
  }
}