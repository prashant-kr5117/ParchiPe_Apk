class Item {
  final String id, code, name, brand, unit, supplier;
  final double rate;
  final double gstPct;
  int stock;
  final int minStock, moq;
  final String category;

  /// Other names for this item in every app language (Hinglish, Hindi,
  /// Marathi, Gujarati, Tamil, Kannada, Telugu, Bengali, English variants).
  final List<String> aliases;
  Item({
    this.category = '',
    this.aliases = const [],
    required this.id,
    required this.code,
    required this.name,
    required this.brand,
    required this.rate,
    this.unit = 'pc',
    this.gstPct = 18,
    this.stock = 0,
    this.minStock = 0,
    this.moq = 1,
    this.supplier = '',
  });
  bool get isLow => stock <= minStock;

  factory Item.fromJson(String id, Map<String, dynamic> j) => Item(
        id: id,
        code: j['code'],
        name: j['name'],
        brand: j['brand'] ?? '',
        category: j['category'] ?? '',
        unit: j['unit'] ?? 'pc',
        rate: (j['rate'] as num).toDouble(),
        gstPct: (j['gst'] as num?)?.toDouble() ?? 18,
        stock: (j['stock'] as num?)?.toInt() ?? 0,
        minStock: (j['minStock'] as num?)?.toInt() ?? 0,
        moq: (j['moq'] as num?)?.toInt() ?? 1,
        supplier: j['supplier'] ?? '',
        aliases: [
          for (final list in ((j['names'] as Map?) ?? {}).values)
            for (final n in list as List) n.toString()
        ],
      );

  /// How well some written text matches this item: 0 = no match, higher = better.
  /// Works for any script: compares the item's name, code and every alias.
  int matchScore(String text) {
    final t = _norm(text);
    if (t.isEmpty) return 0;
    var best = 0;
    for (final n in [name, code, '$brand $name', ...aliases]) {
      final a = _norm(n);
      if (a.length < 2) continue;
      if (t == a) return 100;
      if (t.contains(a)) {
        best = best < 50 + a.length ? 50 + a.length : best;
      } else if (a.contains(t) && t.length >= 3) {
        best = best < 40 ? 40 : best;
      }
    }
    return best;
  }

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N} ]', unicode: true), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// Suggested reorder qty: enough to get above min, rounded up to MOQ.
  int get suggestedOrder {
    if (!isLow) return 0;
    final need = (minStock * 2) - stock;
    final packs = (need / moq).ceil().clamp(1, 1000);
    return packs * moq;
  }
}

/// One line read from a parchi.
class BillLine {
  final String rawText; // what was written on the parchi
  Item? item; // matched catalogue item
  double qty;
  double rate;
  bool doubtful; // shown yellow until the owner confirms
  BillLine({
    required this.rawText,
    this.item,
    required this.qty,
    required this.rate,
    this.doubtful = false,
  });
  double get amount => qty * rate;
}

enum BillKind { estimate, gst }

enum PayStatus { paid, credit }

class Bill {
  final String id;
  final DateTime date;
  final String customer, customerPhone;
  final List<BillLine> lines;
  BillKind kind;
  PayStatus status;
  Bill({
    required this.id,
    required this.date,
    required this.customer,
    this.customerPhone = '',
    required this.lines,
    this.kind = BillKind.estimate,
    this.status = PayStatus.paid,
  });
  double get subtotal => lines.fold(0, (s, l) => s + l.amount);
  double get gst => kind == BillKind.gst
      ? lines.fold(0, (s, l) => s + l.amount * (l.item?.gstPct ?? 18) / 100)
      : 0;
  double get total => subtotal + gst;
}

class Customer {
  final String id, name, phone, type; // type: plumber / contractor / retail
  double due;
  DateTime? dueSince;
  String? lastPromise; // what they said on the reminder call
  Customer({
    required this.id,
    required this.name,
    required this.phone,
    this.type = 'Retail',
    this.due = 0,
    this.dueSince,
    this.lastPromise,
  });
  int get daysOverdue =>
      dueSince == null ? 0 : DateTime.now().difference(dueSince!).inDays;
}

class CountRow {
  final Item item;
  int counted;
  CountRow(this.item, this.counted);
  int get diff => counted - item.stock;
}

class Shop {
  String name, type, phone, gstin;
  String plan;
  int parchiUsed, parchiLimit;
  Shop({
    required this.name,
    required this.type,
    required this.phone,
    this.gstin = '',
    this.plan = 'Free',
    this.parchiUsed = 0,
    this.parchiLimit = 30,
  });
}
