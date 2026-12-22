import 'dart:typed_data';
import '../models.dart';

/// Everything the app needs from the ParchiPe backend.
/// Today [SqliteRepository] implements it with a database on the phone
/// (filled with sample data on first start); later an ApiRepository will
/// call app.parchipe.in with the same methods.
abstract class Repository {
  Future<void> sendOtp(String phone);
  Future<bool> verifyOtp(String phone, String otp);
  Future<Shop> registerShop(String name, String type, String phone, String gstin);

  Future<List<Item>> items();
  Future<List<Customer>> customers();
  Future<List<Bill>> bills();

  /// Send the parchi photo, get back matched lines (doubtful ones flagged).
  Future<List<BillLine>> readParchi(Uint8List? image);

  Future<Bill> saveBill(Bill bill);
  Future<void> sendReminder(Customer c, {bool call = false});

  /// Save changes to a customer, e.g. udhaar marked as paid.
  Future<void> updateCustomer(Customer c);
  Future<void> applyStockCount(List<CountRow> rows);
}
