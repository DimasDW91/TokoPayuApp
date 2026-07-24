import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

const String _base = 'http://10.165.224.14:8000/api'; // Ganti IP

class _C {
  static const Color primary   = Color(0xFF1A56DB);
  static const Color masuk     = Color(0xFF16A34A);
  static const Color surface   = Color(0xFFF8FAFF);
  static const Color cardBg    = Colors.white;
  static const Color textDark  = Color(0xFF1E293B);
  static const Color textGrey  = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);
  static const Color danger    = Color(0xFFDC2626);
}

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _dateFormat = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');

String _fmtDate(String raw) {
  try { return _dateFormat.format(DateTime.parse(raw)); } catch (_) { return raw; }
}

// ── Model ──────────────────────────────────────────────────────────────────
class TransaksiMasuk {
  final int id;
  final int idSupplier;
  final String namaSupplier;
  final String tglMasuk;
  final int totalHarga;
  final int detailsCount;

  TransaksiMasuk({
    required this.id,
    required this.idSupplier,
    required this.namaSupplier,
    required this.tglMasuk,
    required this.totalHarga,
    required this.detailsCount,
  });

  factory TransaksiMasuk.fromJson(Map<String, dynamic> j) => TransaksiMasuk(
        id: j['id_masuk'],
        idSupplier: j['id_supplier'],
        namaSupplier: j['supplier']?['nama_supplier'] ?? '-',
        tglMasuk: j['tgl_masuk'],
        totalHarga: j['total_harga'] ?? 0,
        detailsCount: j['details_count'] ?? 0,
      );
}

class SupplierItem {
  final int id;
  final String nama;
  SupplierItem({required this.id, required this.nama});
  factory SupplierItem.fromJson(Map<String, dynamic> j) =>
      SupplierItem(id: j['id_supplier'], nama: j['nama_supplier']);
}

class ProdukItem {
  final int id;
  final String nama;
  final int hargaBeli;
  final String satuan;
  ProdukItem({required this.id, required this.nama, required this.hargaBeli, required this.satuan});
  factory ProdukItem.fromJson(Map<String, dynamic> j) => ProdukItem(
        id: j['id_produk'],
        nama: j['nama_produk'],
        hargaBeli: j['harga_beli'] ?? 0,
        satuan: j['satuan'] ?? '',
      );
}

class DetailMasuk {
  final int idProduk;
  final String namaProduk;
  final String satuan;
  final int jumlah;
  final int hargaBeli;

  DetailMasuk({
    required this.idProduk,
    required this.namaProduk,
    required this.satuan,
    required this.jumlah,
    required this.hargaBeli,
  });
}

// ── API ────────────────────────────────────────────────────────────────────
class _Api {
  static Future<List<TransaksiMasuk>> fetchAll({int? idSupplier}) async {
    var url = '$_base/transaksi-masuk';
    if (idSupplier != null) url += '?id_supplier=$idSupplier';
    final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
    if (r.statusCode == 200) {
      final data = jsonDecode(r.body)['data'] as List;
      return data.map((e) => TransaksiMasuk.fromJson(e)).toList();
    }
    return [];
  }

  static Future<List<SupplierItem>> fetchSupplier() async {
    final r = await http.get(Uri.parse('$_base/supplier')).timeout(const Duration(seconds: 10));
    if (r.statusCode == 200) {
      final data = jsonDecode(r.body)['data'] as List;
      return data.map((e) => SupplierItem.fromJson(e)).toList();
    }
    return [];
  }

  static Future<List<ProdukItem>> fetchProduk() async {
    final r = await http.get(Uri.parse('$_base/produk')).timeout(const Duration(seconds: 10));
    if (r.statusCode == 200) {
      final data = jsonDecode(r.body)['data'] as List;
      return data.map((e) => ProdukItem.fromJson(e)).toList();
    }
    return [];
  }

