import 'dart:convert';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
//import 'transaksi_keluar_page.dart';
//import 'kategori_page.dart';
//import 'supplier_page.dart';
//import 'produk_page.dart';
//import 'transaksi_masuk_page.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Konstanta API
// ─────────────────────────────────────────────────────────────────────────────
const String kBaseUrl = 'http://10.165.224.14:8000/api'; // Ganti dengan IP komputer Anda

// ─────────────────────────────────────────────────────────────────────────────
// Model Dashboard
// ─────────────────────────────────────────────────────────────────────────────
class DashboardData {
  final int totalProduk;
  final int totalKategori;
  final int totalSupplier;
  final int stokMenipis;
  final int totalMasukBulanIni;
  final int totalKeluarBulanIni;

  DashboardData({
    required this.totalProduk,
    required this.totalKategori,
    required this.totalSupplier,
    required this.stokMenipis,
    required this.totalMasukBulanIni,
    required this.totalKeluarBulanIni,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final d = json['data'] ?? json;
    return DashboardData(
      totalProduk: d['total_produk'] ?? 0,
      totalKategori: d['total_kategori'] ?? 0,
      totalSupplier: d['total_supplier'] ?? 0,
      stokMenipis: d['stok_menipis'] ?? 0,
      totalMasukBulanIni: d['transaksi_masuk_bulan_ini'] ?? 0,
      totalKeluarBulanIni: d['transaksi_keluar_bulan_ini'] ?? 0,
    );
  }

  factory DashboardData.empty() => DashboardData(
        totalProduk: 0,
        totalKategori: 0,
        totalSupplier: 0,
        stokMenipis: 0,
        totalMasukBulanIni: 0,
        totalKeluarBulanIni: 0,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Service API
// ─────────────────────────────────────────────────────────────────────────────
class ApiService {
  static Future<DashboardData> fetchDashboard() async {
    try {
      final response =
          await http.get(Uri.parse('$kBaseUrl/dashboard')).timeout(
                const Duration(seconds: 10),
              );
      if (response.statusCode == 200) {
        return DashboardData.fromJson(jsonDecode(response.body));
      }
    } catch (_) {}
    return DashboardData.empty();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Warna & Tema
// ─────────────────────────────────────────────────────────────────────────────
class AppColors {
  static const Color primary = Color(0xFF1A56DB);    // biru indigo kuat
  static const Color primaryDark = Color(0xFF1240A8);
  static const Color accent = Color(0xFFF59E0B);     // kuning amber
  static const Color surface = Color(0xFFF8FAFF);
  static const Color cardBg = Colors.white;

  // Warna per modul
  static const Color kategori = Color(0xFF7C3AED);   // ungu
  static const Color supplier = Color(0xFF059669);   // hijau teal
  static const Color produk = Color(0xFF0284C7);     // biru langit
  static const Color masuk = Color(0xFF16A34A);      // hijau
  static const Color keluar = Color(0xFFDC2626);     // merah
  static const Color laporan = Color(0xFFF59E0B);    // amber
}

// ─────────────────────────────────────────────────────────────────────────────
// Main Entry
// ─────────────────────────────────────────────────────────────────────────────
void main() {
  runApp(const TokopayuApp());
}

class TokopayuApp extends StatelessWidget {
  const TokopayuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tokopayu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppColors.surface,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ),
      home: const HomePage(),

      
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Home Page
// ─────────────────────────────────────────────────────────────────────────────
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  DashboardData _dashboard = DashboardData.empty();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _loading = true);
    final data = await ApiService.fetchDashboard();
    if (mounted) {
      setState(() {
        _dashboard = data;
        _loading = false;
      });
    }
  }

  Future<void> _showLogoutDialog(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: AppColors.keluar, size: 22),
            SizedBox(width: 8),
            Text('Konfirmasi Logout',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ],
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari aplikasi?',
          style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Batal',
                style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.keluar,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Logout',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<AuthProvider>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: RefreshIndicator(
        onRefresh: _loadDashboard,
        color: AppColors.primary,
        child: CustomScrollView(
          slivers: [
            // ── AppBar bergaya hero ─────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 160,
              pinned: true,
              backgroundColor: AppColors.primary,
              flexibleSpace: FlexibleSpaceBar(
                background: Consumer<AuthProvider>(
                  builder: (_, auth, __) => _HeroBanner(
                    loading: _loading,
                    dashboard: _dashboard,
                    username: auth.username,
                    role: auth.role,
                  ),
                ),
              ),
              title: Row(
                children: [
                  const Icon(Icons.storefront_rounded, size: 22),
                  const SizedBox(width: 8),
                  const Text('Tokopayu'),
                ],
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                  onPressed: _loadDashboard,
                  tooltip: 'Refresh',
                ),
                IconButton(
                  icon: const Icon(Icons.logout_rounded, color: Colors.white),
                  onPressed: () => _showLogoutDialog(context),
                  tooltip: 'Logout',
                ),
                const SizedBox(width: 4),
              ],
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              sliver: SliverToBoxAdapter(
                child: _SectionLabel(label: 'Statistik Ringkas'),
              ),
            ),

            // ── Kartu statistik 2×3 ────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: _StatGrid(loading: _loading, dashboard: _dashboard),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              sliver: SliverToBoxAdapter(
                child: _SectionLabel(label: 'Menu Utama'),
              ),
            ),

