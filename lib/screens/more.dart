import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../app_state.dart';
import '../data/parchi_ai.dart';
import '../l10n.dart';
import '../theme.dart';
import 'onboarding.dart';

/// Choose which AI reads parchi photos (only those whose test key is in the build).
void _pickAi(BuildContext context, AppState s) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final e in ParchiEngine.values)
          ListTile(
            enabled: ParchiAi.isAvailable(e),
            leading: Icon(ParchiAi.engine == e ? Icons.radio_button_checked : Icons.radio_button_off,
                color: Brand.ink),
            title: Text(ParchiAi.label(e)),
            subtitle: ParchiAi.isAvailable(e) ? null : const Text('Is build mein key nahi hai'),
            onTap: () {
              s.setParchiAi(e);
              Navigator.pop(ctx);
            },
          ),
        const SizedBox(height: 8),
      ]),
    ),
  );
}

class MoreTab extends StatelessWidget {
  const MoreTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final shop = s.shop!;
    void go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 100), children: [
      Card(
        child: ListTile(
          leading: const CircleAvatar(backgroundColor: Brand.ink, child: Icon(Icons.storefront, color: Colors.white)),
          title: Text(shop.name, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text('${shop.type} · +91 ${shop.phone}'),
        ),
      ),
      const SizedBox(height: 12),
      // Referral: growth by word of mouth
      Card(
        color: const Color(0xFFFFF1D0),
        child: ListTile(
          onTap: () => go(const ReferScreen()),
          leading: const Icon(Icons.card_giftcard, color: Brand.ink),
          title: Text(s.t('refer'), style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: const Text('Dono ko 50 parchi extra free'),
          trailing: const Icon(Icons.chevron_right),
        ),
      ),
      const SizedBox(height: 12),
      _Group(children: [
        _Tile(Icons.insights_outlined, s.t('reports'), () => go(const ReportsScreen())),
        _Tile(Icons.workspace_premium_outlined, '${s.t('plans')} · ${shop.plan}', () => go(const PlansScreen())),
        _Tile(Icons.sync_alt, s.t('integrations'), () => go(const IntegrationsScreen())),
        _Tile(Icons.group_outlined, s.t('staff'), () => go(const StaffScreen())),
      ]),
      const SizedBox(height: 12),
      _Group(children: [
        _Tile(Icons.translate, '${s.t('language')} · ${languages.firstWhere((l) => l.code == s.lang).native}',
            () => go(const LanguageScreen(fromSettings: true))),
        _Tile(Icons.auto_awesome, 'Parchi padhne wala AI · ${ParchiAi.label(ParchiAi.engine)}',
            () => _pickAi(context, s)),
        _Tile(Icons.print_outlined, s.t('printer'), () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Bluetooth thermal printer — "Print" se system printer chalta hai')))),
        _Tile(Icons.support_agent, 'Madad / Demo book karein', () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Hum aapko call karenge — backend judne par')))),
      ]),
      const SizedBox(height: 12),
      _Group(children: [
        _Tile(Icons.logout, s.t('logout'), () => s.logout(), color: Brand.red),
      ]),
      const SizedBox(height: 16),
      const Center(child: Text('ParchiPe · v1.0 (demo data)', style: TextStyle(color: Colors.black38, fontSize: 12))),
    ]);
  }
}

class _Group extends StatelessWidget {
  final List<Widget> children;
  const _Group({required this.children});
  @override
  Widget build(BuildContext context) => Card(child: Column(children: children));
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color color;
  const _Tile(this.icon, this.title, this.onTap, {this.color = Brand.ink});
  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: TextStyle(color: color)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      );
}

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final byItem = <String, double>{};
    final byCustomer = <String, double>{};
    for (final b in s.bills) {
      byCustomer[b.customer] = (byCustomer[b.customer] ?? 0) + b.total;
      for (final l in b.lines) {
        final k = l.item?.name ?? l.rawText;
        byItem[k] = (byItem[k] ?? 0) + l.amount;
      }
    }
    final total = s.bills.fold<double>(0, (t, b) => t + b.total);
    Widget top(String title, Map<String, double> m) {
      final e = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final max = e.isEmpty ? 1.0 : e.first.value;
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (final x in e.take(5)) ...[
              Row(children: [
                Expanded(child: Text(x.key, overflow: TextOverflow.ellipsis)),
                Text(rupee.format(x.value), style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                  value: x.value / max, minHeight: 8, color: Brand.marigold,
                  backgroundColor: const Color(0xFFF1EEE6), borderRadius: BorderRadius.circular(4)),
              const SizedBox(height: 10),
            ],
          ]),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.t('reports'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          color: Brand.ink,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Is hafte ki bikri', style: TextStyle(color: Colors.white70)),
              Text(rupee.format(total), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
              Text('${s.bills.length} bills', style: const TextStyle(color: Brand.marigold)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        top('Kya bik raha hai', byItem),
        const SizedBox(height: 12),
        top('Top grahak / plumber', byCustomer),
      ]),
    );
  }
}

