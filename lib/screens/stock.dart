import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme.dart';

class StockTab extends StatefulWidget {
  const StockTab({super.key});
  @override
  State<StockTab> createState() => _StockTabState();
}

class _StockTabState extends State<StockTab> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = s.items
        // search also finds items by their names in other languages
        .where((i) => q.isEmpty || '${i.name} ${i.code} ${i.brand} ${i.aliases.join(' ')}'.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => (b.isLow ? 1 : 0).compareTo(a.isLow ? 1 : 0));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 100), children: [
      Row(children: [
        Expanded(child: Text(s.t('stock'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
        TextButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StockCountScreen())),
          icon: const Icon(Icons.fact_check_outlined),
          label: Text(s.t('stockCount')),
        ),
      ]),
      if (s.lowStock.isNotEmpty) ...[
        const SizedBox(height: 8),
        Card(
          color: const Color(0xFFFFF5F5),
          child: ListTile(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PurchaseOrderScreen())),
            leading: const Icon(Icons.local_shipping_outlined, color: Brand.red),
            title: Text('${s.t('lowStock')} · ${s.lowStock.length} items', style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(s.t('suggestedOrder')),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
      ],
      const SizedBox(height: 12),
      TextField(
        onChanged: (v) => setState(() => q = v.toLowerCase()),
        decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: s.t('searchItems')),
      ),
      const SizedBox(height: 12),
      for (final i in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: ListTile(
              title: Text('${i.brand} ${i.name}', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${i.code} · ${rupee.format(i.rate)} · min ${i.minStock}'),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: i.isLow ? const Color(0xFFFDE2E2) : const Color(0xFFE2F4EA),
                    borderRadius: BorderRadius.circular(20)),
                child: Text('${i.stock} ${i.unit}',
                    style: TextStyle(fontWeight: FontWeight.w800, color: i.isLow ? Brand.red : Brand.green)),
              ),
            ),
          ),
        ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Excel ya Tally se item list import — backend judne par'))),
        icon: const Icon(Icons.upload_file),
        label: const Text('Item list import karein (Excel / Tally)'),
      ),
    ]);
  }
}

class PurchaseOrderScreen extends StatelessWidget {
  const PurchaseOrderScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final bySupplier = <String, List<Item>>{};
    for (final i in s.lowStock) {
      bySupplier.putIfAbsent(i.supplier, () => []).add(i);
    }
    return Scaffold(
      appBar: AppBar(title: Text(s.t('suggestedOrder'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final e in bySupplier.entries) ...[
          Text(e.key, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          Card(
            child: Column(children: [
              for (final i in e.value)
                ListTile(
                  title: Text('${i.brand} ${i.name}'),
                  subtitle: Text('Stock ${i.stock} · min ${i.minStock} · MOQ ${i.moq}'),
                  trailing: Text('+${i.suggestedOrder}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Brand.green)),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF25D366)),
                    onPressed: () {
                      final text = StringBuffer('Namaste 🙏 ${s.shop!.name} ka order:\n');
                      for (final i in e.value) {
                        text.writeln('• ${i.brand} ${i.name} (${i.code}) — ${i.suggestedOrder} ${i.unit}');
                      }
                      text.write('Dhanyavaad');
                      SharePlus.instance.share(ShareParams(text: text.toString()));
                    },
                    icon: const Icon(Icons.send),
                    label: Text(s.t('sendPo')),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),
        ],
      ]),
    );
  }
}

class StockCountScreen extends StatefulWidget {
  const StockCountScreen({super.key});
  @override
  State<StockCountScreen> createState() => _StockCountScreenState();
}

class _StockCountScreenState extends State<StockCountScreen> {
  late final rows = context.read<AppState>().items.map((i) => CountRow(i, i.stock)).toList();

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final diffs = rows.where((r) => r.diff != 0).toList();
    final value = diffs.fold<double>(0, (t, r) => t + r.diff * r.item.rate);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('stockCount'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Shelf par jo gina, woh daalein. Stock tabhi badlega jab aap manzoor karein.',
            style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 12),
        for (final r in rows)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${r.item.brand} ${r.item.name}'),
              subtitle: Text('System: ${r.item.stock}${r.diff != 0 ? '   Antar: ${r.diff > 0 ? '+' : ''}${r.diff}' : ''}',
                  style: TextStyle(color: r.diff == 0 ? Colors.black54 : Brand.red)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(onPressed: () => setState(() => r.counted = (r.counted - 1).clamp(0, 99999)), icon: const Icon(Icons.remove_circle_outline)),
                Text('${r.counted}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                IconButton(onPressed: () => setState(() => r.counted++), icon: const Icon(Icons.add_circle_outline)),
              ]),
            ),
          ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: diffs.isEmpty
                ? null
                : () async {
                    await s.repo.applyStockCount(diffs);
                    await s.refresh();
                    if (context.mounted) Navigator.pop(context);
                  },
            child: Text('${s.t('approve')} · ${diffs.length} antar · ${rupee.format(value)}'),
          ),
        ),
      ),
    );
  }
}
