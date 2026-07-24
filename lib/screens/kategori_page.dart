import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String _base = 'http://10.165.224.14:8000/api'; // Ganti IP

// ── Warna ──────────────────────────────────────────────────────────────────
class _C {
  static const Color primary   = Color(0xFF1A56DB);
  static const Color accent    = Color(0xFF7C3AED);
  static const Color surface   = Color(0xFFF8FAFF);
  static const Color cardBg    = Colors.white;
  static const Color textDark  = Color(0xFF1E293B);
  static const Color textGrey  = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);
  static const Color danger    = Color(0xFFDC2626);
  static const Color success   = Color(0xFF16A34A);
}

// ── Model ──────────────────────────────────────────────────────────────────
class Kategori {
  final int id;
  final String nama;
  final int produksCount;

  Kategori({required this.id, required this.nama, required this.produksCount});

  factory Kategori.fromJson(Map<String, dynamic> j) => Kategori(
        id: j['id_kategori'],
        nama: j['nama_kategori'],
        produksCount: j['produks_count'] ?? 0,
      );
}

// ── API ────────────────────────────────────────────────────────────────────
class _Api {
  static Future<List<Kategori>> fetchAll() async {
    final r = await http.get(Uri.parse('$_base/kategori')).timeout(const Duration(seconds: 10));
    if (r.statusCode == 200) {
      final data = jsonDecode(r.body)['data'] as List;
      return data.map((e) => Kategori.fromJson(e)).toList();
    }
    return [];
  }

  static Future<Map<String, dynamic>> store(String nama) async {
    final r = await http.post(Uri.parse('$_base/kategori'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'nama_kategori': nama}));
    return jsonDecode(r.body);
  }

  static Future<Map<String, dynamic>> update(int id, String nama) async {
    final r = await http.put(Uri.parse('$_base/kategori/$id'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'nama_kategori': nama}));
    return jsonDecode(r.body);
  }

  static Future<bool> delete(int id) async {
    final r = await http.delete(Uri.parse('$_base/kategori/$id'));
    return r.statusCode == 200;
  }
}

// ── Halaman Utama ──────────────────────────────────────────────────────────
class KategoriPage extends StatefulWidget {
  const KategoriPage({super.key});
  @override
  State<KategoriPage> createState() => _KategoriPageState();
}

class _KategoriPageState extends State<KategoriPage> {
  List<Kategori> _list = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await _Api.fetchAll();
    if (mounted) setState(() { _list = data; _loading = false; });
  }

  void _showForm({Kategori? item}) {
    final ctrl = TextEditingController(text: item?.nama ?? '');
    final isEdit = item != null;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _BottomForm(
        title: isEdit ? 'Edit Kategori' : 'Tambah Kategori',
        icon: Icons.category_rounded,
        color: _C.accent,
        fields: [
          _FieldConfig(ctrl: ctrl, label: 'Nama Kategori', hint: 'contoh: Minuman', icon: Icons.label_outline),
        ],
        onSave: () async {
          if (ctrl.text.trim().isEmpty) return 'Nama kategori tidak boleh kosong';
          final result = isEdit
              ? await _Api.update(item!.id, ctrl.text.trim())
              : await _Api.store(ctrl.text.trim());
          if (result['success'] == true) {
            _load();
            return null;
          }
          return result['message'] ?? 'Gagal menyimpan';
        },
      ),
    );
  }

  Future<void> _hapus(Kategori k) async {
    final ok = await _confirmDelete(context, 'Hapus Kategori',
        'Hapus kategori "${k.nama}"?\nSemua produk dalam kategori ini ikut terhapus.');
    if (ok != true) return;
    final berhasil = await _Api.delete(k.id);
    _showSnack(berhasil ? 'Kategori berhasil dihapus' : 'Gagal menghapus', berhasil);
    if (berhasil) _load();
  }

  void _showSnack(String msg, bool ok) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: ok ? _C.success : _C.danger,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.surface,
      appBar: AppBar(
        backgroundColor: _C.accent,
        foregroundColor: Colors.white,
        title: const Text('Kategori', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(),
        backgroundColor: _C.accent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _C.accent))
          : _list.isEmpty
              ? _emptyState('Belum ada kategori', Icons.category_rounded, _C.accent, () => _showForm())
              : RefreshIndicator(
                  onRefresh: _load,
                  color: _C.accent,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final k = _list[i];
                      return _ItemCard(
                        icon: Icons.category_rounded,
                        color: _C.accent,
                        title: k.nama,
                        subtitle: '${k.produksCount} produk',
                        onEdit: () => _showForm(item: k),
                        onHapus: () => _hapus(k),
                      );
                    },
                  ),
                ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SUPPLIER PAGE
