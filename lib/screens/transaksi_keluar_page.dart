import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

// Ganti dengan IP yang sama seperti di home_page.dart
const String _base = 'http://10.165.224.14:8000/api';

// ─────────────────────────────────────────────────────────────────────────────
// Warna tema (sama dengan home_page)
// ─────────────────────────────────────────────────────────────────────────────
class _C {
  static const Color primary   = Color(0xFF1A56DB);
  static const Color keluar    = Color(0xFFDC2626);
  static const Color surface   = Color(0xFFF8FAFF);
  static const Color cardBg    = Colors.white;
  static const Color textDark  = Color(0xFF1E293B);
  static const Color textGrey  = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);
}

// ─────────────────────────────────────────────────────────────────────────────
// Model
// ─────────────────────────────────────────────────────────────────────────────
class TransaksiKeluar {
  final int id;
  final String tglKeluar;
  final String jenisKeluar;
  final int totalPendapatan;
  final int detailsCount;

  TransaksiKeluar({
    required this.id,
    required this.tglKeluar,
    required this.jenisKeluar,
    required this.totalPendapatan,
    required this.detailsCount,
  });

  factory TransaksiKeluar.fromJson(Map<String, dynamic> j) => TransaksiKeluar(
        id: j['id_keluar'],
        tglKeluar: j['tgl_keluar'],
        jenisKeluar: j['jenis_keluar'],
        totalPendapatan: j['total_pendapatan'] ?? 0,
        detailsCount: j['details_count'] ?? 0,
      );
}

class DetailKeluar {
  final int idProduk;
  final String namaProduk;
  final int jumlah;
  final int hargaJual;

  DetailKeluar({
    required this.idProduk,
    required this.namaProduk,
    required this.jumlah,
    required this.hargaJual,
  });
}

class Produk {
  final int id;
  final String nama;
  final int hargaJual;
  final int stok;
  final String satuan;

  Produk({
    required this.id,
    required this.nama,
    required this.hargaJual,
    required this.stok,
    required this.satuan,
  });

