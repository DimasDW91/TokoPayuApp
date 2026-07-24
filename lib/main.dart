import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'screens/login_page.dart';
import 'screens/home_page.dart';
import 'screens/transaksi_keluar_page.dart';
import 'screens/kategori_page.dart';
import 'screens/supplier_page.dart';
import 'screens/produk_page.dart';
import 'screens/transaksi_masuk_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Toko Payu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),

      // ── Placeholder route pages ────────────────────────────────────────────
      routes: {
        '/kategori': (_) => const KategoriPage(),
        '/supplier': (_) => const SupplierPage(),
        '/produk': (_) => const ProdukPage(),
        '/transaksi-masuk': (_) => const TransaksiMasukPage(),
        '/transaksi-keluar': (_) => const TransaksiKeluarPage(),
        
      },

      home: const AppGate(),
    );
  }
}

/// AppGate: cek sesi login, lalu arahkan ke halaman yang tepat
class AppGate extends StatefulWidget {
  const AppGate({super.key});
  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await context.read<AuthProvider>().loadAuthState();
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Memuat aplikasi...'),
            ],
          ),
        ),
      );
    }

    return context.watch<AuthProvider>().isLoggedIn
        ? const HomePage()
        : const LoginPage();
  }
}
