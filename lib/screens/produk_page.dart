import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

const String _base = 'http://10.165.224.14:8000/api'; // Ganti IP

class _C {
  static const Color primary   = Color(0xFF0284C7);
  static const Color surface   = Color(0xFFF8FAFF);
  static const Color cardBg    = Colors.white;
  static const Color textDark  = Color(0xFF1E293B);
  static const Color textGrey  = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);
  static const Color danger    = Color(0xFFDC2626);
  static const Color success   = Color(0xFF16A34A);
  static const Color warning   = Color(0xFFF59E0B);
}

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

// ── Model ──────────────────────────────────────────────────────────────────
class ProdukModel {
  final int id;
  final int idKategori;
  final String nama;
  final String? barcode;
  final int hargaBeli;
  final int hargaJual;
  final int stok;
  final int stokMinimum;
  final String satuan;
  final String? namaKategori;

  ProdukModel({
    required this.id,
    required this.idKategori,
    required this.nama,
    this.barcode,
    required this.hargaBeli,
    required this.hargaJual,
    required this.stok,
    required this.stokMinimum,
    required this.satuan,
    this.namaKategori,
  });

  factory ProdukModel.fromJson(Map<String, dynamic> j) => ProdukModel(
        id: j['id_produk'],
        idKategori: j['id_kategori'],
        nama: j['nama_produk'],
        barcode: j['barcode'],
        hargaBeli: j['harga_beli'] ?? 0,
        hargaJual: j['harga_jual'] ?? 0,
        stok: j['stok'] ?? 0,
        stokMinimum: j['stok_minimum'] ?? 5,
        satuan: j['satuan'] ?? '',
        namaKategori: j['kategori']?['nama_kategori'],
      );

  bool get stokMenipis => stok <= stokMinimum;
}

class KategoriItem {
  final int id;
  final String nama;
  KategoriItem({required this.id, required this.nama});
  factory KategoriItem.fromJson(Map<String, dynamic> j) =>
      KategoriItem(id: j['id_kategori'], nama: j['nama_kategori']);
}

// ── API ────────────────────────────────────────────────────────────────────
class _Api {
  static Future<List<ProdukModel>> fetchAll({String? search, int? idKategori}) async {
    var url = '$_base/produk?';
    if (search != null && search.isNotEmpty) url += 'search=$search&';
    if (idKategori != null) url += 'id_kategori=$idKategori';
    final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
    if (r.statusCode == 200) {
      final data = jsonDecode(r.body)['data'] as List;
      return data.map((e) => ProdukModel.fromJson(e)).toList();
    }
    return [];
  }

  static Future<List<KategoriItem>> fetchKategori() async {
    final r = await http.get(Uri.parse('$_base/kategori')).timeout(const Duration(seconds: 10));
    if (r.statusCode == 200) {
      final data = jsonDecode(r.body)['data'] as List;
      return data.map((e) => KategoriItem.fromJson(e)).toList();
    }
    return [];
  }

  static Future<Map<String, dynamic>> store(Map<String, dynamic> body) async {
    final r = await http.post(Uri.parse('$_base/produk'),
        headers: {'Content-Type': 'application/json'}, body: jsonEncode(body));
    return jsonDecode(r.body);
  }

  static Future<Map<String, dynamic>> update(int id, Map<String, dynamic> body) async {
    final r = await http.put(Uri.parse('$_base/produk/$id'),
        headers: {'Content-Type': 'application/json'}, body: jsonEncode(body));
    return jsonDecode(r.body);
  }

  static Future<bool> delete(int id) async {
    final r = await http.delete(Uri.parse('$_base/produk/$id'));
    return r.statusCode == 200;
  }
}

// ── Halaman Utama ──────────────────────────────────────────────────────────
class ProdukPage extends StatefulWidget {
  const ProdukPage({super.key});
  @override
  State<ProdukPage> createState() => _ProdukPageState();
}

class _ProdukPageState extends State<ProdukPage> {
  List<ProdukModel> _list = [];
  List<KategoriItem> _kategoriList = [];
  bool _loading = true;
  final _searchCtrl = TextEditingController();
  KategoriItem? _filterKategori;

