import 'dart:io';
import 'dart:typed_data';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme.dart';

/// Entry point: choose camera, gallery or the sample parchi.
Future<void> startCapture(BuildContext context) async {
  final s = context.read<AppState>();
  final source = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_camera), title: Text(s.t('camera')), onTap: () => Navigator.pop(ctx, 'camera')),
          ListTile(leading: const Icon(Icons.photo_library_outlined), title: Text(s.t('gallery')), onTap: () => Navigator.pop(ctx, 'gallery')),
          ListTile(leading: const Icon(Icons.auto_awesome, color: Brand.marigold), title: Text(s.t('trySample')), onTap: () => Navigator.pop(ctx, 'sample')),
        ]),
      ),
    ),
  );
  if (source == null || !context.mounted) return;
  Uint8List? bytes;
  if (source == 'camera') {
    // Document scanner: finds the slip's edges, crops and straightens it
    // (Google ML Kit on Android, Apple VisionKit on iPhone).
    try {
      final pages = await CunningDocumentScanner.getPictures(
          noOfPages: 1, scannerSource: ScannerSource.camera);
      if (pages == null || pages.isEmpty) return; // user cancelled
      bytes = await File(pages.first).readAsBytes();
    } catch (_) {
      // Scanner unavailable (e.g. no Google Play services): use the plain camera.
      bytes = null;
    }
  }
  if (source != 'sample' && bytes == null) {
    final f = await ImagePicker().pickImage(
        source: source == 'camera' ? ImageSource.camera : ImageSource.gallery, imageQuality: 80, maxWidth: 2000);
    if (f == null) return;
    bytes = await f.readAsBytes();
  }
  if (!context.mounted) return;
  Navigator.push(context, MaterialPageRoute(builder: (_) => ReviewScreen(image: bytes)));
}

class ReviewScreen extends StatefulWidget {
  final Uint8List? image;
  const ReviewScreen({super.key, this.image});
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  List<BillLine>? lines;
  final customer = TextEditingController(text: 'Ramesh Plumber');
  final phone = TextEditingController(text: '9876500001');
  bool showPhoto = false;

