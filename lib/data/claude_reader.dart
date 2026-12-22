import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models.dart';
import 'sarvam_reader.dart' show parchiPrompt, linesFromJson;

/// TESTING ONLY: reads a parchi photo with Claude Haiku 5.5 (Anthropic's
/// Messages API) and matches each line to the shop's items.
///
/// Dart has no official Anthropic SDK, so this is a plain HTTP call.
/// The key comes from `--dart-define-from-file=secrets.json` (ANTHROPIC_API_KEY)
/// and is compiled into this test build: never share a build made with it.
/// For real customers, this call must move to the ParchiPe backend.
class ClaudeReader {
  static const apiKey = String.fromEnvironment('ANTHROPIC_API_KEY');
  static const model = 'claude-haiku-5-5';
  static bool get enabled => apiKey.isNotEmpty;

  /// The exact shape Claude must answer in (structured outputs).
  static const _schema = {
    'type': 'object',
    'properties': {
      'lines': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'raw': {'type': 'string'},
            'code': {'type': 'string', 'description': 'item code from the list, or "" if nothing matches'},
            'qty': {'type': 'number'},
            'sure': {'type': 'boolean'},
          },
          'required': ['raw', 'code', 'qty', 'sure'],
          'additionalProperties': false,
        },
      },
    },
    'required': ['lines'],
    'additionalProperties': false,
  };

  static Future<List<BillLine>> read(Uint8List image, List<Item> catalogue) async {
    final res = await http
        .post(
          Uri.parse('https://api.anthropic.com/v1/messages'),
          headers: {
            'x-api-key': apiKey,
            'anthropic-version': '2026-10-21',
            'content-type': 'application/json',
          },
          body: jsonEncode({
            'model': model,
            'max_tokens': 4000,
            // reading a slip is a simple task: low effort keeps it fast and cheap
            'output_config': {
              'effort': 'low',
              'format': {'type': 'json_schema', 'schema': _schema},
            },
            'messages': [
              {
                'role': 'user',
                'content': [
                  {
                    'type': 'image',
                    'source': {'type': 'base64', 'media_type': _mediaType(image), 'data': base64Encode(image)},
                  },
                  {'type': 'text', 'text': parchiPrompt(catalogue)},
                ],
              }
            ],
          }),
        )
        .timeout(const Duration(seconds: 90));

    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw Exception('Claude ${res.statusCode}: ${body['error']?['message'] ?? res.body}');
    }
    if (body['stop_reason'] == 'refusal') {
      throw Exception('Claude could not read this photo');
    }
    // thinking blocks may come first: take the text block
    final text = (body['content'] as List).firstWhere((b) => b['type'] == 'text')['text'] as String;
    return linesFromJson(jsonDecode(text) as Map<String, dynamic>, catalogue);
  }

  static String _mediaType(Uint8List b) {
    if (b.length > 4 && b[0] == 0x89 && b[1] == 0x50) return 'image/png';
    if (b.length > 12 && b[8] == 0x57 && b[9] == 0x45) return 'image/webp';
    return 'image/jpeg';
  }
}