  @override
  void initState() { super.initState(); _loadAll(); }
  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      _Api.fetchAll(search: _searchCtrl.text, idKategori: _filterKategori?.id),
      _Api.fetchKategori(),
    ]);
    if (mounted) setState(() {
      _list = results[0] as List<ProdukModel>;
      _kategoriList = results[1] as List<KategoriItem>;
      _loading = false;
    });
  }

  Future<void> _loadProduk() async {
    final data = await _Api.fetchAll(search: _searchCtrl.text, idKategori: _filterKategori?.id);
    if (mounted) setState(() => _list = data);
  }

  void _showForm({ProdukModel? item}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ProdukForm(
        item: item,
        kategoriList: _kategoriList,
        onSaved: _loadProduk,
      ),
    );
  }

  Future<void> _hapus(ProdukModel p) async {
    final ok = await _confirmDelete(context, 'Hapus Produk', 'Hapus produk "${p.nama}"?');
    if (ok != true) return;
    final berhasil = await _Api.delete(p.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(berhasil ? 'Produk berhasil dihapus' : 'Gagal menghapus'),
        backgroundColor: berhasil ? _C.success : _C.danger,
        behavior: SnackBarBehavior.floating,
      ));
      if (berhasil) _loadProduk();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.surface,
      appBar: AppBar(
        backgroundColor: _C.primary,
        foregroundColor: Colors.white,
        title: const Text('Produk', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadAll)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(),
        backgroundColor: _C.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(children: [
              // Search
              TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Cari produk atau barcode...',
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8), size: 20),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(icon: const Icon(Icons.clear, size: 18), onPressed: () { _searchCtrl.clear(); _loadProduk(); })
                      : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _C.primary, width: 1.5)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  filled: true, fillColor: _C.surface,
                ),
                onChanged: (_) => _loadProduk(),
              ),
              const SizedBox(height: 10),
              // Filter kategori
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  _FilterChipItem(
                    label: 'Semua',
                    selected: _filterKategori == null,
                    onTap: () { setState(() => _filterKategori = null); _loadProduk(); },
                  ),
                  ..._kategoriList.map((k) => _FilterChipItem(
                    label: k.nama,
                    selected: _filterKategori?.id == k.id,
                    onTap: () { setState(() => _filterKategori = k); _loadProduk(); },
                  )),
                ]),
              ),
            ]),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _C.primary))
                : _list.isEmpty
                    ? Center(
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.inventory_2_rounded, size: 72, color: _C.primary.withValues(alpha: 0.25)),
                          const SizedBox(height: 16),
                          const Text('Belum ada produk', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF64748B))),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(onPressed: () => _showForm(), icon: const Icon(Icons.add), label: const Text('Tambah Produk'),
                              style: ElevatedButton.styleFrom(backgroundColor: _C.primary, foregroundColor: Colors.white)),
                        ]),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadProduk,
                        color: _C.primary,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _list.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, i) => _ProdukCard(
                            produk: _list[i],
                            onEdit: () => _showForm(item: _list[i]),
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

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChipItem({required this.label, required this.selected, required this.onTap});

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
            color: selected ? _C.primary.withValues(alpha: 0.1) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? _C.primary : Colors.transparent, width: 1.5),
          ),
          child: Text(label, style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
            color: selected ? _C.primary : _C.textGrey,
          )),
        ),
      ),
    );
  }
}

class _ProdukCard extends StatelessWidget {
  final ProdukModel produk;
  final VoidCallback onEdit;
  final VoidCallback onHapus;
  const _ProdukCard({required this.produk, required this.onEdit, required this.onHapus});

  @override
  Widget build(BuildContext context) {
    final p = produk;
    return Container(
      decoration: BoxDecoration(
        color: _C.cardBg,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
        border: p.stokMenipis ? Border.all(color: _C.warning.withValues(alpha: 0.4)) : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: _C.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(9)),
              child: const Icon(Icons.inventory_2_rounded, color: _C.primary, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.nama, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: _C.textDark)),
              if (p.namaKategori != null)
                Text(p.namaKategori!, style: const TextStyle(fontSize: 11, color: _C.textGrey)),
            ])),
            if (p.stokMenipis)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: _C.warning.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
                child: const Text('Stok Menipis', style: TextStyle(fontSize: 10, color: _C.warning, fontWeight: FontWeight.w600)),
              ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            _InfoBox(label: 'Harga Beli', value: _currency.format(p.hargaBeli), color: _C.textGrey),
            const SizedBox(width: 8),
            _InfoBox(label: 'Harga Jual', value: _currency.format(p.hargaJual), color: _C.success),
            const SizedBox(width: 8),
            _InfoBox(label: 'Stok', value: '${p.stok} ${p.satuan}', color: p.stokMenipis ? _C.warning : _C.primary),
          ]),
          if (p.barcode != null) ...[
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.qr_code, size: 13, color: _C.textLight),
              const SizedBox(width: 4),
              Text(p.barcode!, style: const TextStyle(fontSize: 11, color: _C.textLight)),
            ]),
          ],
          const Divider(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 15),
              label: const Text('Edit'),
              style: TextButton.styleFrom(foregroundColor: _C.primary,
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 4),
            TextButton.icon(
              onPressed: onHapus,
              icon: const Icon(Icons.delete_outline_rounded, size: 15),
              label: const Text('Hapus'),
              style: TextButton.styleFrom(foregroundColor: _C.danger,
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _InfoBox({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(8)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 9, color: _C.textLight)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ]),
      ),
    );
  }
}

// ── Form Produk ────────────────────────────────────────────────────────────
class _ProdukForm extends StatefulWidget {
  final ProdukModel? item;
  final List<KategoriItem> kategoriList;
  final VoidCallback onSaved;
  const _ProdukForm({this.item, required this.kategoriList, required this.onSaved});

