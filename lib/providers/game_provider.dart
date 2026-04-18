import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/enums.dart';

/// Selected game mode persists across a session (used by GameScreen).
final gameModeProvider = StateProvider<GameMode>((ref) => GameMode.usNavy);
