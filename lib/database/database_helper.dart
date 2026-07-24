import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../models/transaksi.dart';

/// DatabaseHelper: Singleton untuk mengelola semua operasi SQLite
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'kas_pintar.db');

    return await openDatabase(
      path,
      version: 2,           // ← naik ke versi 2
      onCreate: _onCreate,
      onUpgrade: _onUpgrade, // ← tambah migrasi
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        email TEXT,
        role TEXT NOT NULL DEFAULT 'kasir',
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        price INTEGER NOT NULL,
        category TEXT NOT NULL CHECK(category IN ('KasMasuk', 'KasKeluar')),
        description TEXT NOT NULL
      )
    ''');

    await _insertDefaultUsers(db);
  }

  /// Migrasi dari versi 1 → 2: tambah kolom role
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
          "ALTER TABLE users ADD COLUMN role TEXT NOT NULL DEFAULT 'kasir'");
      // Set user 'admin' menjadi role admin
      await db.execute(
          "UPDATE users SET role = 'admin' WHERE username = 'admin'");
    }
  }

  Future<void> _insertDefaultUsers(Database db) async {
    final now = DateTime.now().toIso8601String();
    await db.insert('users', {
      'username': 'admin',
      'password': _hashPassword('admin123'),
      'email': 'admin@example.com',
      'role': 'admin',
      'created_at': now,
    });
    await db.insert('users', {
      'username': 'kasir',
      'password': _hashPassword('kasir123'),
      'email': 'kasir@example.com',
      'role': 'kasir',
      'created_at': now,
    });
    await db.insert('users', {
      'username': 'user1',
      'password': _hashPassword('pass123'),
      'email': 'user1@example.com',
      'role': 'kasir',
      'created_at': now,
    });
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  // ── USER OPERATIONS ──────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> loginUser(
      String username, String password) async {
    final db = await database;
    final hashed = _hashPassword(password);
    final result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, hashed],
    );
    return result.isNotEmpty ? result.first : null;
  }

  Future<String?> registerUser(
      String username, String password, String email,
      {String role = 'kasir'}) async {
    final db = await database;
    try {
      await db.insert('users', {
        'username': username,
        'password': _hashPassword(password),
        'email': email,
        'role': role,
        'created_at': DateTime.now().toIso8601String(),
      });
      return null;
    } catch (e) {
      if (e.toString().contains('UNIQUE')) return 'Username sudah digunakan';
      return 'Gagal mendaftar: $e';
    }
  }

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final db = await database;
    return await db.query('users',
        columns: ['id', 'username', 'email', 'role', 'created_at']);
  }

  Future<bool> deleteUser(int id) async {
    final db = await database;
    final count = await db.delete('users', where: 'id = ?', whereArgs: [id]);
    return count > 0;
  }

  // ── TRANSAKSI OPERATIONS ─────────────────────────────────────────────────

  Future<List<Transaksi>> getAllTransaksi() async {
    final db = await database;
    final maps = await db.query('transaksi', orderBy: 'id DESC');
    return maps.map((m) => Transaksi.fromMap(m)).toList();
  }

  Future<int> insertTransaksi(Transaksi transaksi) async {
    final db = await database;
    return await db.insert('transaksi', transaksi.toMap());
  }

  Future<void> updateTransaksi(Transaksi transaksi) async {
    final db = await database;
    await db.update('transaksi', transaksi.toMap(),
        where: 'id = ?', whereArgs: [transaksi.id]);
  }

  Future<void> deleteTransaksi(int id) async {
    final db = await database;
    await db.delete('transaksi', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> getTotalKasMasuk() async {
    final db = await database;
    final result = await db.rawQuery(
        "SELECT COALESCE(SUM(price), 0) as total FROM transaksi WHERE category = 'KasMasuk'");
    return result.first['total'] as int;
  }

  Future<int> getTotalKasKeluar() async {
    final db = await database;
    final result = await db.rawQuery(
        "SELECT COALESCE(SUM(price), 0) as total FROM transaksi WHERE category = 'KasKeluar'");
    return result.first['total'] as int;
  }

  Future<void> close() async {
    final db = await database;
    db.close();
  }
}