            // ── Grid menu modul ────────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverToBoxAdapter(
                child: _ModuleGrid(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Hero Banner (AppBar expanded)
// ─────────────────────────────────────────────────────────────────────────────
class _HeroBanner extends StatelessWidget {
  final bool loading;
  final DashboardData dashboard;
  final String username; 
  final String role;
  const _HeroBanner({
    required this.loading, 
    required this.dashboard,
    required this.username,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 80, 20, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Consumer<AuthProvider>(
                  builder: (_, auth, __) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text(
                          'Selamat Datang, $username!',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: auth.isAdmin
                                ? const Color(0xFFF59E0B)
                                : Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            role == 'admin' ? 'Admin' : 'Kasir',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 2),
                      const Text(
                        'Kelola toko Anda',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Stok menipis badge
          if (loading)
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
          else if (dashboard.stokMenipis > 0)
            _AlertBadge(count: dashboard.stokMenipis),
        ],
      ),
    );
  }
}

class _AlertBadge extends StatelessWidget {
  final int count;
  const _AlertBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withOpacity(0.4),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 16),
          const SizedBox(width: 4),
          Text(
            '$count stok menipis',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section Label
// ─────────────────────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Statistik Grid
// ─────────────────────────────────────────────────────────────────────────────
class _StatGrid extends StatelessWidget {
  final bool loading;
  final DashboardData dashboard;
  const _StatGrid({required this.loading, required this.dashboard});

  @override
  Widget build(BuildContext context) {
    final stats = [
      _StatItem('Produk', dashboard.totalProduk.toString(),
          Icons.inventory_2_rounded, AppColors.produk),
      _StatItem('Kategori', dashboard.totalKategori.toString(),
          Icons.category_rounded, AppColors.kategori),
      _StatItem('Supplier', dashboard.totalSupplier.toString(),
          Icons.store_rounded, AppColors.supplier),
      _StatItem('Stok Menipis', dashboard.stokMenipis.toString(),
          Icons.warning_amber_rounded, AppColors.keluar),
      _StatItem('Masuk (bln)', dashboard.totalMasukBulanIni.toString(),
          Icons.download_rounded, AppColors.masuk),
      _StatItem('Keluar (bln)', dashboard.totalKeluarBulanIni.toString(),
          Icons.upload_rounded, AppColors.keluar),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: stats.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.9,
      ),
      itemBuilder: (_, i) => _StatCard(item: stats[i], loading: loading),
    );
  }
}

class _StatItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatItem(this.label, this.value, this.icon, this.color);
}

class _StatCard extends StatelessWidget {
  final _StatItem item;
  final bool loading;
  const _StatCard({required this.item, required this.loading});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: item.color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(item.icon, color: item.color, size: 20),
          ),
          const SizedBox(height: 8),
          loading
              ? Container(
                  height: 18,
                  width: 32,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(4),
                  ),
                )
              : Text(
                  item.value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: item.color,
                    height: 1,
                  ),
                ),
          const SizedBox(height: 4),
          Text(
            item.label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Module Grid — tombol navigasi ke setiap modul/tabel
// ─────────────────────────────────────────────────────────────────────────────
class _ModuleGrid extends StatelessWidget {
  // Semua modul (hanya admin)
  static const _adminModules = [
    _ModuleItem(
      label: 'Kategori',
      description: 'Kelola kategori produk',
      icon: Icons.category_rounded,
      color: AppColors.kategori,
      route: '/kategori',
    ),
    _ModuleItem(
      label: 'Supplier',
      description: 'Data pemasok barang',
      icon: Icons.store_rounded,
      color: AppColors.supplier,
      route: '/supplier',
    ),
    _ModuleItem(
      label: 'Produk',
      description: 'Inventaris & harga',
      icon: Icons.inventory_2_rounded,
      color: AppColors.produk,
      route: '/produk',
    ),
    _ModuleItem(
      label: 'Transaksi\nMasuk',
      description: 'Pembelian dari supplier',
      icon: Icons.download_rounded,
      color: AppColors.masuk,
      route: '/transaksi-masuk',
    ),
    _ModuleItem(
      label: 'Transaksi\nKeluar',
      description: 'Penjualan & barang keluar',
      icon: Icons.upload_rounded,
      color: AppColors.keluar,
      route: '/transaksi-keluar',
    ),
  ];

  // Modul terbatas (kasir)
  static const _kasirModules = [
    _ModuleItem(
      label: 'Transaksi\nMasuk',
      description: 'Pembelian dari supplier',
      icon: Icons.download_rounded,
      color: AppColors.masuk,
      route: '/transaksi-masuk',
    ),
    _ModuleItem(
      label: 'Transaksi\nKeluar',
      description: 'Penjualan & barang keluar',
      icon: Icons.upload_rounded,
      color: AppColors.keluar,
      route: '/transaksi-keluar',
    ),
  ];

  const _ModuleGrid();

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final modules = isAdmin ? _adminModules : _kasirModules;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: modules.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.35,
      ),
      itemBuilder: (context, i) => _ModuleCard(module: modules[i]),
    );
  }
}