  factory Produk.fromJson(Map<String, dynamic> j) => Produk(
        id: j['id_produk'],
        nama: j['nama_produk'],
        hargaJual: j['harga_jual'] ?? 0,
        stok: j['stok'] ?? 0,
        satuan: j['satuan'] ?? '',
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// API Service
// ─────────────────────────────────────────────────────────────────────────────
class _Api {
  static Future<List<TransaksiKeluar>> fetchAll({String? jenis}) async {
    var url = '$_base/transaksi-keluar';
    if (jenis != null && jenis != 'Semua') url += '?jenis_keluar=$jenis';
    final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
    if (r.statusCode == 200) {
      final data = jsonDecode(r.body)['data'] as List;
      return data.map((e) => TransaksiKeluar.fromJson(e)).toList();
    }
    return [];
  }

  static Future<List<Produk>> fetchProduk() async {
    final r = await http
        .get(Uri.parse('$_base/produk'))
        .timeout(const Duration(seconds: 10));
    if (r.statusCode == 200) {
      final data = jsonDecode(r.body)['data'] as List;
      return data.map((e) => Produk.fromJson(e)).toList();
    }
    return [];
  }

  static Future<Map<String, dynamic>> store({
    required String tglKeluar,
    required String jenisKeluar,
    required List<DetailKeluar> details,
  }) async {
    final body = jsonEncode({
      'tgl_keluar': tglKeluar,
      'jenis_keluar': jenisKeluar,
      'details': details
          .map((d) => {
                'id_produk': d.idProduk,
                'jumlah': d.jumlah,
                'harga_jual_saat_ini': d.hargaJual,
              })
          .toList(),
    });
    final r = await http
        .post(Uri.parse('$_base/transaksi-keluar'),
            headers: {'Content-Type': 'application/json'}, body: body)
        .timeout(const Duration(seconds: 10));
    return jsonDecode(r.body);
  }

  static Future<bool> delete(int id) async {
    final r = await http
        .delete(Uri.parse('$_base/transaksi-keluar/$id'))
        .timeout(const Duration(seconds: 10));
    return r.statusCode == 200;
  }

  static Future<Map<String, dynamic>> fetchDetail(int id) async {
    final r = await http
        .get(Uri.parse('$_base/transaksi-keluar/$id'))
        .timeout(const Duration(seconds: 10));
    return jsonDecode(r.body);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper format
// ─────────────────────────────────────────────────────────────────────────────
final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _dateFormat = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');

String _formatDate(String raw) {
  try {
    return _dateFormat.format(DateTime.parse(raw));
  } catch (_) {
    return raw;
  }
}

Color _jenisColor(String jenis) {
  switch (jenis) {
    case 'Penjualan': return const Color(0xFF16A34A);
    case 'Rusak':     return const Color(0xFFF59E0B);
    case 'Expired':   return const Color(0xFFDC2626);
    default:          return _C.textGrey;
  }
}

IconData _jenisIcon(String jenis) {
  switch (jenis) {
    case 'Penjualan': return Icons.point_of_sale_rounded;
    case 'Rusak':     return Icons.broken_image_rounded;
    case 'Expired':   return Icons.event_busy_rounded;
    default:          return Icons.upload_rounded;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Halaman Utama Transaksi Keluar
// ─────────────────────────────────────────────────────────────────────────────
class TransaksiKeluarPage extends StatefulWidget {
  const TransaksiKeluarPage({super.key});

  @override
  State<TransaksiKeluarPage> createState() => _TransaksiKeluarPageState();
}

class _TransaksiKeluarPageState extends State<TransaksiKeluarPage> {
  List<TransaksiKeluar> _list = [];
  bool _loading = true;
  String _filterJenis = 'Semua';
  final _filters = ['Semua', 'Penjualan', 'Rusak', 'Expired'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await _Api.fetchAll(
        jenis: _filterJenis == 'Semua' ? null : _filterJenis);
    if (mounted) setState(() { _list = data; _loading = false; });
  }

  Future<void> _hapus(TransaksiKeluar t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626)),
          SizedBox(width: 8),
          Text('Hapus Transaksi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ]),
        content: Text(
          'Hapus transaksi ${t.jenisKeluar} tanggal ${_formatDate(t.tglKeluar)}?\n\nStok produk akan dikembalikan.',
          style: const TextStyle(fontSize: 13, color: _C.textGrey),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: _C.keluar, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final berhasil = await _Api.delete(t.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(berhasil ? 'Transaksi berhasil dihapus' : 'Gagal menghapus transaksi'),
        backgroundColor: berhasil ? const Color(0xFF16A34A) : _C.keluar,
        behavior: SnackBarBehavior.floating,
      ));
      if (berhasil) _load();
    }
  }

  void _tambah() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const _FormTransaksiKeluar()),
    );
    if (result == true) _load();
  }

  void _lihatDetail(TransaksiKeluar t) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _DetailPage(transaksi: t)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.surface,
      appBar: AppBar(
        backgroundColor: _C.keluar,
        foregroundColor: Colors.white,
        title: const Text('Transaksi Keluar',
            style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tambah,
        backgroundColor: _C.keluar,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: Column(
        children: [
          // ── Filter Jenis ───────────────────────────────────────────────────
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filters.map((f) {
                  final active = f == _filterJenis;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(f),
                      selected: active,
                      onSelected: (_) {
                        setState(() => _filterJenis = f);
                        _load();
                      },
                      selectedColor: _C.keluar.withValues(alpha: 0.15),
                      checkmarkColor: _C.keluar,
                      labelStyle: TextStyle(
                        color: active ? _C.keluar : _C.textGrey,
                        fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                      ),
                      side: BorderSide(
                          color: active ? _C.keluar : const Color(0xFFE2E8F0)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // ── List ───────────────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _C.keluar))
                : _list.isEmpty
                    ? _EmptyState(onTambah: _tambah)
                    : RefreshIndicator(
                        onRefresh: _load,
                        color: _C.keluar,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _list.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, i) => _TransaksiCard(
                            transaksi: _list[i],
                            onDetail: () => _lihatDetail(_list[i]),
                            onHapus: () => _hapus(_list[i]),
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Card Transaksi
// ─────────────────────────────────────────────────────────────────────────────
class _TransaksiCard extends StatelessWidget {
  final TransaksiKeluar transaksi;
  final VoidCallback onDetail;
  final VoidCallback onHapus;

  const _TransaksiCard({
    required this.transaksi,
    required this.onDetail,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    final t = transaksi;
    final color = _jenisColor(t.jenisKeluar);

    return GestureDetector(
      onTap: onDetail,
      child: Container(
        decoration: BoxDecoration(
          color: _C.cardBg,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.06),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(_jenisIcon(t.jenisKeluar), color: color, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.jenisKeluar,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: color,
                          ),
                        ),
                        Text(
                          _formatDate(t.tglKeluar),
                          style: const TextStyle(fontSize: 11, color: _C.textGrey),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '#${t.id}',
                    style: const TextStyle(fontSize: 11, color: _C.textLight),
                  ),
                ],
              ),
            ),
            // Body
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Row(
                children: [
                  _InfoChip(
                    icon: Icons.shopping_bag_outlined,
                    label: '${t.detailsCount} item',
                  ),
                  const SizedBox(width: 8),
                  if (t.jenisKeluar == 'Penjualan')
                    _InfoChip(
                      icon: Icons.payments_outlined,
                      label: _currency.format(t.totalPendapatan),
                      color: const Color(0xFF16A34A),
                    ),
                  const Spacer(),
                  // Tombol Detail
                  TextButton.icon(
                    onPressed: onDetail,
                    icon: const Icon(Icons.visibility_outlined, size: 15),
                    label: const Text('Detail'),
                    style: TextButton.styleFrom(
                      foregroundColor: _C.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  // Tombol Hapus
                  IconButton(
                    onPressed: onHapus,
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    color: _C.keluar,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    tooltip: 'Hapus',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoChip({
    required this.icon,
    required this.label,
    this.color = _C.textGrey,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty State
// ─────────────────────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final VoidCallback onTambah;
  const _EmptyState({required this.onTambah});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.upload_rounded, size: 72, color: _C.keluar.withValues(alpha: 0.25)),
          const SizedBox(height: 16),
          const Text('Belum ada transaksi keluar',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _C.textGrey)),
          const SizedBox(height: 8),
          const Text('Tekan tombol Tambah untuk mencatat\ntransaksi penjualan atau barang keluar.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: _C.textLight)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: onTambah,
            icon: const Icon(Icons.add),
            label: const Text('Tambah Transaksi'),
            style: ElevatedButton.styleFrom(
                backgroundColor: _C.keluar, foregroundColor: Colors.white),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Halaman Detail Transaksi
// ─────────────────────────────────────────────────────────────────────────────
class _DetailPage extends StatefulWidget {
  final TransaksiKeluar transaksi;
  const _DetailPage({required this.transaksi});

  @override
  State<_DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<_DetailPage> {
  Map<String, dynamic>? _detail;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await _Api.fetchDetail(widget.transaksi.id);
    if (mounted) setState(() { _detail = data['data']; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.transaksi;
    final color = _jenisColor(t.jenisKeluar);

    return Scaffold(
      backgroundColor: _C.surface,
      appBar: AppBar(
        backgroundColor: color,
        foregroundColor: Colors.white,
        title: Text('Detail #${t.id}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Info utama
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _C.cardBg,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        )
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(_jenisIcon(t.jenisKeluar), color: color, size: 20),
                          const SizedBox(width: 8),
                          Text(t.jenisKeluar,
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: color)),
                        ]),
                        const Divider(height: 20),
                        _InfoRow('Tanggal', _formatDate(t.tglKeluar)),
                        _InfoRow('Jenis', t.jenisKeluar),
                        if (t.jenisKeluar == 'Penjualan')
                          _InfoRow('Total Pendapatan',
                              _currency.format(t.totalPendapatan),
                              valueColor: const Color(0xFF16A34A)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Detail item
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _C.cardBg,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        )
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Daftar Produk',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _C.textDark)),
                        const SizedBox(height: 12),
                        if (_detail != null && _detail!['details'] != null)
                          ...(_detail!['details'] as List).map((d) {
                            final subtotal =
                                (d['jumlah'] ?? 0) * (d['harga_jual_saat_ini'] ?? 0);
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _C.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    d['produk']?['nama_produk'] ?? '-',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: _C.textDark),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(children: [
                                    Text('${d['jumlah']} ${d['produk']?['satuan'] ?? ''}',
                                        style: const TextStyle(fontSize: 12, color: _C.textGrey)),
                                    const Text(' × ',
                                        style: TextStyle(fontSize: 12, color: _C.textLight)),
                                    Text(
                                      _currency.format(d['harga_jual_saat_ini'] ?? 0),
                                      style: const TextStyle(fontSize: 12, color: _C.textGrey),
                                    ),
                                    const Spacer(),
                                    Text(
                                      _currency.format(subtotal),
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: _C.textDark),
                                    ),
                                  ]),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: _C.textGrey)),
          Text(value,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? _C.textDark)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Form Tambah Transaksi Keluar
// ─────────────────────────────────────────────────────────────────────────────
class _FormTransaksiKeluar extends StatefulWidget {
  const _FormTransaksiKeluar();

  @override
  State<_FormTransaksiKeluar> createState() => _FormTransaksiKeluarState();
}

class _FormTransaksiKeluarState extends State<_FormTransaksiKeluar> {
  final _formKey = GlobalKey<FormState>();
  String _jenisKeluar = 'Penjualan';
  DateTime _tglKeluar = DateTime.now();
  List<Produk> _produkList = [];
  final List<DetailKeluar> _details = [];
  bool _loading = false;
  bool _loadingProduk = true;

  // Field untuk tambah item
  Produk? _selectedProduk;
  final _jumlahCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProduk();
  }

  @override
  void dispose() {
    _jumlahCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProduk() async {
    final list = await _Api.fetchProduk();
    if (mounted) setState(() { _produkList = list; _loadingProduk = false; });
  }

  Future<void> _pilihTanggal() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tglKeluar,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _tglKeluar = DateTime(
            picked.year, picked.month, picked.day,
            _tglKeluar.hour, _tglKeluar.minute));
    }
  }

  void _tambahItem() {
    if (_selectedProduk == null) {
      _showSnack('Pilih produk terlebih dahulu', isError: true);
      return;
    }
    final jumlah = int.tryParse(_jumlahCtrl.text);
    if (jumlah == null || jumlah <= 0) {
      _showSnack('Jumlah harus lebih dari 0', isError: true);
      return;
    }
    if (jumlah > _selectedProduk!.stok) {
      _showSnack('Stok tidak cukup. Tersedia: ${_selectedProduk!.stok}', isError: true);
      return;
    }
    // Cek duplikat
    final idx = _details.indexWhere((d) => d.idProduk == _selectedProduk!.id);
    if (idx >= 0) {
      _showSnack('Produk sudah ditambahkan', isError: true);
      return;
    }
    setState(() {
      _details.add(DetailKeluar(
        idProduk: _selectedProduk!.id,
        namaProduk: _selectedProduk!.nama,
        jumlah: jumlah,
        hargaJual: _selectedProduk!.hargaJual,
      ));
      _selectedProduk = null;
      _jumlahCtrl.clear();
    });
  }

  void _hapusItem(int idx) => setState(() => _details.removeAt(idx));

  int get _totalPendapatan => _jenisKeluar == 'Penjualan'
      ? _details.fold(0, (s, d) => s + d.jumlah * d.hargaJual)
      : 0;

  Future<void> _simpan() async {
    if (_details.isEmpty) {
      _showSnack('Tambahkan minimal 1 produk', isError: true);
      return;
    }
    setState(() => _loading = true);

    final tglStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(_tglKeluar);
    final result = await _Api.store(
      tglKeluar: tglStr,
      jenisKeluar: _jenisKeluar,
      details: _details,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (result['success'] == true) {
      _showSnack('Transaksi berhasil disimpan');
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) Navigator.pop(context, true);
    } else {
      final msg = result['message'] ?? 'Gagal menyimpan transaksi';
      _showSnack(msg, isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? _C.keluar : const Color(0xFF16A34A),
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.surface,
      appBar: AppBar(
        backgroundColor: _C.keluar,
        foregroundColor: Colors.white,
        title: const Text('Tambah Transaksi Keluar',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _loadingProduk
          ? const Center(child: CircularProgressIndicator(color: _C.keluar))
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Kartu Info Transaksi ──────────────────────────────
                    _Card(
                      title: 'Informasi Transaksi',
                      icon: Icons.info_outline_rounded,
                      child: Column(
                        children: [
                          // Jenis Keluar
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Jenis Transaksi',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _C.textDark)),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: ['Penjualan', 'Rusak', 'Expired'].map((j) {
                              final selected = j == _jenisKeluar;
                              final color = _jenisColor(j);
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: GestureDetector(
                                    onTap: () => setState(() => _jenisKeluar = j),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? color.withValues(alpha: 0.12)
                                            : const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                            color: selected ? color : Colors.transparent,
                                            width: 1.5),
                                      ),
                                      child: Column(
                                        children: [
                                          Icon(_jenisIcon(j),
                                              color: selected ? color : _C.textLight,
                                              size: 18),
                                          const SizedBox(height: 4),
                                          Text(j,
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: selected
                                                      ? FontWeight.w700
                                                      : FontWeight.normal,
                                                  color: selected ? color : _C.textGrey)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),

                          // Tanggal
                          GestureDetector(
                            onTap: _pilihTanggal,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                border: Border.all(color: const Color(0xFFCBD5E1)),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_today_rounded,
                                      size: 18, color: _C.textGrey),
                                  const SizedBox(width: 10),
                                  Text(
                                    DateFormat('dd MMMM yyyy').format(_tglKeluar),
                                    style: const TextStyle(fontSize: 14, color: _C.textDark),
                                  ),
                                  const Spacer(),
                                  const Icon(Icons.arrow_drop_down_rounded, color: _C.textGrey),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Kartu Tambah Produk ───────────────────────────────
                    _Card(
                      title: 'Tambah Produk',
                      icon: Icons.add_shopping_cart_rounded,
                      child: Column(
                        children: [
                          // Dropdown produk
                          DropdownButtonFormField<Produk>(
                            value: _selectedProduk,
                            decoration: _inputDecor('Pilih Produk'),
                            isExpanded: true,
                            hint: const Text('Pilih produk...'),
                            items: _produkList.map((p) => DropdownMenuItem(
                              value: p,
                              child: Text(
                                '${p.nama} (stok: ${p.stok} ${p.satuan})',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            )).toList(),
                            onChanged: (p) => setState(() => _selectedProduk = p),
                          ),
                          const SizedBox(height: 10),

                          // Info harga jual
                          if (_selectedProduk != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(children: [
                                const Icon(Icons.sell_outlined, size: 14, color: _C.primary),
                                const SizedBox(width: 6),
                                Text(
                                  'Harga jual: ${_currency.format(_selectedProduk!.hargaJual)}',
                                  style: const TextStyle(fontSize: 12, color: _C.primary, fontWeight: FontWeight.w500),
                                ),
                                const Spacer(),
                                Text(
                                  'Stok: ${_selectedProduk!.stok}',
                                  style: const TextStyle(fontSize: 12, color: _C.primary),
                                ),
                              ]),
                            ),

                          // Jumlah + tombol tambah
                          Row(children: [
                            Expanded(
                              child: TextFormField(
                                controller: _jumlahCtrl,
                                keyboardType: TextInputType.number,
                                decoration: _inputDecor('Jumlah'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton.icon(
                              onPressed: _tambahItem,
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Tambah'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _C.keluar,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Daftar item yang ditambahkan ─────────────────────
                    if (_details.isNotEmpty) ...[
                      _Card(
                        title: 'Daftar Item (${_details.length})',
                        icon: Icons.list_alt_rounded,
                        child: Column(
                          children: [
                            ..._details.asMap().entries.map((e) {
                              final idx = e.key;
                              final d = e.value;
                              final subtotal = d.jumlah * d.hargaJual;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _C.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: Row(children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(d.namaProduk,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                                color: _C.textDark)),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${d.jumlah} × ${_currency.format(d.hargaJual)}',
                                          style: const TextStyle(fontSize: 11, color: _C.textGrey),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        _currency.format(subtotal),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: _C.textDark),
                                      ),
                                      GestureDetector(
                                        onTap: () => _hapusItem(idx),
                                        child: const Text('Hapus',
                                            style: TextStyle(
                                                fontSize: 11,
                                                color: _C.keluar,
                                                fontWeight: FontWeight.w500)),
                                      ),
                                    ],
                                  ),
                                ]),
                              );
                            }),

                            // Total
                            if (_jenisKeluar == 'Penjualan') ...[
                              const Divider(),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Total Pendapatan',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: _C.textDark)),
                                  Text(
                                    _currency.format(_totalPendapatan),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                        color: Color(0xFF16A34A)),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // ── Tombol Simpan ─────────────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _loading ? null : _simpan,
                        icon: _loading
                            ? const SizedBox(
                                width: 18, height: 18,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : const Icon(Icons.save_rounded),
                        label: Text(_loading ? 'Menyimpan...' : 'Simpan Transaksi',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _C.keluar,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }
}

// Helper widget kartu section
class _Card extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _Card({required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _C.cardBg,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(children: [
              Icon(icon, size: 16, color: _C.keluar),
              const SizedBox(width: 7),
              Text(title,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _C.textDark)),
            ]),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ],
      ),
    );
  }
}

InputDecoration _inputDecor(String label) => InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 13, color: _C.textGrey),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _C.keluar, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
