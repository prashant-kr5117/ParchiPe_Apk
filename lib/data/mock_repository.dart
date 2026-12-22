import 'dart:typed_data';
import '../models.dart';
import 'repository.dart';
import 'sarvam_reader.dart';

/// Sample data shaped like a sanitary & hardware shop.
class MockRepository implements Repository {
  final _items = <Item>[
    Item(id: '1', code: 'BC-204', name: 'Bib cock 2-way CP', brand: 'Jaquar', rate: 485, stock: 78, minStock: 20, moq: 10, supplier: 'Jaquar Distributor'),
    Item(id: '2', code: 'PE-12', name: 'PVC elbow ½"', brand: 'Astral', rate: 14, stock: 5, minStock: 25, moq: 50, supplier: 'Astral Pipes Agency'),
    Item(id: '3', code: 'JQ-BM101', name: 'Basin mixer', brand: 'Jaquar', rate: 3560, stock: 6, minStock: 2, moq: 2, supplier: 'Jaquar Distributor'),
    Item(id: '4', code: 'TT-12', name: 'Teflon tape 12m', brand: 'Generic', rate: 12, stock: 240, minStock: 50, moq: 100, supplier: 'Local Wholesale'),
    Item(id: '5', code: 'JQ-PC01', name: 'Pillar cock', brand: 'Jaquar', rate: 1290, stock: 4, minStock: 4, moq: 2, supplier: 'Jaquar Distributor'),
    Item(id: '6', code: 'HV-MCB32', name: 'MCB 32A', brand: 'Havells', rate: 395, stock: 7, minStock: 10, moq: 10, supplier: 'Havells Agency'),
    Item(id: '7', code: 'JQ-AC15', name: 'Angle cock 15mm', brand: 'Jaquar', rate: 640, stock: 41, minStock: 10, moq: 5, supplier: 'Jaquar Distributor'),
    Item(id: '8', code: 'JQ-WM22', name: 'Wall mixer', brand: 'Jaquar', rate: 4890, stock: 46, minStock: 5, moq: 2, supplier: 'Jaquar Distributor'),
    Item(id: '9', code: 'AS-CP1', name: 'CPVC pipe 1" (3m)', brand: 'Astral', rate: 520, stock: 60, minStock: 20, moq: 10, supplier: 'Astral Pipes Agency'),
    Item(id: '10', code: 'HW-FT01', name: 'Flush tank (white)', brand: 'Hindware', rate: 2150, stock: 3, minStock: 3, moq: 2, supplier: 'Hindware Dealer'),
  ];

  late final _customers = <Customer>[
    Customer(id: 'c1', name: 'Ramesh Plumber', phone: '9876500001', type: 'Plumber', due: 6870, dueSince: DateTime.now().subtract(const Duration(days: 4))),
    Customer(id: 'c2', name: 'Anil Kumar', phone: '9876500002', type: 'Contractor', due: 12450, dueSince: DateTime.now().subtract(const Duration(days: 38)), lastPromise: 'Kal tak poora paisa UPI se de dunga.'),
    Customer(id: 'c3', name: 'Verma Constructions', phone: '9876500003', type: 'Contractor', due: 28900, dueSince: DateTime.now().subtract(const Duration(days: 17))),
    Customer(id: 'c4', name: 'Suresh (retail)', phone: '9876500004', type: 'Retail'),
  ];

  late final _bills = <Bill>[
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
  Future<List<Item>> items() async => _items;
  @override
  Future<List<Customer>> customers() async => _customers;
  @override
  Future<List<Bill>> bills() async => _bills;

  @override
  Future<List<BillLine>> readParchi(Uint8List? image) async {
    // Real photo → read it with Sarvam and match it against _items. Without a
    // key, fail loudly: demo lines here would look like a real match.
    if (image != null) {
      if (!SarvamReader.enabled) {
        throw Exception('SARVAM_API_KEY missing: build with --dart-define-from-file=secrets.json');
      }
      return SarvamReader.read(image, _items);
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
  Future<void> applyStockCount(List<CountRow> rows) async {
    for (final r in rows) {
      r.item.stock = r.counted;
    }
  }
}
