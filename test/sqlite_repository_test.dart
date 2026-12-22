import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:parchipe/data/sqlite_repository.dart';
import 'package:parchipe/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized(); // to read assets/catalog.json
  sqfliteFfiInit();
  late String path;

  setUp(() {
    path = '${Directory.systemTemp.createTempSync('parchipe').path}/test.db';
  });

  SqliteRepository open() => SqliteRepository(factory: databaseFactoryFfi, path: path);

  test('first start fills the database with the 30 items and sample data', () async {
    final repo = open();
    expect((await repo.items()).length, 30);
    expect((await repo.customers()).length, 4);
    expect((await repo.bills()).length, 2);
    final ft = (await repo.items()).firstWhere((i) => i.code == 'HW-FT01');
    expect(ft.aliases, contains('फ्लश टंकी'));
  });

  test('bills, stock and udhaar survive a restart', () async {
    var repo = open();
    final items = await repo.items();
    final elbow = items.firstWhere((i) => i.code == 'PE-12');
    final stockBefore = elbow.stock;
    await repo.saveBill(Bill(
      id: 'B-9001',
      date: DateTime.now(),
      customer: 'New Contractor',
      customerPhone: '9000000000',
      kind: BillKind.gst,
      status: PayStatus.credit,
      lines: [BillLine(rawText: 'kohni 3', item: elbow, qty: 3, rate: 14)],
    ));

    repo = open(); // "restart": a fresh repository on the same database file
    final bill = (await repo.bills()).firstWhere((b) => b.id == 'B-9001');
    expect(bill.lines.single.item?.code, 'PE-12');
    expect(bill.kind, BillKind.gst);
    expect((await repo.items()).firstWhere((i) => i.code == 'PE-12').stock, stockBefore - 3);
    final c = (await repo.customers()).firstWhere((c) => c.name == 'New Contractor');
    expect(c.due, closeTo(3 * 14 * 1.18, 0.01)); // GST bill on udhaar

    c.due = 0;
    c.dueSince = null;
    await repo.updateCustomer(c);
    repo = open();
    expect((await repo.customers()).firstWhere((c) => c.name == 'New Contractor').due, 0);
  });

  test('stock count is saved', () async {
    var repo = open();
    final tank = (await repo.items()).firstWhere((i) => i.code == 'SX-WT500');
    await repo.applyStockCount([CountRow(tank, 9)]);
    repo = open();
    expect((await repo.items()).firstWhere((i) => i.code == 'SX-WT500').stock, 9);
  });
}
