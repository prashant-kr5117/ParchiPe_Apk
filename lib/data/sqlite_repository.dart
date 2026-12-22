import 'dart:convert';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models.dart';
import 'mock_repository.dart';
import 'parchi_ai.dart';

/// Saves items, customers and bills in a SQLite database on the phone, so
/// they survive app restarts. On first start it is filled with the 30-item
/// catalogue and the sample customers and bills.
///
/// Login/OTP and the sample parchi still come from [MockRepository] until the
/// backend is connected; then an ApiRepository replaces this class.
class SqliteRepository extends MockRepository {
  SqliteRepository({DatabaseFactory? factory, String? path})
      : _factory = factory ?? databaseFactory,
        _path = path;

  final DatabaseFactory _factory;
  final String? _path;
  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final path = _path ?? p.join(await _factory.getDatabasesPath(), 'parchipe.db');
    return _factory.openDatabase(path,
        options: OpenDatabaseOptions(version: 1, onCreate: (d, _) => _create(d)));
  }

  Future<void> _create(Database d) async {
    await d.execute('''CREATE TABLE items(
      id TEXT PRIMARY KEY, code TEXT UNIQUE NOT NULL, name TEXT NOT NULL, brand TEXT,
      category TEXT, unit TEXT, rate REAL, gst REAL, stock INTEGER, min_stock INTEGER,
      moq INTEGER, supplier TEXT, aliases TEXT)''');
    await d.execute('''CREATE TABLE customers(
      id TEXT PRIMARY KEY, name TEXT NOT NULL, phone TEXT, type TEXT, due REAL,
      due_since INTEGER, last_promise TEXT)''');
    // a bill's lines are stored as JSON, each pointing at its item by code
    await d.execute('''CREATE TABLE bills(
      id TEXT PRIMARY KEY, date INTEGER, customer TEXT, customer_phone TEXT,
      kind TEXT, status TEXT, lines TEXT)''');

    // first start: fill with the catalogue and sample data
    final batch = d.batch();
    for (final i in await super.items()) {
      batch.insert('items', _itemRow(i));
    }
    for (final c in await super.customers()) {
      batch.insert('customers', _customerRow(c));
    }
    for (final b in await super.bills()) {
      batch.insert('bills', _billRow(b));
    }
    await batch.commit(noResult: true);
  }

  // ---- rows <-> objects ----

  Map<String, Object?> _itemRow(Item i) => {
        'id': i.id, 'code': i.code, 'name': i.name, 'brand': i.brand, 'category': i.category,
        'unit': i.unit, 'rate': i.rate, 'gst': i.gstPct, 'stock': i.stock, 'min_stock': i.minStock,
        'moq': i.moq, 'supplier': i.supplier, 'aliases': jsonEncode(i.aliases),
      };

  Item _item(Map<String, Object?> r) => Item(
        id: r['id'] as String, code: r['code'] as String, name: r['name'] as String,
        brand: (r['brand'] ?? '') as String, category: (r['category'] ?? '') as String,
        unit: (r['unit'] ?? 'pc') as String, rate: (r['rate'] as num).toDouble(),
        gstPct: (r['gst'] as num?)?.toDouble() ?? 18, stock: (r['stock'] as int?) ?? 0,
        minStock: (r['min_stock'] as int?) ?? 0, moq: (r['moq'] as int?) ?? 1,
        supplier: (r['supplier'] ?? '') as String,
        aliases: [for (final a in jsonDecode((r['aliases'] ?? '[]') as String) as List) a.toString()],
      );

  Map<String, Object?> _customerRow(Customer c) => {
        'id': c.id, 'name': c.name, 'phone': c.phone, 'type': c.type, 'due': c.due,
        'due_since': c.dueSince?.millisecondsSinceEpoch, 'last_promise': c.lastPromise,
      };

  Customer _customer(Map<String, Object?> r) => Customer(
        id: r['id'] as String, name: r['name'] as String, phone: (r['phone'] ?? '') as String,
        type: (r['type'] ?? 'Retail') as String, due: (r['due'] as num?)?.toDouble() ?? 0,
        dueSince: r['due_since'] == null ? null : DateTime.fromMillisecondsSinceEpoch(r['due_since'] as int),
        lastPromise: r['last_promise'] as String?,
      );

  Map<String, Object?> _billRow(Bill b) => {
        'id': b.id, 'date': b.date.millisecondsSinceEpoch, 'customer': b.customer,
        'customer_phone': b.customerPhone, 'kind': b.kind.name, 'status': b.status.name,
        'lines': jsonEncode([
          for (final l in b.lines)
            {'raw': l.rawText, 'code': l.item?.code, 'qty': l.qty, 'rate': l.rate, 'doubtful': l.doubtful}
        ]),
      };

  Bill _bill(Map<String, Object?> r, Map<String, Item> byCode) => Bill(
        id: r['id'] as String,
        date: DateTime.fromMillisecondsSinceEpoch(r['date'] as int),
        customer: (r['customer'] ?? '') as String,
        customerPhone: (r['customer_phone'] ?? '') as String,
        kind: BillKind.values.byName((r['kind'] ?? 'estimate') as String),
        status: PayStatus.values.byName((r['status'] ?? 'paid') as String),
        lines: [
          for (final l in jsonDecode((r['lines'] ?? '[]') as String) as List)
            BillLine(
              rawText: (l['raw'] ?? '') as String,
              item: byCode[l['code']],
              qty: (l['qty'] as num).toDouble(),
              rate: (l['rate'] as num).toDouble(),
              doubtful: l['doubtful'] == true,
            )
        ],
      );

  // ---- Repository ----

  // The same Item objects are handed out every time, so screens that compare
  // items (dropdowns, bills) see one object per item.
  List<Item>? _itemCache;

  @override
  Future<List<Item>> items() async =>
      _itemCache ??= [for (final r in await (await db).query('items', orderBy: 'CAST(id AS INTEGER)')) _item(r)];

  @override
  Future<List<Customer>> customers() async =>
      [for (final r in await (await db).query('customers', orderBy: 'name')) _customer(r)];

  @override
  Future<List<Bill>> bills() async {
    final byCode = {for (final i in await items()) i.code: i};
    return [for (final r in await (await db).query('bills', orderBy: 'date DESC')) _bill(r, byCode)];
  }

  @override
  Future<List<BillLine>> readParchi(Uint8List? image) async {
    final list = await items();
    if (image != null && ParchiAi.enabled) return ParchiAi.read(image, list);
    // sample parchi: swap its items for the database's own item objects
    final byCode = {for (final i in list) i.code: i};
    return [
      for (final l in await super.readParchi(null))
        BillLine(rawText: l.rawText, item: byCode[l.item?.code], qty: l.qty,
            rate: l.rate, doubtful: l.doubtful)
    ];
  }

  @override
  Future<Bill> saveBill(Bill bill) async {
    final d = await db;
    await d.transaction((t) async {
      await t.insert('bills', _billRow(bill), conflictAlgorithm: ConflictAlgorithm.replace);
      // stock only goes down for a pakka (GST) bill, not an estimate
      if (bill.kind == BillKind.gst) {
        for (final l in bill.lines.where((l) => l.item != null)) {
          l.item!.stock -= l.qty.round();
          await t.update('items', {'stock': l.item!.stock}, where: 'code = ?', whereArgs: [l.item!.code]);
        }
      }
      if (bill.status == PayStatus.credit) {
        final rows = await t.query('customers', where: 'name = ?', whereArgs: [bill.customer], limit: 1);
        if (rows.isNotEmpty) {
          final c = _customer(rows.first);
          c.due += bill.total;
          c.dueSince ??= bill.date;
          await t.update('customers', _customerRow(c), where: 'id = ?', whereArgs: [c.id]);
        } else {
          final c = Customer(
              id: 'c${DateTime.now().millisecondsSinceEpoch}', name: bill.customer,
              phone: bill.customerPhone, due: bill.total, dueSince: bill.date);
          await t.insert('customers', _customerRow(c));
        }
      }
    });
    return bill;
  }

  @override
  Future<void> updateCustomer(Customer c) async =>
      (await db).update('customers', _customerRow(c), where: 'id = ?', whereArgs: [c.id]);

  @override
  Future<void> applyStockCount(List<CountRow> rows) async {
    final d = await db;
    await d.transaction((t) async {
      for (final r in rows) {
        r.item.stock = r.counted;
        await t.update('items', {'stock': r.counted}, where: 'code = ?', whereArgs: [r.item.code]);
      }
    });
  }
}