  @override
  void initState() {
    super.initState();
    context.read<AppState>().repo.readParchi(widget.image).then((l) {
      if (mounted) setState(() => lines = l);
    }).catchError((Object e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          duration: const Duration(seconds: 8),
          content: Text('Parchi padh nahi paaye: $e')));
      Navigator.pop(context);
    });
  }

  int get doubts => lines?.where((l) => l.doubtful).length ?? 0;
  double get total => lines?.fold<double>(0, (s, l) => s + l.amount) ?? 0;

  Future<void> editLine(BillLine l) async {
    final s = context.read<AppState>();
    final qty = TextEditingController(text: l.qty.toStringAsFixed(0));
    final rate = TextEditingController(text: l.rate.toStringAsFixed(0));
    Item? item = l.item;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Brand.doubt, borderRadius: BorderRadius.circular(10)),
              child: Text('Parchi par likha: "${l.rawText}"', style: const TextStyle(fontStyle: FontStyle.italic)),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<Item>(
              initialValue: item,
              isExpanded: true,
              decoration: InputDecoration(labelText: s.t('items')),
              items: [
                for (final i in s.items)
                  DropdownMenuItem(value: i, child: Text('${i.brand} ${i.name} (${i.code})', overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => set(() {
                item = v;
                rate.text = v!.rate.toStringAsFixed(0);
              }),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: qty, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('qty')))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: rate, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('rate'), prefixText: '₹ '))),
            ]),
            const SizedBox(height: 8),
            const Text('Ek baar sudhaara, ParchiPe yaad rakhega.', style: TextStyle(color: Colors.black54, fontSize: 12)),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sahi hai ✓'))),
          ]),
        ),
      ),
    );
    if (ok == true) {
      setState(() {
        l.item = item;
        l.qty = double.tryParse(qty.text) ?? l.qty;
        l.rate = double.tryParse(rate.text) ?? l.rate;
        l.doubtful = false;
      });
    }
  }

  Future<void> finish(BillKind kind) async {
    final s = context.read<AppState>();
    // Amount the customer actually pays: includes GST for a GST bill.
    final payable = Bill(id: '', date: DateTime.now(), customer: '', lines: lines!, kind: kind).total;
    final status = await showModalBottomSheet<PayStatus>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(rupee.format(payable), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            if (kind == BillKind.gst)
              Text('GST sahit', style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Brand.green),
                onPressed: () => Navigator.pop(ctx, PayStatus.paid), icon: const Icon(Icons.check), label: Text(s.t('paid')))),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(ctx, PayStatus.credit), icon: const Icon(Icons.schedule), label: Text(s.t('credit')))),
          ]),
        ),
      ),
    );
    if (status == null || !mounted) return;
    final bill = Bill(
      id: 'B-${1043 + s.bills.length}',
      date: DateTime.now(),
      customer: customer.text.trim().isEmpty ? 'Walk-in' : customer.text.trim(),
      customerPhone: phone.text.trim(),
      lines: lines!,
      kind: kind,
      status: status,
    );
    await s.saveBill(bill);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => BillDoneScreen(bill: bill, fresh: true)));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (lines == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(width: 64, height: 64, child: CircularProgressIndicator(strokeWidth: 5, color: Brand.marigold)),
            const SizedBox(height: 20),
            Text(s.t('reading'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            const Text('Model code, naam aur size se milaa rahe hain', style: TextStyle(color: Colors.black54)),
          ]),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('review')),
        actions: [
          if (widget.image != null)
            IconButton(onPressed: () => setState(() => showPhoto = !showPhoto), icon: const Icon(Icons.image_outlined)),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        if (showPhoto && widget.image != null)
          ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(widget.image!, height: 220, fit: BoxFit.cover)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: doubts > 0 ? Brand.doubt : const Color(0xFFE2F4EA), borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Icon(doubts > 0 ? Icons.touch_app : Icons.check_circle, color: doubts > 0 ? Brand.ink : Brand.green),
            const SizedBox(width: 8),
            Expanded(
                child: Text(doubts > 0 ? '$doubts ${s.t('doubtLines')}' : s.t('allChecked'),
                    style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextField(controller: customer, decoration: InputDecoration(labelText: s.t('customer'), prefixIcon: const Icon(Icons.person_outline)))),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'WhatsApp', prefixIcon: Icon(Icons.phone_outlined)))),
        ]),
        const SizedBox(height: 12),
        for (final l in lines!)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: l.doubtful ? Brand.doubt : Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: l.doubtful ? Brand.marigold : Colors.black12)),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => editLine(l),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(l.item != null ? '${l.item!.name} (${l.item!.code})' : l.rawText,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('"${l.rawText}"', style: const TextStyle(color: Colors.black54, fontSize: 12, fontStyle: FontStyle.italic)),
                        if (l.doubtful)
                          const Text('Tap karke check karo', style: TextStyle(color: Color(0xFFB7791F), fontSize: 12, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('${l.qty.toStringAsFixed(0)} × ${rupee.format(l.rate)}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                      Text(rupee.format(l.amount), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
        const Divider(height: 24),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(s.t('total'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          Text(rupee.format(total), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        ]),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: OutlinedButton(onPressed: doubts > 0 ? null : () => finish(BillKind.estimate), child: Text(s.t('makeEstimate')))),
            const SizedBox(width: 10),
            Expanded(child: FilledButton(onPressed: doubts > 0 ? null : () => finish(BillKind.gst), child: Text(s.t('makeGst')))),
          ]),
        ),
      ),
    );
  }
}

/// Bill preview with WhatsApp / share / print.
class BillDoneScreen extends StatelessWidget {
  final Bill bill;
  final bool fresh;
  const BillDoneScreen({super.key, required this.bill, this.fresh = false});

