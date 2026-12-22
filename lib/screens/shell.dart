import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/logo.dart';
import 'capture.dart';
import 'more.dart';
import 'stock.dart';
import 'udhaar.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final pages = [
      HomeTab(goTo: (i) => setState(() => tab = i)),
      const BillsTab(),
      const StockTab(),
      const UdhaarTab(),
      const MoreTab(),
    ];
    return Scaffold(
      body: SafeArea(child: pages[tab]),
      // Camera always one tap away, except on Home where the hero card has it.
      floatingActionButton: tab == 0
          ? null
          : FloatingActionButton(
              onPressed: () => startCapture(context),
              backgroundColor: Brand.marigold,
              foregroundColor: Brand.ink,
              shape: const CircleBorder(),
              child: const Icon(Icons.photo_camera_rounded, size: 28),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: s.t('home')),
          NavigationDestination(icon: const Icon(Icons.receipt_long_outlined), selectedIcon: const Icon(Icons.receipt_long), label: s.t('bills')),
          NavigationDestination(
              icon: Badge(
                  isLabelVisible: s.lowStock.isNotEmpty,
                  label: Text('${s.lowStock.length}'),
                  child: const Icon(Icons.inventory_2_outlined)),
              label: s.t('stock')),
          NavigationDestination(icon: const Icon(Icons.account_balance_wallet_outlined), label: s.t('udhaar')),
          NavigationDestination(icon: const Icon(Icons.menu), label: s.t('more')),
        ],
      ),
    );
  }
}

class HomeTab extends StatelessWidget {
  final void Function(int) goTo;
  const HomeTab({super.key, required this.goTo});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final shop = s.shop!;
    final left = shop.parchiLimit - shop.parchiUsed;
    return RefreshIndicator(
      onRefresh: s.refresh,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 100), children: [
        Row(children: [
          const ParchiMark(size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(shop.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(DateFormat('EEEE, d MMM').format(DateTime.now()),
                  style: const TextStyle(color: Colors.black54, fontSize: 12)),
            ]),
          ),
          IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none)),
        ]),
        const SizedBox(height: 16),
        // Hero: snap a parchi
        InkWell(
          onTap: () => startCapture(context),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Brand.ink, borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.t('snapParchi'),
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(s.t('snapSub'), style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20)),
                    child: Text('$left ${s.t('parchiLeft')}',
                        style: const TextStyle(color: Brand.marigold, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ]),
              ),
              const CircleAvatar(
                radius: 32,
                backgroundColor: Brand.marigold,
                child: Icon(Icons.photo_camera_rounded, size: 32, color: Brand.ink),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _Stat(label: '${s.t('today')} · ${s.t('sales')}', value: rupee.format(s.todaySales), sub: '${s.todayBills.length} ${s.t('bills').toLowerCase()}', onTap: () => goTo(1))),
          const SizedBox(width: 10),
          Expanded(child: _Stat(label: s.t('udhaarDue'), value: rupee.format(s.totalDue), sub: '${s.debtors.length} grahak', color: Brand.red, onTap: () => goTo(3))),
        ]),
        const SizedBox(height: 10),
        if (s.lowStock.isNotEmpty)
          Card(
            child: ListTile(
              onTap: () => goTo(2),
              leading: const CircleAvatar(backgroundColor: Color(0xFFFDE2E2), child: Icon(Icons.warning_amber_rounded, color: Brand.red)),
              title: Text('${s.t('lowStock')} · ${s.lowStock.length} items', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(s.lowStock.take(3).map((i) => i.name).join(', '), maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: const Icon(Icons.chevron_right),
            ),
          ),
        const SizedBox(height: 20),
        Text(s.t('billsToday'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        if (s.bills.isEmpty) Text(s.t('noData')),
        for (final b in s.bills.take(5)) BillTile(bill: b),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value, sub;
  final Color color;
  final VoidCallback onTap;
  const _Stat({required this.label, required this.value, required this.sub, this.color = Brand.ink, required this.onTap});
  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(color: Colors.black54, fontSize: 12)),
              const SizedBox(height: 6),
              FittedBox(child: Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color))),
              Text(sub, style: const TextStyle(color: Colors.black45, fontSize: 12)),
            ]),
          ),
        ),
      );
}

class BillTile extends StatelessWidget {
  final Bill bill;
  const BillTile({super.key, required this.bill});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BillDoneScreen(bill: bill))),
          leading: CircleAvatar(
            backgroundColor: bill.kind == BillKind.gst ? const Color(0xFFE2F4EA) : const Color(0xFFEDEFF5),
            child: Icon(bill.kind == BillKind.gst ? Icons.verified_outlined : Icons.description_outlined,
                color: bill.kind == BillKind.gst ? Brand.green : Brand.ink),
          ),
          title: Text(bill.customer, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('${bill.id} · ${DateFormat('d MMM, h:mm a').format(bill.date)} · ${bill.kind == BillKind.gst ? s.t('gstBill') : s.t('estimate')}'),
          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(rupee.format(bill.total), style: const TextStyle(fontWeight: FontWeight.w800)),
            if (bill.status == PayStatus.credit)
              Text(s.t('udhaar'), style: const TextStyle(color: Brand.red, fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

class BillsTab extends StatefulWidget {
  const BillsTab({super.key});
  @override
  State<BillsTab> createState() => _BillsTabState();
}

class _BillsTabState extends State<BillsTab> {
  String q = '';
  BillKind? kind;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = s.bills
        .where((b) => kind == null || b.kind == kind)
        .where((b) => q.isEmpty || b.customer.toLowerCase().contains(q) || b.id.toLowerCase().contains(q))
        .toList();
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 100), children: [
      Text(s.t('bills'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      TextField(
        onChanged: (v) => setState(() => q = v.toLowerCase()),
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Grahak ya bill no.'),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, children: [
        ChoiceChip(label: const Text('Sab'), selected: kind == null, onSelected: (_) => setState(() => kind = null)),
        ChoiceChip(label: Text(s.t('estimate')), selected: kind == BillKind.estimate, onSelected: (_) => setState(() => kind = BillKind.estimate)),
        ChoiceChip(label: Text(s.t('gstBill')), selected: kind == BillKind.gst, onSelected: (_) => setState(() => kind = BillKind.gst)),
      ]),
      const SizedBox(height: 12),
      if (list.isEmpty) Text(s.t('noData')),
      for (final b in list) BillTile(bill: b),
    ]);
  }
}