// ═══════════════════════════════════════════════════════════════════════════

class SupplierModel {
  final int id;
  final String nama;
  final String kontak;
  final String alamat;

  SupplierModel({required this.id, required this.nama, required this.kontak, required this.alamat});

  factory SupplierModel.fromJson(Map<String, dynamic> j) => SupplierModel(
        id: j['id_supplier'],
        nama: j['nama_supplier'],
        kontak: j['kontak'],
        alamat: j['alamat'],
      );
}

class _SupplierApi {
  static Future<List<SupplierModel>> fetchAll({String? search}) async {
    var url = '$_base/supplier';
    if (search != null && search.isNotEmpty) url += '?search=$search';
    final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
    if (r.statusCode == 200) {
      final data = jsonDecode(r.body)['data'] as List;
      return data.map((e) => SupplierModel.fromJson(e)).toList();
    }
    return [];
  }

  static Future<Map<String, dynamic>> store(Map<String, String> body) async {
    final r = await http.post(Uri.parse('$_base/supplier'),
        headers: {'Content-Type': 'application/json'}, body: jsonEncode(body));
    return jsonDecode(r.body);
  }

  static Future<Map<String, dynamic>> update(int id, Map<String, String> body) async {
    final r = await http.put(Uri.parse('$_base/supplier/$id'),
        headers: {'Content-Type': 'application/json'}, body: jsonEncode(body));
    return jsonDecode(r.body);
  }

  static Future<bool> delete(int id) async {
    final r = await http.delete(Uri.parse('$_base/supplier/$id'));
    return r.statusCode == 200;
  }
}

class SupplierPage extends StatefulWidget {
  const SupplierPage({super.key});
  @override
  State<SupplierPage> createState() => _SupplierPageState();
}

class _SupplierPageState extends State<SupplierPage> {
  List<SupplierModel> _list = [];
  bool _loading = true;
  final _searchCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _load({String? search}) async {
    setState(() => _loading = true);
    final data = await _SupplierApi.fetchAll(search: search);
    if (mounted) setState(() { _list = data; _loading = false; });
  }