  Future<Uint8List> pdf(AppState s) async {
    final doc = pw.Document();
    final shop = s.shop!;
    String r(double v) => 'Rs ${NumberFormat('#,##,##0', 'en_IN').format(v)}';
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a5,
      build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(shop.name, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        if (shop.gstin.isNotEmpty) pw.Text('GSTIN: ${shop.gstin}'),
        pw.Text('Ph: +91 ${shop.phone}'),
        pw.SizedBox(height: 10),
        pw.Text('${bill.kind == BillKind.gst ? 'TAX INVOICE' : 'ESTIMATE'}  ·  ${bill.id}',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.Text('${bill.customer}  ·  ${DateFormat('d MMM yyyy').format(bill.date)}'),
        pw.SizedBox(height: 10),
        pw.TableHelper.fromTextArray(
          headers: ['Item', 'Qty', 'Rate', 'Amount'],
          data: [
            for (final l in bill.lines)
              [l.item?.name ?? l.rawText, l.qty.toStringAsFixed(0), r(l.rate), r(l.amount)]
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text('Subtotal: ${r(bill.subtotal)}'),
            if (bill.kind == BillKind.gst) pw.Text('GST: ${r(bill.gst)}'),
            pw.Text('Total: ${r(bill.total)}', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          ]),
        ),
        pw.Spacer(),
        pw.Text('Bill banaya ParchiPe se · parchipe.in', style: const pw.TextStyle(fontSize: 8)),
      ]),
    ));
    return doc.save();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final msg = 'Namaste ${bill.customer} 🙏\n${s.shop!.name} se aapka '
        '${bill.kind == BillKind.gst ? 'bill' : 'estimate'} ${bill.id}: ${rupee.format(bill.total)}.\nDhanyavaad!';
    return Scaffold(
      appBar: AppBar(title: Text(bill.id)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (fresh)
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(color: const Color(0xFFE2F4EA), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              const Icon(Icons.verified, color: Brand.green, size: 36),
              const SizedBox(width: 12),
              Expanded(child: Text(bill.kind == BillKind.gst ? 'Pakka bill ready ✓' : 'Estimate ready ✓',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
            ]),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${bill.kind == BillKind.gst ? s.t('gstBill') : s.t('estimate')} · ${bill.customer}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              Text(DateFormat('d MMM yyyy, h:mm a').format(bill.date), style: const TextStyle(color: Colors.black54)),
              const Divider(height: 24),
              for (final l in bill.lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Expanded(child: Text(l.item?.name ?? l.rawText)),
                    Text('${l.qty.toStringAsFixed(0)} × ${rupee.format(l.rate)}  ', style: const TextStyle(color: Colors.black54)),
                    Text(rupee.format(l.amount), style: const TextStyle(fontWeight: FontWeight.w600)),
                  ]),
                ),
              const Divider(height: 24),
              if (bill.kind == BillKind.gst) ...[
                _row('Subtotal', rupee.format(bill.subtotal)),
                _row('GST', rupee.format(bill.gst)),
              ],
              _row(s.t('total'), rupee.format(bill.total), bold: true),
              if (bill.status == PayStatus.credit)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Udhaar khaate mein daala gaya. Grahak WhatsApp par confirm karega.',
                      style: TextStyle(color: Brand.red, fontSize: 12)),
                ),
            ]),
          ),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async => Printing.layoutPdf(onLayout: (_) => pdf(s)),
                icon: const Icon(Icons.print_outlined),
                label: Text(s.t('print')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF25D366)),
                onPressed: () async {
                  // Share the PDF; WhatsApp appears in the share sheet.
                  final bytes = await pdf(s);
                  await Printing.sharePdf(bytes: bytes, filename: '${bill.id}.pdf', subject: msg);
                },
                icon: const Icon(Icons.send),
                label: Text(s.t('sendWhatsapp')),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _row(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(a, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.normal, fontSize: bold ? 18 : 14)),
          Text(b, style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.w600, fontSize: bold ? 20 : 14)),
        ]),
      );
}
