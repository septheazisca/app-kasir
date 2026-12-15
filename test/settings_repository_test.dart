import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_mobile/data/database/app_database.dart';
import 'package:kasir_mobile/data/repositories/settings_repository.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SettingsRepository(db);
  });
  tearDown(() async => db.close());

  test('belum disimpan: memakai nilai bawaan', () async {
    final p = await repo.getProfile();
    expect(p.name, 'Warung');
    expect(p.receiptFooter, StoreProfile.defaults.receiptFooter);
  });

  test('simpan lalu baca, dan simpan ulang menimpa', () async {
    await repo.saveProfile(const StoreProfile(
        name: 'Warung Bu Sri',
        address: 'Jl. Mawar 1',
        phone: '0812',
        receiptFooter: 'Makasih ya'));
    var p = await repo.getProfile();
    expect(p.name, 'Warung Bu Sri');
    expect(p.address, 'Jl. Mawar 1');

    await repo.saveProfile(const StoreProfile(
        name: 'Warung Baru', address: '', phone: '', receiptFooter: ''));
    p = await repo.getProfile();
    expect(p.name, 'Warung Baru');
    expect(p.receiptFooter, '');
  });
}