  static Future<Map<String, dynamic>> store({
    required int idSupplier,
    required String tglMasuk,
    required List<DetailMasuk> details,
  }) async {
    final body = jsonEncode({
      'id_supplier': idSupplier,
      'tgl_masuk': tglMasuk,
      'details': details.map((d) => {
        'id_produk': d.idProduk,
        'jumlah': d.jumlah,
        'harga_beli_saat_ini': d.hargaBeli,
      }).toList(),
    });
    final r = await http.post(Uri.parse('$_base/transaksi-masuk'),
        headers: {'Content-Type': 'application/json'}, body: body)
        .timeout(const Duration(seconds: 10));
    return jsonDecode(r.body);
  }

  static Future<bool> delete(int id) async {
    final r = await http.delete(Uri.parse('$_base/transaksi-masuk/$id'));
    return r.statusCode == 200;
  }

  static Future<Map<String, dynamic>> fetchDetail(int id) async {
    final r = await http.get(Uri.parse('$_base/transaksi-masuk/$id'))
        .timeout(const Duration(seconds: 10));
    return jsonDecode(r.body);
  }
}

// ── Halaman Utama ──────────────────────────────────────────────────────────
class TransaksiMasukPage extends StatefulWidget {
  const TransaksiMasukPage({super.key});
  @override
  State<TransaksiMasukPage> createState() => _TransaksiMasukPageState();
}

class _TransaksiMasukPageState extends State<TransaksiMasukPage> {
  List<TransaksiMasuk> _list = [];
  List<SupplierItem> _suppliers = [];
  bool _loading = true;
  SupplierItem? _filterSupplier;

  @override
  void initState() { super.initState(); _loadAll(); }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      _Api.fetchAll(idSupplier: _filterSupplier?.id),
      _Api.fetchSupplier(),
    ]);
    if (mounted) setState(() {
      _list = results[0] as List<TransaksiMasuk>;
      _suppliers = results[1] as List<SupplierItem>;
      _loading = false;
    });
  }

  Future<void> _loadTransaksi() async {
    final data = await _Api.fetchAll(idSupplier: _filterSupplier?.id);
    if (mounted) setState(() => _list = data);
  }

  void _tambah() async {
    final produkList = await _Api.fetchProduk();
    if (!mounted) return;
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _FormTransaksiMasuk(
        supplierList: _suppliers,
        produkList: produkList,
      )),
    );
    if (result == true) _loadTransaksi();
  }

  Future<void> _hapus(TransaksiMasuk t) async {
    final ok = await _confirmDialog(context, 'Hapus Transaksi',
        'Hapus transaksi dari ${t.namaSupplier} tanggal ${_fmtDate(t.tglMasuk)}?\n\nStok produk akan dikurangi kembali.');
    if (ok != true) return;
    final berhasil = await _Api.delete(t.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(berhasil ? 'Transaksi berhasil dihapus' : 'Gagal menghapus'),
        backgroundColor: berhasil ? _C.masuk : _C.danger,
        behavior: SnackBarBehavior.floating,
      ));
      if (berhasil) _loadTransaksi();
    }
  }

  void _detail(TransaksiMasuk t) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => _DetailPage(transaksi: t)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.surface,
      appBar: AppBar(
        backgroundColor: _C.masuk,
        foregroundColor: Colors.white,
        title: const Text('Transaksi Masuk', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadAll)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tambah,
        backgroundColor: _C.masuk,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: Column(children: [
        // Filter supplier
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              _Chip(label: 'Semua Supplier', selected: _filterSupplier == null,
                  color: _C.masuk, onTap: () { setState(() => _filterSupplier = null); _loadTransaksi(); }),
              ..._suppliers.map((s) => _Chip(
                label: s.nama, selected: _filterSupplier?.id == s.id,
                color: _C.masuk,
                onTap: () { setState(() => _filterSupplier = s); _loadTransaksi(); },
              )),
            ]),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: _C.masuk))
              : _list.isEmpty
                  ? _EmptyState(onTambah: _tambah)
                  : RefreshIndicator(
                      onRefresh: _loadTransaksi,
                      color: _C.masuk,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _TransaksiCard(
                          transaksi: _list[i],
                          onDetail: () => _detail(_list[i]),
                          onHapus: () => _hapus(_list[i]),
                        ),
                      ),
                    ),
        ),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.selected, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.1) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? color : Colors.transparent, width: 1.5),
          ),
          child: Text(label, style: TextStyle(fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
            color: selected ? color : _C.textGrey)),
        ),
      ),
    );
  }
}

