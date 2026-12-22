import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme.dart';

class UdhaarTab extends StatelessWidget {
  const UdhaarTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 100), children: [
      Text(s.t('udhaar'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      Card(
        color: Brand.ink,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.t('udhaarDue'), style: const TextStyle(color: Colors.white70)),
                Text(rupee.format(s.totalDue),
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                Text('${s.debtors.length} grahak', style: const TextStyle(color: Brand.marigold)),
              ]),
            ),
            const Icon(Icons.account_balance_wallet, color: Brand.marigold, size: 40),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      const Text('Vinamra reminder, UPI link ke saath — aapke naam se, tameez se.',
          style: TextStyle(color: Colors.black54, fontSize: 12)),
      const SizedBox(height: 12),
      if (s.debtors.isEmpty) Text(s.t('noData')),
      for (final c in s.debtors)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: ListTile(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerScreen(customer: c))),
              leading: CircleAvatar(
                backgroundColor: c.daysOverdue > 30 ? const Color(0xFFFDE2E2) : const Color(0xFFFFF1D0),
                child: Text(c.name[0], style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.ink)),
              ),
              title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${c.type} · ${c.daysOverdue} ${s.t('overdue')}',
                  style: TextStyle(color: c.daysOverdue > 30 ? Brand.red : Colors.black54)),
              trailing: Text(rupee.format(c.due), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ),
        ),
    ]);
  }
}

class CustomerScreen extends StatefulWidget {
  final Customer customer;
  const CustomerScreen({super.key, required this.customer});
  @override
  State<CustomerScreen> createState() => _CustomerScreenState();
}

class _CustomerScreenState extends State<CustomerScreen> {
  Customer get c => widget.customer;

  String get message =>
      'Namaste ${c.name} ji 🙏 aapka ${rupee.format(c.due)} ka bill '
      '(${c.dueSince != null ? DateFormat('d MMM').format(c.dueSince!) : ''}) baaki hai. '
      'Jab suvidha ho, is link se de dijiye: upi://pay?pa=shop@upi&am=${c.due.toStringAsFixed(0)}\n— ${context.read<AppState>().shop!.name}';

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final bills = s.bills.where((b) => b.customer == c.name).toList();
    return Scaffold(
      appBar: AppBar(title: Text(c.name)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.t('udhaarDue'), style: const TextStyle(color: Colors.black54)),
              Text(rupee.format(c.due), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Brand.red)),
              Text('${c.daysOverdue} ${s.t('overdue')} · +91 ${c.phone}', style: const TextStyle(color: Colors.black54)),
            ]),
          ),
        ),
        if (c.lastPromise != null) ...[
          const SizedBox(height: 12),
          Card(
            color: const Color(0xFFE2F4EA),
            child: ListTile(
              leading: const Icon(Icons.record_voice_over, color: Brand.green),
              title: const Text('Reminder call · Vaada kiya', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('"${c.lastPromise}"'),
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Text('WhatsApp message (preview)', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFDCF8C6), borderRadius: BorderRadius.circular(12)),
          child: Text(message),
        ),
        const SizedBox(height: 16),
        Text(s.t('bills'), style: const TextStyle(fontWeight: FontWeight.w700)),
        for (final b in bills)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(b.id),
            subtitle: Text(DateFormat('d MMM yyyy').format(b.date)),
            trailing: Text(rupee.format(b.total)),
          ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF25D366)),
                  onPressed: () => launchUrl(
                      Uri.parse('https://wa.me/91${c.phone}?text=${Uri.encodeComponent(message)}'),
                      mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.send),
                  label: Text(s.t('remind')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await s.repo.sendReminder(c, call: true);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Reminder call tay ho gayi. Grahak ka jawab yahan likha milega.')));
                    }
                  },
                  icon: const Icon(Icons.call_outlined),
                  label: Text(s.t('callRemind')),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () async {
                  setState(() {
                    c.due = 0;
                    c.dueSince = null;
                  });
                  await s.repo.updateCustomer(c);
                  await s.refresh();
                  if (!context.mounted) return;
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.check_circle_outline, color: Brand.green),
                label: Text('${s.t('markPaid')} (${rupee.format(c.due)})'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
