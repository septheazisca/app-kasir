import 'package:bcrypt/bcrypt.dart';
import 'package:drift/drift.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../data/database/app_database.dart';

class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository(this._db, this._storage);

  final AppDatabase _db;
  final FlutterSecureStorage _storage;
  static const _sessionKey = 'session_user_id';

  Future<bool> hasAccount() async =>
      (await _db.select(_db.users).get()).isNotEmpty;

  Future<void> register(String username, String password) async {
    final u = username.trim().toLowerCase();
    if (u.isEmpty) throw AuthException('Username wajib diisi');
    if (password.length < 6) throw AuthException('Password minimal 6 karakter');
    if (await hasAccount()) throw AuthException('Akun sudah pernah dibuat');

    final hash = BCrypt.hashpw(password, BCrypt.gensalt());
    final id = await _db
        .into(_db.users)
        .insert(UsersCompanion.insert(username: u, passwordHash: hash));
    await _storage.write(key: _sessionKey, value: id.toString());
  }

  Future<void> login(String username, String password) async {
    final u = username.trim().toLowerCase();
    final user = await (_db.select(
      _db.users,
    )..where((t) => t.username.equals(u))).getSingleOrNull();

    if (user == null || !BCrypt.checkpw(password, user.passwordHash)) {
      throw AuthException('Username atau password salah');
    }
    await _storage.write(key: _sessionKey, value: user.id.toString());
  }

  /// true jika ada sesi tersimpan dan user-nya masih ada di database.
  /// true jika ada sesi tersimpan dan user-nya masih ada di database.
  Future<bool> restoreSession() async {
    try {
      return (await _currentUser()) != null;
    } catch (_) {
      // penyimpanan aman rusak/tidak terbaca: anggap belum login
      return false;
    }
  }

  Future<User?> _currentUser() async {
    final raw = await _storage.read(key: _sessionKey);
    final id = int.tryParse(raw ?? '');
    if (id == null) return null;
    return (_db.select(
      _db.users,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> changePassword(String oldPassword, String newPassword) async {
    final user = await _currentUser();
    if (user == null) {
      throw AuthException('Sesi tidak valid, silakan login ulang');
    }
    if (!BCrypt.checkpw(oldPassword, user.passwordHash)) {
      throw AuthException('Password lama salah');
    }
    if (newPassword.length < 6) {
      throw AuthException('Password baru minimal 6 karakter');
    }
    if (newPassword == oldPassword) {
      throw AuthException('Password baru harus berbeda dari yang lama');
    }

    final hash = BCrypt.hashpw(newPassword, BCrypt.gensalt());
    await (_db.update(_db.users)..where((t) => t.id.equals(user.id))).write(
      UsersCompanion(passwordHash: Value(hash)),
    );
  }

  Future<void> logout() => _storage.delete(key: _sessionKey);
}