class PlansScreen extends StatelessWidget {
  const PlansScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final plans = [
      ('Free', '₹0', 'Try karne ke liye, ek counter', ['30 parchi har mahine', 'Estimate aur GST bill', 'WhatsApp par bhejo', 'Udhaar khaata']),
      ('Basic', '₹1,499/mahina', 'Roz ki billing wali dukaan', ['200 parchi har mahine', '3 users', 'WhatsApp udhaar reminders', 'Live stock, kam maal ka alert']),
      ('Professional', '₹4,999/mahina', 'Bheed wala counter, zyada udhaar', ['Unlimited parchi', '100 reminder calls', 'Tally, Zoho Books, Busy sync', 'Stock ginti aur MOQ purchase order']),
      ('Enterprise', '₹9,999+/mahina', 'Kai branch, wholesaler', ['Kai branch aur godown', 'Apne rules aur rate lists', 'Setup mein madad']),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(s.t('plans'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final p in plans)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: s.shop!.plan == p.$1 ? Brand.marigold : Colors.black12, width: s.shop!.plan == p.$1 ? 2 : 1)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(p.$1, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                  Text(p.$2, style: const TextStyle(fontWeight: FontWeight.w800)),
                ]),
                Text(p.$3, style: const TextStyle(color: Colors.black54)),
                const SizedBox(height: 8),
                for (final f in p.$4)
                  Row(children: [const Icon(Icons.check, size: 16, color: Brand.green), const SizedBox(width: 6), Text(f)]),
                const SizedBox(height: 10),
                if (s.shop!.plan == p.$1)
                  const Text('Aapka abhi ka plan', style: TextStyle(color: Brand.green, fontWeight: FontWeight.w700))
                else
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Upgrade payment — backend judne par'))),
                      child: Text('${p.$1} lein'),
                    ),
                  ),
              ]),
            ),
          ),
        const Text('Daam shuruaati dukanon ke liye hain aur GST alag hai.', style: TextStyle(color: Colors.black54, fontSize: 12)),
      ]),
    );
  }
}

class IntegrationsScreen extends StatelessWidget {
  const IntegrationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('integrations'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Munim ji ka kaam double nahi. Bills seedhe aapke accounting software mein.',
            style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 12),
        for (final n in ['Tally', 'Zoho Books', 'Busy'])
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.sync, color: Brand.ink),
              title: Text(n, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Professional plan'),
              trailing: OutlinedButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$n connect — backend judne par'))),
                child: const Text('Connect'),
              ),
            ),
          ),
      ]),
    );
  }
}

class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});
  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  final staff = [
    {'name': 'Aap (Owner)', 'role': 'Owner', 'rate': true, 'discount': true},
    {'name': 'Raju (Counter)', 'role': 'Counter', 'rate': false, 'discount': false},
  ];
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('staff'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Counter boy apni bhasha mein bill banaye. Rate aur discount aap tay karo.',
            style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 12),
        for (final m in staff)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Column(children: [
              ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(m['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(m['role'] as String),
              ),
              SwitchListTile(
                title: const Text('Rate badal sakta hai'),
                value: m['rate'] as bool,
                onChanged: m['role'] == 'Owner' ? null : (v) => setState(() => m['rate'] = v),
              ),
              SwitchListTile(
                title: const Text('Discount de sakta hai'),
                value: m['discount'] as bool,
                onChanged: m['role'] == 'Owner' ? null : (v) => setState(() => m['discount'] = v),
              ),
            ]),
          ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Staff invite WhatsApp par — backend judne par'))),
        icon: const Icon(Icons.person_add),
        label: Text(s.t('add')),
      ),
    );
  }
}

class ReferScreen extends StatelessWidget {
  const ReferScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final code = 'PP${s.shop!.phone.substring(s.shop!.phone.length - 4)}';
    final msg = 'Main ParchiPe use karta hoon — parchi ki photo se seedha pakka bill, WhatsApp par. '
        'Mere code $code se judo, dono ko 50 parchi free milengi: https://www.parchipe.in/?ref=$code';
    return Scaffold(
      appBar: AppBar(title: Text(s.t('refer'))),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Icon(Icons.card_giftcard, size: 72, color: Brand.marigold),
        const SizedBox(height: 12),
        const Text('Dost dukaandaar ko bulao,\ndono ko 50 parchi free',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Jab woh pehla pakka bill banayenge, dono ke khaate mein parchi jud jayengi.',
            textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              border: Border.all(color: Brand.marigold, width: 2), borderRadius: BorderRadius.circular(14), color: Colors.white),
          child: Column(children: [
            const Text('Aapka code', style: TextStyle(color: Colors.black54)),
            Text(code, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 4)),
          ]),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF25D366)),
          onPressed: () => SharePlus.instance.share(ShareParams(text: msg)),
          icon: const Icon(Icons.send),
          label: const Text('WhatsApp par bhejo'),
        ),
      ]),
    );
  }
}
