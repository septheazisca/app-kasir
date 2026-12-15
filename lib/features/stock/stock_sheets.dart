import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/stock_repository.dart';
import 'stock_providers.dart';

Future<void> showAddStockSheet(BuildContext context, Product p) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AddStockSheet(product: p),
    );

Future<void> showAdjustStockSheet(BuildContext context, Product p) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AdjustStockSheet(product: p),
    );

// ======================= TAMBAH STOK =======================

class AddStockSheet extends ConsumerStatefulWidget {
  const AddStockSheet({super.key, required this.product});
  final Product product;

  @override
  ConsumerState<AddStockSheet> createState() => _AddStockSheetState();
}

class _AddStockSheetState extends ConsumerState<AddStockSheet> {
  final _form = GlobalKey<FormState>();
  final _qty = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _qty.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    // jam = jam sekarang, tanggal = pilihan pengguna
    final now = DateTime.now();
    final when =
        DateTime(_date.year, _date.month, _date.day, now.hour, now.minute);

    try {
      await ref.read(stockRepositoryProvider).addStock(
            productId: widget.product.id,
            qty: int.parse(_qty.text),
            date: when,
            note: _note.text,
          );
      nav.pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Stok ${widget.product.name} ditambah')),
      );
    } on StockException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Tambah Stok',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('${p.name} · stok sekarang ${p.stock} ${p.unit}'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _qty,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                    labelText: 'Jumlah masuk (${p.unit}) *'),
                validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                    ? 'Harus lebih dari 0'
                    : null,
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Tanggal',
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(formatTanggalSaja(_date)),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  hintText: 'mis. beli dari Toko Maju',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================= KOREKSI STOK =======================

class AdjustStockSheet extends ConsumerStatefulWidget {
  const AdjustStockSheet({super.key, required this.product});
  final Product product;

  @override
  ConsumerState<AdjustStockSheet> createState() => _AdjustStockSheetState();
}

class _AdjustStockSheetState extends ConsumerState<AdjustStockSheet> {
  final _form = GlobalKey<FormState>();
  final _newStock = TextEditingController();
  final _reason = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _newStock.dispose();
    _reason.dispose();
    super.dispose();
  }

  int? get _diff {
    final v = int.tryParse(_newStock.text);
    return v == null ? null : v - widget.product.stock;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await ref.read(stockRepositoryProvider).adjustStock(
            productId: widget.product.id,
            newStock: int.parse(_newStock.text),
            reason: _reason.text,
          );
      nav.pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Stok ${widget.product.name} dikoreksi')),
      );
    } on StockException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final diff = _diff;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Koreksi Stok',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('${p.name} · stok di sistem ${p.stock} ${p.unit}'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _newStock,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Stok sebenarnya (${p.unit}) *',
                  helperText: diff == null
                      ? null
                      : diff == 0
                          ? 'Tidak ada selisih'
                          : 'Selisih: ${diff > 0 ? '+' : ''}$diff',
                ),
                validator: (v) =>
                    int.tryParse(v ?? '') == null ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _reason,
                decoration: const InputDecoration(
                  labelText: 'Alasan *',
                  hintText: 'mis. hasil hitung ulang, barang rusak',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: const Text('Simpan Koreksi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}