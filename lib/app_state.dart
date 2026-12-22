import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/parchi_ai.dart';
import 'data/repository.dart';
import 'l10n.dart';
import 'models.dart';

final rupee = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

class AppState extends ChangeNotifier {
  final Repository repo;
  AppState(this.repo);

  String lang = 'hl';
  bool langChosen = false;
  Shop? shop;
  List<Item> items = [];
  List<Customer> customers = [];
  List<Bill> bills = [];

  String t(String key) => tr(lang, key);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    lang = p.getString('lang') ?? 'hl';
    langChosen = p.containsKey('lang');
    final ai = ParchiEngine.values.where((e) => e.name == p.getString('parchiAi')).firstOrNull;
    if (ai != null && ParchiAi.isAvailable(ai)) ParchiAi.engine = ai;
    final name = p.getString('shopName');
    if (name != null) {
      shop = Shop(
        name: name,
        type: p.getString('shopType') ?? '',
        phone: p.getString('shopPhone') ?? '',
        gstin: p.getString('gstin') ?? '',
        parchiUsed: 2,
      );
      await refresh();
    }
    notifyListeners();
  }

  Future<void> refresh() async {
    items = await repo.items();
    customers = await repo.customers();
    bills = await repo.bills();
    notifyListeners();
  }

  Future<void> setParchiAi(ParchiEngine e) async {
    ParchiAi.engine = e;
    (await SharedPreferences.getInstance()).setString('parchiAi', e.name);
    notifyListeners();
  }

  Future<void> setLang(String code) async {
    lang = code;
    langChosen = true;
    (await SharedPreferences.getInstance()).setString('lang', code);
    notifyListeners();
  }

  Future<void> register(String name, String type, String phone, String gstin) async {
    shop = await repo.registerShop(name, type, phone, gstin);
    final p = await SharedPreferences.getInstance();
    await p.setString('shopName', name);
    await p.setString('shopType', type);
    await p.setString('shopPhone', phone);
    await p.setString('gstin', gstin);
    await refresh();
  }

  Future<void> logout() async {
    final p = await SharedPreferences.getInstance();
    for (final k in ['shopName', 'shopType', 'shopPhone', 'gstin']) {
      await p.remove(k);
    }
    shop = null;
    notifyListeners();
  }

  Future<void> saveBill(Bill b) async {
    await repo.saveBill(b);
    shop?.parchiUsed++;
    await refresh();
  }

  // dashboard numbers
  List<Bill> get todayBills {
    final now = DateTime.now();
    return bills
        .where((b) => b.date.year == now.year && b.date.month == now.month && b.date.day == now.day)
        .toList();
  }

  double get todaySales => todayBills.fold(0, (s, b) => s + b.total);
  double get totalDue => customers.fold(0, (s, c) => s + c.due);
  List<Item> get lowStock => items.where((i) => i.isLow).toList();
  List<Customer> get debtors =>
      customers.where((c) => c.due > 0).toList()..sort((a, b) => b.daysOverdue.compareTo(a.daysOverdue));
}
