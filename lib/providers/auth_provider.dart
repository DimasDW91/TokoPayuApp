import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/database_helper.dart';

class AuthProvider with ChangeNotifier {
  bool _isLoggedIn = false;
  String _username = '';
  String _email = '';
  String _role = '';   // ← tambah role

  bool get isLoggedIn => _isLoggedIn;
  String get username => _username;
  String get email    => _email;
  String get role     => _role;

  // Helper: cek apakah user adalah admin
  bool get isAdmin  => _role == 'admin';
  bool get isKasir  => _role == 'kasir';

  final _db = DatabaseHelper.instance;

  Future<void> loadAuthState() async {
    final prefs = await SharedPreferences.getInstance();
    _isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    _username   = prefs.getString('username') ?? '';
    _email      = prefs.getString('email') ?? '';
    _role       = prefs.getString('role') ?? '';
    notifyListeners();
  }

  Future<String?> login(String username, String password) async {
    if (username.isEmpty || password.isEmpty) {
      return 'Username dan password tidak boleh kosong';
    }
    if (password.length < 6) {
      return 'Password minimal 6 karakter';
    }

    final user = await _db.loginUser(username.trim(), password);
    if (user == null) {
      return 'Username atau password salah';
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('username', user['username']);
    await prefs.setString('email', user['email'] ?? '');
    await prefs.setString('role', user['role'] ?? 'kasir'); // ← simpan role

    _isLoggedIn = true;
    _username   = user['username'];
    _email      = user['email'] ?? '';
    _role       = user['role'] ?? 'kasir';
    notifyListeners();
    return null;
  }

  Future<String?> register(String username, String password, String email,
      {String role = 'kasir'}) async {
    if (username.isEmpty || password.isEmpty || email.isEmpty) {
      return 'Semua field wajib diisi';
    }
    if (password.length < 6) {
      return 'Password minimal 6 karakter';
    }
    if (!email.contains('@')) {
      return 'Format email tidak valid';
    }
    return await _db.registerUser(username.trim(), password, email.trim(),
        role: role);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    _isLoggedIn = false;
    _username   = '';
    _email      = '';
    _role       = '';
    notifyListeners();
  }
}
