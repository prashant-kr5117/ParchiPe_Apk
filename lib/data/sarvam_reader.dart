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
    final items = catalogue
        .map((i) => '${i.code} | ${i.brand} ${i.name} | ${i.unit}')
        .join('\n');
    final prompt = '''
You read handwritten or printed shop order slips ("parchi") from Indian sanitary,
hardware and plumbing shops. The slip may be in Hindi, Gujarati, Marathi, Tamil,
English or a mix, with short forms.

The shop's item list (code | name | unit):
$items

For every line written on the slip, return:
- "raw": the line exactly as written (transliterate to Latin letters if needed)
- "code": the matching item code from the list, or null if nothing matches
- "qty": the quantity as a number (1 if not written)
- "sure": true only if you are confident about BOTH the item and the quantity

Reply with JSON only: {"lines":[{"raw":"...","code":"...","qty":1,"sure":true}]}''';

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
    final byCode = {for (final i in catalogue) i.code.toUpperCase(): i};
    return [
      for (final l in (json['lines'] as List))
        () {
          final item = byCode[(l['code'] ?? '').toString().toUpperCase()];
          return BillLine(
            rawText: l['raw']?.toString() ?? '',
            item: item,
            qty: double.tryParse('${l['qty']}') ?? 1, // model may send 6 or "6"
            rate: item?.rate ?? 0,
            // yellow if the model is unsure OR nothing matched
            doubtful: l['sure'] != true || item == null,
          );
        }()
    ];
  }
}
