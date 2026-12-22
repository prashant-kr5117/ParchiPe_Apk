import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:parchipe/data/sarvam_reader.dart';
import 'package:parchipe/models.dart';

void main() {
  final json = jsonDecode(File('assets/catalog.json').readAsStringSync());
  var n = 0;
  final items = [for (final j in json['items'] as List) Item.fromJson('${++n}', j)];

  test('catalogue has 30 items, each named in all 9 languages', () {
    expect(items.length, 30);
    expect(items.map((i) => i.code).toSet().length, 30, reason: 'codes must be unique');
    for (final j in json['items'] as List) {
      expect((j['names'] as Map).keys.toSet(),
          {'hinglish', 'en', 'hi', 'mr', 'gu', 'ta', 'kn', 'te', 'bn'}, reason: j['code']);
    }
  });

  test('guesses items written in different languages and spellings', () {
    final cases = {
      'टोंटी 6': 'BC-204', // Hindi
      'kohni 20 nos': 'PE-12', // Hinglish
      'નળ - 2': 'BC-204', // Gujarati
      'நிப்பிள் 10': 'GN-NP12', // Tamil
      'ಸಿಂಕ್ 1': 'GN-KS01', // Kannada
      'పైపు': null, // too vague alone? still must not crash
      'জলের ট্যাঙ্ক 1': 'SX-WT500', // Bengali
      'पाण्याची टाकी': 'SX-WT500', // Marathi
      'piller cock 2': 'JQ-PC01', // misspelt English
      'jet spray': 'GN-HF01',
      'solution 3': 'GN-SC100',
    };
    cases.forEach((text, code) {
      final got = guessItem(text, items)?.code;
      if (code != null) expect(got, code, reason: text);
    });
  });
}