  void _showForm({SupplierModel? item}) {
    final namaCtrl   = TextEditingController(text: item?.nama ?? '');
    final kontakCtrl = TextEditingController(text: item?.kontak ?? '');
    final alamatCtrl = TextEditingController(text: item?.alamat ?? '');
    final isEdit = item != null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _BottomForm(
        title: isEdit ? 'Edit Supplier' : 'Tambah Supplier',
        icon: Icons.store_rounded,
        color: const Color(0xFF059669),
        fields: [
          _FieldConfig(ctrl: namaCtrl,   label: 'Nama Supplier', hint: 'contoh: PT Maju Jaya', icon: Icons.business),
          _FieldConfig(ctrl: kontakCtrl, label: 'Kontak', hint: 'No. HP / Telepon', icon: Icons.phone_outlined, keyboardType: TextInputType.phone),
          _FieldConfig(ctrl: alamatCtrl, label: 'Alamat', hint: 'Alamat lengkap supplier', icon: Icons.location_on_outlined, maxLines: 3),
        ],
        onSave: () async {
          if (namaCtrl.text.trim().isEmpty)   return 'Nama supplier wajib diisi';
          if (kontakCtrl.text.trim().isEmpty) return 'Kontak wajib diisi';
          if (alamatCtrl.text.trim().isEmpty) return 'Alamat wajib diisi';
          final body = {
            'nama_supplier': namaCtrl.text.trim(),
            'kontak': kontakCtrl.text.trim(),
            'alamat': alamatCtrl.text.trim(),
          };
          final result = isEdit
              ? await _SupplierApi.update(item!.id, body)
              : await _SupplierApi.store(body);
          if (result['success'] == true) { _load(); return null; }
          return result['message'] ?? 'Gagal menyimpan';
        },
      ),
    );
  }

  Future<void> _hapus(SupplierModel s) async {
    final ok = await _confirmDelete(context, 'Hapus Supplier',
        'Hapus supplier "${s.nama}"?');
    if (ok != true) return;
    final berhasil = await _SupplierApi.delete(s.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(berhasil ? 'Supplier berhasil dihapus' : 'Gagal menghapus'),
        backgroundColor: berhasil ? _C.success : _C.danger,
        behavior: SnackBarBehavior.floating,
      ));
      if (berhasil) _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF059669);
    return Scaffold(
      backgroundColor: _C.surface,
      appBar: AppBar(
        backgroundColor: color,
        foregroundColor: Colors.white,
        title: const Text('Supplier', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: () => _load())],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(),
        backgroundColor: color,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: Column(
        children: [
          // Search
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Cari supplier...',
                prefixIcon: const Icon(Icons.search, color: _C.textGrey, size: 20),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () { _searchCtrl.clear(); _load(); })
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: color, width: 1.5)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                filled: true,
                fillColor: _C.surface,
              ),
              onChanged: (v) => _load(search: v),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: color))
                : _list.isEmpty
                    ? _emptyState('Belum ada supplier', Icons.store_rounded, color, () => _showForm())
                    : RefreshIndicator(
                        onRefresh: () => _load(search: _searchCtrl.text),
                        color: color,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _list.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final s = _list[i];
                            return _ItemCard(
                              icon: Icons.store_rounded,
                              color: color,
                              title: s.nama,
                              subtitle: s.kontak,
                              trailing: Text(s.alamat,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, color: _C.textLight)),
                              onEdit: () => _showForm(item: s),
                              onHapus: () => _hapus(s),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SHARED WIDGETS
// ═══════════════════════════════════════════════════════════════════════════

class _ItemCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback onEdit;
  final VoidCallback onHapus;

  const _ItemCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.trailing,
    required this.onEdit,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _C.cardBg,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        leading: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: _C.textDark)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(subtitle, style: const TextStyle(fontSize: 12, color: _C.textGrey)),
            if (trailing != null) trailing!,
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(icon: Icon(Icons.edit_outlined, color: color, size: 20), onPressed: onEdit, tooltip: 'Edit'),
            IconButton(icon: const Icon(Icons.delete_outline_rounded, color: _C.danger, size: 20), onPressed: onHapus, tooltip: 'Hapus'),
          ],
        ),
      ),
    );
  }
}

class _FieldConfig {
  final TextEditingController ctrl;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final int maxLines;

  const _FieldConfig({
    required this.ctrl,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
  });
}

class _BottomForm extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<_FieldConfig> fields;
  final Future<String?> Function() onSave;

  const _BottomForm({
    required this.title,
    required this.icon,
    required this.color,
    required this.fields,
    required this.onSave,
  });

  @override
  State<_BottomForm> createState() => _BottomFormState();
}

class _BottomFormState extends State<_BottomForm> {
  bool _saving = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            // Title
            Row(children: [
              Icon(widget.icon, color: widget.color, size: 20),
              const SizedBox(width: 8),
              Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _C.textDark)),
            ]),
            const SizedBox(height: 16),
            // Error
            if (_error != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: _C.danger.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
                child: Text(_error!, style: const TextStyle(color: _C.danger, fontSize: 12)),
              ),
            // Fields
            ...widget.fields.map((f) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: f.ctrl,
                keyboardType: f.keyboardType,
                maxLines: f.maxLines,
                decoration: InputDecoration(
                  labelText: f.label,
                  hintText: f.hint,
                  prefixIcon: Icon(f.icon, size: 18, color: _C.textGrey),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: widget.color, width: 1.5)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            )),
            const SizedBox(height: 4),
            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : () async {
                  setState(() { _saving = true; _error = null; });
                  final err = await widget.onSave();
                  if (!mounted) return;
                  if (err == null) {
                    Navigator.pop(context);
                  } else {
                    setState(() { _saving = false; _error = err; });
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.color,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Simpan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _emptyState(String msg, IconData icon, Color color, VoidCallback onTambah) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 72, color: color.withValues(alpha: 0.25)),
        const SizedBox(height: 16),
        Text(msg, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _C.textGrey)),
        const SizedBox(height: 20),
        ElevatedButton.icon(
          onPressed: onTambah,
          icon: const Icon(Icons.add),
          label: const Text('Tambah'),
          style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
        ),
      ],
    ),
  );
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
      content: Text(content, style: const TextStyle(fontSize: 13, color: _C.textGrey)),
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
