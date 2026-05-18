import 'dart:convert';
import 'dart:io';

class ProgressSaver {
  static final File _saveFile = File('./arrow_maze_save.json');

  static Future<void> saveProgress({
    required int unlockedLevel,
    required int totalCoins,
    required int bestScore,
  }) async {
    try {
      final data = {
        'unlockedLevel': unlockedLevel,
        'totalCoins': totalCoins,
        'bestScore': bestScore,
      };
      await _saveFile.writeAsString(jsonEncode(data));
    } catch (_) {
      // Fail-safe for web or permission-constrained environments
    }
  }

  static Future<Map<String, int>> loadProgress() async {
    try {
      if (await _saveFile.exists()) {
        final content = await _saveFile.readAsString();
        final data = jsonDecode(content) as Map<String, dynamic>;
        return {
          'unlockedLevel': (data['unlockedLevel'] as num?)?.toInt() ?? 1,
          'totalCoins': (data['totalCoins'] as num?)?.toInt() ?? 0,
          'bestScore': (data['bestScore'] as num?)?.toInt() ?? 0,
        };
      }
    } catch (_) {
      // Fallback to defaults
    }
    return {
      'unlockedLevel': 1,
      'totalCoins': 0,
      'bestScore': 0,
    };
  }
}