  @override
  State<_ProdukForm> createState() => _ProdukFormState();
}

class _ProdukFormState extends State<_ProdukForm> {
  final _namaCtrl       = TextEditingController();
  final _barcodeCtrl    = TextEditingController();
  final _hargaBeliCtrl  = TextEditingController();
  final _hargaJualCtrl  = TextEditingController();
  final _stokCtrl       = TextEditingController();
  final _stokMinCtrl    = TextEditingController();
  final _satuanCtrl     = TextEditingController();
  KategoriItem? _selectedKategori;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.item;
    if (p != null) {
      _namaCtrl.text      = p.nama;
      _barcodeCtrl.text   = p.barcode ?? '';
      _hargaBeliCtrl.text = p.hargaBeli.toString();
      _hargaJualCtrl.text = p.hargaJual.toString();
      _stokCtrl.text      = p.stok.toString();
      _stokMinCtrl.text   = p.stokMinimum.toString();
      _satuanCtrl.text    = p.satuan;
      _selectedKategori   = widget.kategoriList.where((k) => k.id == p.idKategori).firstOrNull;
    } else {
      _stokCtrl.text    = '0';
      _stokMinCtrl.text = '5';
    }
  }

  @override
  void dispose() {
    for (final c in [_namaCtrl, _barcodeCtrl, _hargaBeliCtrl, _hargaJualCtrl, _stokCtrl, _stokMinCtrl, _satuanCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_selectedKategori == null) { setState(() => _error = 'Pilih kategori terlebih dahulu'); return; }
    if (_namaCtrl.text.trim().isEmpty) { setState(() => _error = 'Nama produk wajib diisi'); return; }
    if (_hargaBeliCtrl.text.isEmpty) { setState(() => _error = 'Harga beli wajib diisi'); return; }
    if (_hargaJualCtrl.text.isEmpty) { setState(() => _error = 'Harga jual wajib diisi'); return; }
    if (_satuanCtrl.text.trim().isEmpty) { setState(() => _error = 'Satuan wajib diisi'); return; }

    setState(() { _saving = true; _error = null; });

    final body = <String, dynamic>{
      'id_kategori':  _selectedKategori!.id,
      'nama_produk':  _namaCtrl.text.trim(),
      'harga_beli':   int.tryParse(_hargaBeliCtrl.text) ?? 0,
      'harga_jual':   int.tryParse(_hargaJualCtrl.text) ?? 0,
      'stok':         int.tryParse(_stokCtrl.text) ?? 0,
      'stok_minimum': int.tryParse(_stokMinCtrl.text) ?? 5,
      'satuan':       _satuanCtrl.text.trim(),
      if (_barcodeCtrl.text.isNotEmpty) 'barcode': _barcodeCtrl.text.trim(),
    };

    final result = widget.item != null
        ? await _Api.update(widget.item!.id, body)
        : await _Api.store(body);

    if (!mounted) return;
    if (result['success'] == true) {
      widget.onSaved();
      Navigator.pop(context);
    } else {
      setState(() { _saving = false; _error = result['message'] ?? 'Gagal menyimpan'; });
    }
  }

  Widget _field(TextEditingController ctrl, String label, {TextInputType type = TextInputType.text, String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _C.primary, width: 1.5)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Handle + title
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 14),
              Row(children: [
                const Icon(Icons.inventory_2_rounded, color: _C.primary, size: 20),
                const SizedBox(width: 8),
                Text(widget.item != null ? 'Edit Produk' : 'Tambah Produk',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _C.textDark)),
              ]),
            ]),
          ),
          const Divider(height: 20),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(children: [
                if (_error != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: _C.danger.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
                    child: Text(_error!, style: const TextStyle(color: _C.danger, fontSize: 12)),
                  ),
                // Kategori dropdown
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: DropdownButtonFormField<KategoriItem>(
                    value: _selectedKategori,
                    decoration: InputDecoration(
                      labelText: 'Kategori',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _C.primary, width: 1.5)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    hint: const Text('Pilih kategori'),
                    items: widget.kategoriList.map((k) => DropdownMenuItem(value: k, child: Text(k.nama))).toList(),
                    onChanged: (k) => setState(() => _selectedKategori = k),
                  ),
                ),
                _field(_namaCtrl, 'Nama Produk'),
                _field(_barcodeCtrl, 'Barcode (opsional)'),
                Row(children: [
                  Expanded(child: _field(_hargaBeliCtrl, 'Harga Beli', type: TextInputType.number)),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_hargaJualCtrl, 'Harga Jual', type: TextInputType.number)),
                ]),
                Row(children: [
                  Expanded(child: _field(_stokCtrl, 'Stok Awal', type: TextInputType.number)),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_stokMinCtrl, 'Stok Minimum', type: TextInputType.number)),
                ]),
                _field(_satuanCtrl, 'Satuan', hint: 'pcs, kg, liter...'),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _simpan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _C.primary, foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _saving
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Simpan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

Future<bool?> _confirmDelete(BuildContext context, String title, String content) {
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
