import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/logo.dart';

class LanguageScreen extends StatefulWidget {
  final bool fromSettings;
  const LanguageScreen({super.key, this.fromSettings = false});
  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  late String picked = context.read<AppState>().lang;
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: widget.fromSettings ? AppBar() : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (!widget.fromSettings) ...[const ParchiLogo(), const SizedBox(height: 28)],
            Text(tr(picked, 'chooseLang'),
                style: Theme.of(context).textTheme.headlineSmall!.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(tr(picked, 'chooseLangSub'), style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                childAspectRatio: 2.4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: [
                  for (final l in languages)
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => picked = l.code),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: picked == l.code ? const Color(0xFFFFF1D0) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: picked == l.code ? Brand.marigold : Colors.black12,
                              width: picked == l.code ? 2 : 1),
                        ),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.native, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                              Text(l.english, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                            ]),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  await s.setLang(picked);
                  if (widget.fromSettings && context.mounted) Navigator.pop(context);
                },
                child: Text(tr(picked, 'continue')),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

const shopTypes = [
  'Sanitary / bathware', 'Hardware', 'Plumbing', 'Electricals',
  'Paints', 'Building material', 'Wholesale', 'Kuch aur',
];

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final phone = TextEditingController();
  final otp = TextEditingController();
  final shopName = TextEditingController();
  final gstin = TextEditingController();
  String shopType = shopTypes.first;
  int step = 0; // 0 phone, 1 otp, 2 shop details
  bool busy = false;

  Future<void> next() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      if (step == 0) {
        if (phone.text.length != 10) return _err('10 digit mobile number daalein');
        await s.repo.sendOtp(phone.text);
        setState(() => step = 1);
      } else if (step == 1) {
        final ok = await s.repo.verifyOtp(phone.text, otp.text);
        if (!ok) return _err('OTP galat hai');
        setState(() => step = 2);
      } else {
        if (shopName.text.trim().isEmpty) return _err('Dukaan ka naam daalein');
        await s.register(shopName.text.trim(), shopType, phone.text, gstin.text.trim());
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _err(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const ParchiLogo(),
          const SizedBox(height: 28),
          Text(s.t('tagline'),
              style: Theme.of(context).textTheme.headlineSmall!.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('Har mahine 30 parchi free. Card nahi chahiye.',
              style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 28),
          if (step == 0)
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: s.t('mobile'), prefixText: '+91  '),
            ),
          if (step == 1) ...[
            Text('${s.t('otpSent')}: +91 ${phone.text}'),
            const SizedBox(height: 12),
            TextField(
              controller: otp,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(fontSize: 22, letterSpacing: 8),
              decoration: InputDecoration(labelText: s.t('enterOtp'), helperText: 'Demo: koi bhi 6 ank'),
            ),
          ],
          if (step == 2) ...[
            TextField(controller: shopName, decoration: InputDecoration(labelText: s.t('shopName'))),
            const SizedBox(height: 16),
            Text(s.t('shopType'), style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in shopTypes)
                ChoiceChip(label: Text(t), selected: shopType == t, onSelected: (_) => setState(() => shopType = t)),
            ]),
            const SizedBox(height: 16),
            TextField(
                controller: gstin,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(labelText: s.t('gstin'))),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: busy ? null : next,
            child: busy
                ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(step == 0 ? s.t('sendOtp') : step == 1 ? s.t('verify') : s.t('createAccount')),
          ),
          const SizedBox(height: 24),
          const Row(children: [
            Icon(Icons.lock_outline, size: 16, color: Colors.black45),
            SizedBox(width: 6),
            Expanded(
                child: Text('Naye device par 2-step code · Har login ka alert WhatsApp par',
                    style: TextStyle(fontSize: 12, color: Colors.black45))),
          ]),
        ]),
      ),
    );
  }
}
