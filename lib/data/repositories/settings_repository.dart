import 'package:drift/drift.dart';

import '../database/app_database.dart';

class StoreProfile {
  const StoreProfile({
    required this.name,
    required this.address,
    required this.phone,
    required this.receiptFooter,
  });

  final String name;
  final String address;
  final String phone;
  final String receiptFooter;

  static const defaults = StoreProfile(
    name: 'Warung',
    address: '',
    phone: '',
    receiptFooter: 'Terima kasih atas kunjungan Anda',
  );
}

class SettingsRepository {
  SettingsRepository(this._db);
  final AppDatabase _db;

  static const _kName = 'store_name';
  static const _kAddress = 'store_address';
  static const _kPhone = 'store_phone';
  static const _kFooter = 'receipt_footer';

  Stream<StoreProfile> watchProfile() =>
      _db.select(_db.settings).watch().map(_toProfile);

  Future<StoreProfile> getProfile() async =>
      _toProfile(await _db.select(_db.settings).get());

  /// Dipakai di Day 7.
  Future<void> saveProfile(StoreProfile p) async {
    await _db.batch((b) {
      b.insertAllOnConflictUpdate(_db.settings, [
        SettingsCompanion.insert(key: _kName, value: p.name),
        SettingsCompanion.insert(key: _kAddress, value: p.address),
        SettingsCompanion.insert(key: _kPhone, value: p.phone),
        SettingsCompanion.insert(key: _kFooter, value: p.receiptFooter),
      ]);
    });
  }

  StoreProfile _toProfile(List<Setting> rows) {
    final m = {for (final r in rows) r.key: r.value};
    const d = StoreProfile.defaults;
    final name = m[_kName]?.trim() ?? '';
    return StoreProfile(
      name: name.isEmpty ? d.name : name,
      address: m[_kAddress] ?? d.address,
      phone: m[_kPhone] ?? d.phone,
      receiptFooter: m[_kFooter] ?? d.receiptFooter,
    );
  }
}