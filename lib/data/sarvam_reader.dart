import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models.dart';

/// TESTING ONLY: reads a parchi photo with Sarvam's vision model (gemma4)
/// and matches each line to the shop's own items.
///
/// The key comes from `--dart-define-from-file=secrets.json` at build time.
/// It is compiled into this test build, so never share a build made with it.
/// For real customers, this call must move to the ParchiPe backend.
class SarvamReader {
  static const apiKey = String.fromEnvironment('SARVAM_API_KEY');
  static bool get enabled => apiKey.isNotEmpty;

  static Future<List<BillLine>> read(Uint8List image, List<Item> catalogue) async {
    final prompt = parchiPrompt(catalogue);

    final res = await http
        .post(
          Uri.parse('https://api.sarvam.ai/v2/chat/completions'),
          headers: {'api-subscription-key': apiKey, 'Content-Type': 'application/json'},
          body: jsonEncode({
            'model': 'gemma4',
            'messages': [
              {
                'role': 'user',
                'content': [
                  {'type': 'text', 'text': prompt},
                  {
                    'type': 'image_url',
                    'image_url': {'url': 'data:image/jpeg;base64,${base64Encode(image)}'}
                  },
                ],
              }
            ],
            'response_format': {'type': 'json_object'},
            'temperature': 0.1,
            'max_tokens': 1500,
          }),
        )
        .timeout(const Duration(seconds: 60));

    if (res.statusCode != 200) {
      throw Exception('Sarvam ${res.statusCode}: ${res.body}');
    }
    final content = jsonDecode(utf8.decode(res.bodyBytes))['choices'][0]['message']['content'] as String;
    final json = jsonDecode(content.substring(content.indexOf('{'), content.lastIndexOf('}') + 1));
    return linesFromJson(json, catalogue);
  }
}

/// Best item for some written text in any language, or null if nothing fits.
Item? guessItem(String text, List<Item> catalogue) {
  Item? best;
  var bestScore = 49; // needs at least a whole alias inside the text
  for (final i in catalogue) {
    final s = i.matchScore(text);
    if (s > bestScore) {
      best = i;
      bestScore = s;
    }
  }
  return best;
}

/// The instructions every AI reader gets: the shop's items with all their names.
String parchiPrompt(List<Item> catalogue) {
  final items = catalogue
      .map((i) => '${i.code} | ${i.brand} ${i.name} | ${i.unit} | ${i.aliases.join(', ')}')
      .join('\n');
  return '''
You read handwritten or printed shop order slips ("parchi") from Indian sanitary,
hardware and plumbing shops anywhere in India. The slip may be in Hinglish, English,
Hindi, Marathi, Gujarati, Tamil, Kannada, Telugu, Bengali or a mix, with local
words, short forms and spelling mistakes.

The shop's item list (code | name | unit | other names people use, in many languages):
$items

Match each written line to the item it most likely means, even when it is written
in another language, a local word, or misspelt. Use the "other names" to help.

Skip lines that are not items: customer name, date, phone number, totals or signatures.

For every item line written on the slip, return:
- "raw": the line exactly as written (transliterate to Latin letters if needed)
- "code": the matching item code from the list, or null if nothing matches
- "qty": the quantity as a number (1 if not written)
- "sure": true only if you are confident about BOTH the item and the quantity

Reply with JSON only: {"lines":[{"raw":"...","code":"...","qty":1,"sure":true}]}''';
}

/// Turns the AI's {"lines":[...]} answer into bill lines; unsure or unmatched → yellow.
List<BillLine> linesFromJson(Map<String, dynamic> json, List<Item> catalogue) {
  final byCode = {for (final i in catalogue) i.code.toUpperCase(): i};
  return [
    for (final l in (json['lines'] as List))
      () {
        final raw = l['raw']?.toString() ?? '';
        // the AI's pick first; if it found none, guess from the names list
        final item = byCode[(l['code'] ?? '').toString().toUpperCase()] ?? guessItem(raw, catalogue);
        return BillLine(
          rawText: raw,
          item: item,
          qty: (l['qty'] as num?)?.toDouble() ?? 1,
          rate: item?.rate ?? 0,
          doubtful: l['sure'] != true || item == null,
        );
      }()
  ];
}
