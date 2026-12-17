import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import 'seeder.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Products,
  StockMovements,
  Transactions,
  TransactionItems,
  Users,
  Settings,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'kasir_mobile'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          // wasCreated = true hanya saat file database baru dibuat
          if (kDebugMode && details.wasCreated) {
            await seedOwner(this);
            await seedProducts(this);
          }
        },
      );
}