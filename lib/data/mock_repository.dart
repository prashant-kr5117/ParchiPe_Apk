import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import '../models.dart';
import 'repository.dart';
import 'parchi_ai.dart';

/// Sample data shaped like a sanitary & hardware shop.
class MockRepository implements Repository {
  /// The shop's items, loaded from assets/catalog.json (30 pipe & sanitary
  /// items, each with names in all 9 app languages).
  late List<Item> _items;
  late List<Bill> _bills;
  Future<void>? _loading;
  Future<void> _ready() => _loading ??= _load();

  Future<void> _load() async {
    final json = jsonDecode(await rootBundle.loadString('assets/catalog.json'));
    var n = 0;
    _items = [for (final j in json['items'] as List) Item.fromJson('${++n}', j)];
    _bills = _sampleBills();
  }
  late final _customers = <Customer>[
    Customer(id: 'c1', name: 'Ramesh Plumber', phone: '9876500001', type: 'Plumber', due: 6870, dueSince: DateTime.now().subtract(const Duration(days: 4))),
    Customer(id: 'c2', name: 'Anil Kumar', phone: '9876500002', type: 'Contractor', due: 12450, dueSince: DateTime.now().subtract(const Duration(days: 38)), lastPromise: 'Kal tak poora paisa UPI se de dunga.'),
    Customer(id: 'c3', name: 'Verma Constructions', phone: '9876500003', type: 'Contractor', due: 28900, dueSince: DateTime.now().subtract(const Duration(days: 17))),
    Customer(id: 'c4', name: 'Suresh (retail)', phone: '9876500004', type: 'Retail'),
  ];

  List<Bill> _sampleBills() => <Bill>[
    Bill(
      id: 'B-1042',
      date: DateTime.now().subtract(const Duration(hours: 2)),
      customer: 'Ramesh Plumber',
      customerPhone: '9876500001',
      status: PayStatus.credit,
      lines: [
        BillLine(rawText: 'CP 2-way bib cock — 6', item: _items[0], qty: 6, rate: 485),
        BillLine(rawText: 'PVC ½" elbow — 20 nos', item: _items[1], qty: 20, rate: 14),
        BillLine(rawText: 'Basin mixer — 1', item: _items[2], qty: 1, rate: 3560),
        BillLine(rawText: 'Teflon tape — 10', item: _items[3], qty: 10, rate: 12),
      ],
    ),
    Bill(
      id: 'B-1041',
      date: DateTime.now().subtract(const Duration(hours: 5)),
      customer: 'Suresh (retail)',
      kind: BillKind.gst,
      lines: [BillLine(rawText: 'Angle cock 15mm — 2', item: _items[6], qty: 2, rate: 640)],
    ),
  ];

  @override
  Future<void> sendOtp(String phone) async =>
      Future.delayed(const Duration(milliseconds: 600));

  @override
  Future<bool> verifyOtp(String phone, String otp) async {
    await Future.delayed(const Duration(milliseconds: 600));
    return otp.length == 6; // any 6 digits work in demo mode
  }

  @override
  Future<Shop> registerShop(String name, String type, String phone, String gstin) async =>
      Shop(name: name, type: type, phone: phone, gstin: gstin, parchiUsed: 2);

  @override
  Future<List<Item>> items() async { await _ready(); return _items; }
  @override
  Future<List<Customer>> customers() async => _customers;
  @override
  Future<List<Bill>> bills() async { await _ready(); return _bills; }

  @override
  Future<List<BillLine>> readParchi(Uint8List? image) async {
    await _ready();
    // Real photo + a test key → read it with the chosen AI (Claude or Sarvam); sample parchi → demo lines.
    if (image != null && ParchiAi.enabled) {
      return ParchiAi.read(image, _items);
    }
    await Future.delayed(const Duration(seconds: 2));
    return [
      BillLine(rawText: 'CP 2-way bib cock — 6', item: _items[0], qty: 6, rate: _items[0].rate),
      BillLine(rawText: 'PVC ½" elbow — 20 nos', item: _items[1], qty: 20, rate: _items[1].rate),
      BillLine(rawText: 'Basin mixer (Jaq?) — 1', item: _items[2], qty: 1, rate: _items[2].rate, doubtful: true),
      BillLine(rawText: 'Teflon tape — 10', item: _items[3], qty: 10, rate: _items[3].rate),
      BillLine(rawText: 'Flush tank wh — 1', item: _items[9], qty: 1, rate: _items[9].rate, doubtful: true),
    ];
  }

  @override
  Future<Bill> saveBill(Bill bill) async {
    await _ready();
    _bills.insert(0, bill);
    // stock only goes down for a pakka (GST) bill, not an estimate
    if (bill.kind == BillKind.gst) {
      for (final l in bill.lines) {
        l.item?.stock -= l.qty.round();
      }
    }
    if (bill.status == PayStatus.credit) {
      final c = _customers.where((c) => c.name == bill.customer).firstOrNull;
      if (c != null) {
        c.due += bill.total;
        c.dueSince ??= bill.date;
      } else {
        _customers.add(Customer(
            id: 'c${_customers.length + 1}',
            name: bill.customer,
            phone: bill.customerPhone,
            due: bill.total,
            dueSince: bill.date));
      }
    }
    return bill;
  }

  @override
  Future<void> sendReminder(Customer c, {bool call = false}) async =>
      Future.delayed(const Duration(milliseconds: 500));

  @override
  Future<void> updateCustomer(Customer c) async {} // objects are edited in place

  @override
  Future<void> applyStockCount(List<CountRow> rows) async {
    for (final r in rows) {
      r.item.stock = r.counted;
    }
  }
}