class _ModuleItem {
  final String label;
  final String description;
  final IconData icon;
  final Color color;
  final String route;

  const _ModuleItem({
    required this.label,
    required this.description,
    required this.icon,
    required this.color,
    required this.route,
  });
}

class _ModuleCard extends StatefulWidget {
  final _ModuleItem module;
  const _ModuleCard({required this.module, super.key});

  @override
  State<_ModuleCard> createState() => _ModuleCardState();
}

class _ModuleCardState extends State<_ModuleCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
    _scale = Tween<double>(begin: 1.0, end: 0.95).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onTap() async {
    await _ctrl.forward();
    await _ctrl.reverse();
    if (mounted) Navigator.pushNamed(context, widget.module.route);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.module;
    return GestureDetector(
      onTap: _onTap,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: m.color.withOpacity(0.12),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Aksen warna sudut kanan atas
              Positioned(
                top: -12,
                right: -12,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: m.color.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: m.color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(m.icon, color: m.color, size: 22),
                        ),
                        const Spacer(),
                        Icon(Icons.arrow_forward_ios_rounded,
                            size: 12, color: m.color.withOpacity(0.5)),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      m.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E293B),
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      m.description,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF94A3B8),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              // Garis aksen bawah
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: m.color.withOpacity(0.6),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Placeholder Page (ganti dengan halaman nyata per modul)
// ─────────────────────────────────────────────────────────────────────────────
class _PlaceholderPage extends StatelessWidget {
  final String title;
  final Color color;
  final IconData icon;
  const _PlaceholderPage(
      {required this.title, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: color,
        title: Text(title),
        leading: BackButton(color: Colors.white),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 72, color: color.withOpacity(0.3)),
            const SizedBox(height: 16),
            Text(
              'Halaman $title',
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 8),
            const Text(
              'Implementasikan halaman ini\nsesuai kebutuhan modul.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
      ),
    );
  }
}
