import 'dart:typed_data';
import '../models.dart';
import 'claude_reader.dart';
import 'sarvam_reader.dart';

/// Which AI reads parchi photos. Chosen in Aur → "Parchi padhne wala AI".
enum ParchiEngine { claude, sarvam }

class ParchiAi {
  /// Claude Haiku 5.5 by default when its key is in the build, else Sarvam.
  static ParchiEngine engine = ClaudeReader.enabled ? ParchiEngine.claude : ParchiEngine.sarvam;

  static bool isAvailable(ParchiEngine e) =>
      e == ParchiEngine.claude ? ClaudeReader.enabled : SarvamReader.enabled;

  static bool get enabled => isAvailable(engine);

  static String label(ParchiEngine e) =>
      e == ParchiEngine.claude ? 'Claude Haiku 5.5' : 'Sarvam (gemma4)';

  static Future<List<BillLine>> read(Uint8List image, List<Item> catalogue) =>
      engine == ParchiEngine.claude
          ? ClaudeReader.read(image, catalogue)
          : SarvamReader.read(image, catalogue);
}
