// Live check of the Claude parchi reader. Costs a fraction of a rupee per run.
// Run:  flutter test test/claude_live_test.dart --dart-define-from-file=secrets.json
//       --dart-define=PARCHI_IMAGE=<path to a parchi photo>
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:parchipe/data/claude_reader.dart';
import 'package:parchipe/models.dart';

const imagePath = String.fromEnvironment('PARCHI_IMAGE');

void main() {
  test('Claude Haiku 5.5 reads a parchi photo', () async {
    final json = jsonDecode(File('assets/catalog.json').readAsStringSync());
    var n = 0;
    final items = [for (final j in json['items'] as List) Item.fromJson('${++n}', j)];
    final lines = await ClaudeReader.read(File(imagePath).readAsBytesSync(), items);
    for (final l in lines) {
      // ignore: avoid_print
      print('${l.doubtful ? "YELLOW" : "ok    "} | ${l.rawText} -> ${l.item?.code ?? "-"} ${l.item?.name ?? ""} x ${l.qty}');
    }
    expect(lines, isNotEmpty);
  }, skip: !ClaudeReader.enabled || imagePath.isEmpty ? 'needs ANTHROPIC_API_KEY and PARCHI_IMAGE' : false,
      timeout: const Timeout(Duration(minutes: 2)));
}
