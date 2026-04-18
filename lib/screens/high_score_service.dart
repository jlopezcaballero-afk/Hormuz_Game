import 'package:hive_flutter/hive_flutter.dart';
import '../models/enums.dart';

/// Simple Hive-backed high score storage. No code generation needed — stores
/// plain maps so build_runner is not required.
class HighScoreService {
  static const _boxName = 'high_scores';
  static const _maxEntries = 5;

  static Future<void> init() async {
    await Hive.openBox<Map>(_boxName);
  }

  static Future<void> save(int score, GameMode mode) async {
    final box = Hive.box<Map>(_boxName);
    box.add({
      'score': score,
      'mode': mode.name,
      'date': DateTime.now().toIso8601String(),
    });
    // Keep only top 5
    final all = _loadAll();
    all.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));
    await box.clear();
    for (final entry in all.take(_maxEntries)) {
      box.add(entry);
    }
  }

  static List<Map<dynamic, dynamic>> loadTop5() {
    final all = _loadAll();
    all.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));
    return all.take(_maxEntries).toList();
  }

  static List<Map<dynamic, dynamic>> _loadAll() {
    if (!Hive.isBoxOpen(_boxName)) return [];
    final box = Hive.box<Map>(_boxName);
    return box.values.map((e) => Map<dynamic, dynamic>.from(e)).toList();
  }
}
