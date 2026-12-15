import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/database/app_database.dart';
import '../../data/repositories/product_repository.dart';
import 'product_providers.dart';

class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, this.productId});
  final int? productId; // null = tambah baru

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _category = TextEditingController();
  final _unit = TextEditingController(text: 'pcs');
  final _buy = TextEditingController();
  final _sell = TextEditingController();
  final _stock = TextEditingController(text: '0');
  final _minStock = TextEditingController(text: '0');
  final _barcode = TextEditingController();

  Product? _product;
  late bool _loaded = widget.productId == null;
  bool _saving = false;

  bool get _isEdit => widget.productId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) _load();
  }

  @override
  void dispose() {
    for (final c in [
      _name, _category, _unit, _buy, _sell, _stock, _minStock, _barcode
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final p =
        await ref.read(productRepositoryProvider).getById(widget.productId!);
    if (!mounted) return;
    if (p == null) {
      context.pop();
      return;
    }
    setState(() {
      _product = p;
      _name.text = p.name;
      _category.text = p.category ?? '';
      _unit.text = p.unit;
      _buy.text = p.buyPrice.toString();
      _sell.text = p.sellPrice.toString();
      _stock.text = p.stock.toString();
      _minStock.text = p.minStock.toString();
      _barcode.text = p.barcode ?? '';
      _loaded = true;
    });
  }

  int _int(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;
  String? _nullIfEmpty(String s) => s.trim().isEmpty ? null : s.trim();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(productRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_isEdit) {
        await repo.updateProduct(
          widget.productId!,
          name: _name.text,
          category: _nullIfEmpty(_category.text),
          unit: _unit.text,
          buyPrice: _int(_buy),
          sellPrice: _int(_sell),
          minStock: _int(_minStock),
          barcode: _nullIfEmpty(_barcode.text),
        );
      } else {
        await repo.create(
          name: _name.text,
          category: _nullIfEmpty(_category.text),
          unit: _unit.text,
          buyPrice: _int(_buy),
          sellPrice: _int(_sell),
          stock: _int(_stock),
          minStock: _int(_minStock),
          barcode: _nullIfEmpty(_barcode.text),
        );
      }
      if (mounted) context.pop();
    } on ProductException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus barang?'),
        content: Text('"${_product!.name}" akan dihapus.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final hard =
        await ref.read(productRepositoryProvider).deleteProduct(_product!.id);
    messenger.showSnackBar(SnackBar(
      content: Text(hard
          ? 'Barang dihapus'
          : 'Barang sudah pernah terjual, jadi dinonaktifkan'),
    ));
    if (mounted) context.pop();
  }

  Future<void> _reactivate() async {
    await ref.read(productRepositoryProvider).setActive(_product!.id, true);
    if (mounted) context.pop();
  }

  Widget _numberField(
    TextEditingController c,
    String label, {
    String? Function(String?)? validator,
    bool enabled = true,
    String? helper,
  }) {
    return TextFormField(
      controller: c,
      enabled: enabled,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label, helperText: helper),
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final inactive = _product != null && !_product!.isActive;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Barang' : 'Tambah Barang'),
        actions: [
          if (_isEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (inactive) ...[
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.visibility_off),
                      title: const Text('Barang ini nonaktif'),
                      trailing: TextButton(
                        onPressed: _reactivate,
                        child: const Text('Aktifkan'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nama barang *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _category,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                      labelText: 'Kategori (opsional)',
                      hintText: 'mis. Sembako, Minuman'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _unit,
                  decoration: const InputDecoration(labelText: 'Satuan'),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final u in ['pcs', 'kg', 'liter', 'bungkus', 'botol'])
                      ActionChip(
                        label: Text(u),
                        onPressed: () => setState(() => _unit.text = u),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _numberField(_buy, 'Harga beli (Rp)'),
                const SizedBox(height: 16),
                _numberField(
                  _sell,
                  'Harga jual (Rp) *',
                  validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                      ? 'Harus lebih dari 0'
                      : null,
                ),
                const SizedBox(height: 16),
                _numberField(
                  _stock,
                  _isEdit ? 'Stok saat ini' : 'Stok awal',
                  enabled: !_isEdit,
                  helper: _isEdit ? 'Ubah stok lewat menu Stok' : null,
                ),
                const SizedBox(height: 16),
                _numberField(_minStock, 'Batas stok minimum'),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _barcode,
                  decoration: const InputDecoration(
                      labelText: 'Kode / barcode (opsional)'),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: const Text('Simpan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}