class _TransaksiCard extends StatelessWidget {
  final TransaksiMasuk transaksi;
  final VoidCallback onDetail;
  final VoidCallback onHapus;
  const _TransaksiCard({required this.transaksi, required this.onDetail, required this.onHapus});

  @override
  Widget build(BuildContext context) {
    final t = transaksi;
    return GestureDetector(
      onTap: onDetail,
      child: Container(
        decoration: BoxDecoration(
          color: _C.cardBg,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: _C.masuk.withValues(alpha: 0.06),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(color: _C.masuk.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.download_rounded, color: _C.masuk, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t.namaSupplier, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: _C.masuk)),
                Text(_fmtDate(t.tglMasuk), style: const TextStyle(fontSize: 11, color: _C.textGrey)),
              ])),
              Text('#${t.id}', style: const TextStyle(fontSize: 11, color: _C.textLight)),
            ]),
          ),
          // Body
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(children: [
              _Tag(icon: Icons.shopping_bag_outlined, label: '${t.detailsCount} item'),
              const SizedBox(width: 8),
              _Tag(icon: Icons.payments_outlined, label: _currency.format(t.totalHarga), color: _C.masuk),
              const Spacer(),
              TextButton.icon(
                onPressed: onDetail,
                icon: const Icon(Icons.visibility_outlined, size: 15),
                label: const Text('Detail'),
                style: TextButton.styleFrom(foregroundColor: _C.primary,
                    textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
              IconButton(
                onPressed: onHapus,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                color: _C.danger,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _Tag({required this.icon, required this.label, this.color = _C.textGrey});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(6)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500)),
      ]),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onTambah;
  const _EmptyState({required this.onTambah});
  @override
  Widget build(BuildContext context) {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.download_rounded, size: 72, color: _C.masuk.withValues(alpha: 0.25)),
      const SizedBox(height: 16),
      const Text('Belum ada transaksi masuk', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _C.textGrey)),
      const SizedBox(height: 20),
      ElevatedButton.icon(onPressed: onTambah, icon: const Icon(Icons.add), label: const Text('Tambah Transaksi'),
          style: ElevatedButton.styleFrom(backgroundColor: _C.masuk, foregroundColor: Colors.white)),
    ]));
  }
}

// ── Detail Page ────────────────────────────────────────────────────────────
class _DetailPage extends StatefulWidget {
  final TransaksiMasuk transaksi;
  const _DetailPage({required this.transaksi});
  @override
  State<_DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<_DetailPage> {
  Map<String, dynamic>? _detail;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final data = await _Api.fetchDetail(widget.transaksi.id);
    if (mounted) setState(() { _detail = data['data']; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.transaksi;
    return Scaffold(
      backgroundColor: _C.surface,
      appBar: AppBar(
        backgroundColor: _C.masuk,
        foregroundColor: Colors.white,
        title: Text('Detail #${t.id}', style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _C.masuk))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                _InfoCard(children: [
                  _Row('Supplier', t.namaSupplier),
                  _Row('Tanggal', _fmtDate(t.tglMasuk)),
                  _Row('Total Pembelian', _currency.format(t.totalHarga), valueColor: _C.masuk),
                ]),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: _C.cardBg, borderRadius: BorderRadius.circular(14),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))]),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Daftar Produk', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _C.textDark)),
                    const SizedBox(height: 12),
                    if (_detail != null && _detail!['details'] != null)
                      ...(_detail!['details'] as List).map((d) {
                        final sub = (d['jumlah'] ?? 0) * (d['harga_beli_saat_ini'] ?? 0);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: _C.surface, borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE2E8F0))),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(d['produk']?['nama_produk'] ?? '-',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: _C.textDark)),
                            const SizedBox(height: 6),
                            Row(children: [
                              Text('${d['jumlah']} ${d['produk']?['satuan'] ?? ''}',
                                  style: const TextStyle(fontSize: 12, color: _C.textGrey)),
                              const Text(' × ', style: TextStyle(fontSize: 12, color: _C.textLight)),
                              Text(_currency.format(d['harga_beli_saat_ini'] ?? 0),
                                  style: const TextStyle(fontSize: 12, color: _C.textGrey)),
                              const Spacer(),
                              Text(_currency.format(sub),
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _C.textDark)),
                            ]),
                          ]),
                        );
                      }),
                  ]),
                ),
              ]),
            ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: _C.cardBg, borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))]),
      child: Column(children: children),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _Row(this.label, this.value, {this.valueColor});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontSize: 13, color: _C.textGrey)),
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: valueColor ?? _C.textDark)),
      ]),
    );
  }
}

