import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/report_repository.dart';
import '../transactions/transaction_tile.dart';
import 'report_providers.dart';

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});
  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  @override
  void initState() {
    super.initState();
    // Selalu mulai dari hari ini / bulan ini
    Future.microtask(() {
      if (!mounted) return;
      ref.read(selectedDayProvider.notifier).reset();
      ref.read(selectedMonthProvider.notifier).reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Laporan'),
          bottom: const TabBar(tabs: [
            Tab(text: 'Harian'),
            Tab(text: 'Bulanan'),
            Tab(text: 'Menipis'),
          ]),
        ),
        body: const TabBarView(children: [
          _DailyTab(),
          _MonthlyTab(),
          _LowStockTab(),
        ]),
      ),
    );
  }
}

// ======================= HARIAN =======================

class _DailyTab extends ConsumerWidget {
  const _DailyTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(selectedDayProvider);
    final notifier = ref.read(selectedDayProvider.notifier);
    final report = ref.watch(dailyReportProvider);
    final txs = ref.watch(dailyTransactionsProvider);
    final isToday = !day.isBefore(dateOnly(DateTime.now()));

    return Column(
      children: [
        _PeriodNavigator(
          label: formatHariTanggal(day),
          onPrev: () => notifier.shift(-1),
          onNext: isToday ? null : () => notifier.shift(1),
          onTap: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: day,
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
            );
            if (d != null) notifier.set(d);
          },
        ),
        const Divider(height: 1),
        Expanded(
          child: report.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (r) {
              final txList = txs.value ?? const <SaleTransaction>[];
              return ListView(
                children: [
                  _StatGrid([
                    ('Jumlah transaksi', '${r.txCount}'),
                    ('Omzet', formatRupiah(r.revenue)),
                    ('Modal (HPP)', formatRupiah(r.cost)),
                    ('Estimasi laba', formatRupiah(r.profit)),
                    ('Barang terjual', '${r.itemsSold}'),
                  ]),
                  if (r.isEmpty && txList.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('Belum ada transaksi')),
                    ),
                  if (r.topProducts.isNotEmpty) ...[
                    const _SectionTitle('Barang terlaris'),
                    _TopProductList(r.topProducts.take(5).toList()),
                  ],
                  if (txList.isNotEmpty) ...[
                    const _SectionTitle('Transaksi'),
                    for (final t in txList) TransactionTile(tx: t),
                  ],
                  const SizedBox(height: 24),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

// ======================= BULANAN =======================

class _MonthlyTab extends ConsumerWidget {
  const _MonthlyTab();

  Future<void> _pickMonth(
      BuildContext context, WidgetRef ref, DateTime current) async {
    final now = DateTime.now();
    var year = current.year;

    final picked = await showDialog<DateTime>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setS(() => year--),
              ),
              Expanded(child: Center(child: Text('$year'))),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: year < now.year ? () => setS(() => year++) : null,
              ),
            ],
          ),
          content: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var m = 1; m <= 12; m++)
                ChoiceChip(
                  label: Text(namaBulanPendek(m)),
                  selected: year == current.year && m == current.month,
                  onSelected:
                      DateTime(year, m).isAfter(DateTime(now.year, now.month))
                          ? null
                          : (_) => Navigator.pop(ctx, DateTime(year, m)),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) ref.read(selectedMonthProvider.notifier).set(picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final notifier = ref.read(selectedMonthProvider.notifier);
    final report = ref.watch(monthlyReportProvider);
    final now = DateTime.now();
    final isCurrent = !month.isBefore(DateTime(now.year, now.month));

    return Column(
      children: [
        _PeriodNavigator(
          label: formatBulanTahun(month),
          onPrev: () => notifier.shift(-1),
          onNext: isCurrent ? null : () => notifier.shift(1),
          onTap: () => _pickMonth(context, ref, month),
        ),
        const Divider(height: 1),
        Expanded(
          child: report.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (r) {
              final divisor = isCurrent
                  ? now.day
                  : DateUtils.getDaysInMonth(month.year, month.month);
              final avg = divisor == 0 ? 0 : r.revenue ~/ divisor;
              final best = r.bestDay;

              return ListView(
                children: [
                  _StatGrid([
                    ('Jumlah transaksi', '${r.txCount}'),
                    ('Omzet', formatRupiah(r.revenue)),
                    ('Modal (HPP)', formatRupiah(r.cost)),
                    ('Estimasi laba', formatRupiah(r.profit)),
                    ('Rata-rata omzet/hari', formatRupiah(avg)),
                    ('Barang terjual', '${r.itemsSold}'),
                  ]),
                  if (r.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('Belum ada transaksi')),
                    ),
                  if (best != null)
                    ListTile(
                      leading: const Icon(Icons.emoji_events_outlined),
                      title: const Text('Omzet tertinggi'),
                      subtitle: Text(formatTanggalPendek(best.date)),
                      trailing: Text(
                        formatRupiah(best.revenue),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  if (r.days.isNotEmpty) ...[
                    const _SectionTitle('Rincian per hari'),
                    for (final d in r.days)
                      ListTile(
                        title: Text(formatTanggalPendek(d.date)),
                        subtitle: Text('${d.txCount} transaksi · '
                            'laba ${formatRupiah(d.profit)}'),
                        trailing: Text(
                          formatRupiah(d.revenue),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        onTap: () {
                          ref.read(selectedDayProvider.notifier).set(d.date);
                          DefaultTabController.of(context).animateTo(0);
                        },
                      ),
                  ],
                  if (r.topProducts.isNotEmpty) ...[
                    const _SectionTitle('10 barang terlaris'),
                    _TopProductList(r.topProducts.take(10).toList()),
                  ],
                  const SizedBox(height: 24),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

// ======================= STOK MENIPIS =======================

class _LowStockTab extends ConsumerWidget {
  const _LowStockTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final low = ref.watch(lowStockProvider);
    final scheme = Theme.of(context).colorScheme;

    return low.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (list) {
        if (list.isEmpty) {
          return const Center(child: Text('Tidak ada barang dengan stok menipis'));
        }
        return ListView.separated(
          itemCount: list.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final p = list[i];
            return ListTile(
              title: Text(p.name),
              subtitle: Text('Batas minimum: ${p.minStock} ${p.unit}'),
              trailing: Text(
                '${p.stock}',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(color: scheme.error),
              ),
              onTap: () => context.go('/stok/${p.id}'),
            );
          },
        );
      },
    );
  }
}

// ======================= WIDGET BERSAMA =======================

class _PeriodNavigator extends StatelessWidget {
  const _PeriodNavigator({
    required this.label,
    required this.onPrev,
    required this.onNext,
    required this.onTap,
  });
  final String label;
  final VoidCallback onPrev;
  final VoidCallback? onNext; // null = tombol nonaktif
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
              onPressed: onPrev, icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: TextButton(
              onPressed: onTap,
              child: Text(label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
          IconButton(
              onPressed: onNext, icon: const Icon(Icons.chevron_right)),
        ],
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid(this.stats);
  final List<(String, String)> stats;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.2,
      children: [
        for (final (label, value) in stats)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.labelMedium),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
      );
}

class _TopProductList extends StatelessWidget {
  const _TopProductList(this.items);
  final List<TopProduct> items;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < items.length; i++)
            ListTile(
              dense: true,
              leading: CircleAvatar(radius: 14, child: Text('${i + 1}')),
              title: Text(items[i].name),
              trailing: Text('${items[i].qty} terjual'),
            ),
        ],
      );
}