// ── Form Tambah Transaksi Masuk ────────────────────────────────────────────
class _FormTransaksiMasuk extends StatefulWidget {
  final List<SupplierItem> supplierList;
  final List<ProdukItem> produkList;
  const _FormTransaksiMasuk({required this.supplierList, required this.produkList});
  @override
  State<_FormTransaksiMasuk> createState() => _FormTransaksiMasukState();
}

class _FormTransaksiMasukState extends State<_FormTransaksiMasuk> {
  SupplierItem? _supplier;
  DateTime _tgl = DateTime.now();
  ProdukItem? _selectedProduk;
  final _jumlahCtrl   = TextEditingController();
  final _hargaCtrl    = TextEditingController();
  final List<DetailMasuk> _details = [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() { _jumlahCtrl.dispose(); _hargaCtrl.dispose(); super.dispose(); }

  void _pilihProduk(ProdukItem? p) {
    setState(() {
      _selectedProduk = p;
      _hargaCtrl.text = p != null ? p.hargaBeli.toString() : '';
    });
  }

  void _tambahItem() {
    if (_selectedProduk == null) { setState(() => _error = 'Pilih produk'); return; }
    final jumlah = int.tryParse(_jumlahCtrl.text);
    final harga  = int.tryParse(_hargaCtrl.text);
    if (jumlah == null || jumlah <= 0) { setState(() => _error = 'Jumlah harus lebih dari 0'); return; }
    if (harga == null || harga < 0)    { setState(() => _error = 'Harga beli tidak valid'); return; }
    if (_details.any((d) => d.idProduk == _selectedProduk!.id)) {
      setState(() => _error = 'Produk sudah ditambahkan'); return;
    }
    setState(() {
      _details.add(DetailMasuk(
        idProduk: _selectedProduk!.id,
        namaProduk: _selectedProduk!.nama,
        satuan: _selectedProduk!.satuan,
        jumlah: jumlah,
        hargaBeli: harga,
      ));
      _selectedProduk = null;
      _jumlahCtrl.clear();
      _hargaCtrl.clear();
      _error = null;
    });
  }

  int get _total => _details.fold(0, (s, d) => s + d.jumlah * d.hargaBeli);

  Future<void> _simpan() async {
    if (_supplier == null) { setState(() => _error = 'Pilih supplier'); return; }
    if (_details.isEmpty)  { setState(() => _error = 'Tambahkan minimal 1 produk'); return; }
    setState(() { _loading = true; _error = null; });

    final result = await _Api.store(
      idSupplier: _supplier!.id,
      tglMasuk: DateFormat('yyyy-MM-dd HH:mm:ss').format(_tgl),
      details: _details,
    );

    if (!mounted) return;
    setState(() => _loading = false);
    if (result['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Transaksi berhasil disimpan'),
        backgroundColor: _C.masuk,
        behavior: SnackBarBehavior.floating,
      ));
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) Navigator.pop(context, true);
    } else {
      setState(() => _error = result['message'] ?? 'Gagal menyimpan');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.surface,
      appBar: AppBar(
        backgroundColor: _C.masuk,
        foregroundColor: Colors.white,
        title: const Text('Tambah Transaksi Masuk', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          if (_error != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: _C.danger.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
              child: Text(_error!, style: const TextStyle(color: _C.danger, fontSize: 12)),
            ),

          // ── Info Transaksi ────────────────────────────────────────────
          _SectionCard(title: 'Informasi Transaksi', icon: Icons.info_outline_rounded, child: Column(children: [
            DropdownButtonFormField<SupplierItem>(
              value: _supplier,
              isExpanded: true,
              decoration: _decor('Supplier'),
              hint: const Text('Pilih supplier...'),
              items: widget.supplierList.map((s) => DropdownMenuItem(value: s, child: Text(s.nama))).toList(),
              onChanged: (s) => setState(() => _supplier = s),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(context: context,
                    initialDate: _tgl, firstDate: DateTime(2020), lastDate: DateTime.now());
                if (picked != null) setState(() => _tgl = picked);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(border: Border.all(color: const Color(0xFFCBD5E1)), borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  const Icon(Icons.calendar_today_rounded, size: 18, color: _C.textGrey),
                  const SizedBox(width: 10),
                  Text(DateFormat('dd MMMM yyyy').format(_tgl), style: const TextStyle(fontSize: 14, color: _C.textDark)),
                  const Spacer(),
                  const Icon(Icons.arrow_drop_down_rounded, color: _C.textGrey),
                ]),
              ),
            ),
          ])),
          const SizedBox(height: 14),

          // ── Tambah Produk ─────────────────────────────────────────────
          _SectionCard(title: 'Tambah Produk', icon: Icons.add_shopping_cart_rounded, child: Column(children: [
            DropdownButtonFormField<ProdukItem>(
              value: _selectedProduk,
              isExpanded: true,
              decoration: _decor('Pilih Produk'),
              hint: const Text('Pilih produk...'),
              items: widget.produkList.map((p) => DropdownMenuItem(
                value: p,
                child: Text('${p.nama} (${p.satuan})', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
              )).toList(),
              onChanged: _pilihProduk,
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: TextField(controller: _jumlahCtrl, keyboardType: TextInputType.number,
                  decoration: _decor('Jumlah'))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: _hargaCtrl, keyboardType: TextInputType.number,
                  decoration: _decor('Harga Beli'))),
            ]),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _tambahItem,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah Item'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.masuk, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ])),
          const SizedBox(height: 14),

          // ── Daftar Item ───────────────────────────────────────────────
          if (_details.isNotEmpty) ...[
            _SectionCard(title: 'Item (${_details.length})', icon: Icons.list_alt_rounded, child: Column(children: [
              ..._details.asMap().entries.map((e) {
                final d = e.value;
                final sub = d.jumlah * d.hargaBeli;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: _C.surface, borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0))),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(d.namaProduk, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: _C.textDark)),
                      Text('${d.jumlah} ${d.satuan} × ${_currency.format(d.hargaBeli)}',
                          style: const TextStyle(fontSize: 11, color: _C.textGrey)),
                    ])),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(_currency.format(sub),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: _C.textDark)),
                      GestureDetector(
                        onTap: () => setState(() => _details.removeAt(e.key)),
                        child: const Text('Hapus', style: TextStyle(fontSize: 11, color: _C.danger, fontWeight: FontWeight.w500)),
                      ),
                    ]),
                  ]),
                );
              }),
              const Divider(),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Total', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: _C.textDark)),
                Text(_currency.format(_total),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: _C.masuk)),
              ]),
            ])),
            const SizedBox(height: 14),
          ],

          // ── Simpan ────────────────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _simpan,
              icon: _loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.save_rounded),
              label: Text(_loading ? 'Menyimpan...' : 'Simpan Transaksi',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.masuk, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _SectionCard({required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: _C.cardBg, borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(children: [
            Icon(icon, size: 16, color: _C.masuk),
            const SizedBox(width: 7),
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _C.textDark)),
          ]),
        ),
        const Divider(height: 1),
        Padding(padding: const EdgeInsets.all(16), child: child),
      ]),
    );
  }
}

InputDecoration _decor(String label) => InputDecoration(
  labelText: label,
  labelStyle: const TextStyle(fontSize: 13, color: _C.textGrey),
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _C.masuk, width: 1.5)),
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
);

Future<bool?> _confirmDialog(BuildContext context, String title, String content) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(children: [
        const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626)),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ]),
      content: Text(content, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
}
