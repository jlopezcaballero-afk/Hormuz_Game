import 'enums.dart';
import 'game_config.dart';

/// Immutable snapshot of UI-visible game state. Lives in Riverpod.
class GameState {
  final int score;
  final int lives;
  final int wave;
  final double diplomacy; // 0..100
  final GamePhase phase;
  final GameMode mode;
  final double trumpMultiplierTimer; // >0 means 2x score active
  final double specialCooldownRemaining;
  final int shipsCrossed;
  final int missilesDestroyed;

  const GameState({
    this.score = 0,
    this.lives = 5,
    this.wave = 1,
    this.diplomacy = 0.0,
    this.phase = GamePhase.menu,
    this.mode = GameMode.usNavy,
    this.trumpMultiplierTimer = 0,
    this.specialCooldownRemaining = 0,
    this.shipsCrossed = 0,
    this.missilesDestroyed = 0,
  });

  bool get trumpMultiplierActive => trumpMultiplierTimer > 0;

  GameState copyWith({
    int? score,
    int? lives,
    int? wave,
    double? diplomacy,
    GamePhase? phase,
    GameMode? mode,
    double? trumpMultiplierTimer,
    double? specialCooldownRemaining,
    int? shipsCrossed,
    int? missilesDestroyed,
  }) {
    return GameState(
      score: score ?? this.score,
      lives: lives ?? this.lives,
      wave: wave ?? this.wave,
      diplomacy: diplomacy ?? this.diplomacy,
      phase: phase ?? this.phase,
      mode: mode ?? this.mode,
      trumpMultiplierTimer: trumpMultiplierTimer ?? this.trumpMultiplierTimer,
      specialCooldownRemaining:
          specialCooldownRemaining ?? this.specialCooldownRemaining,
      shipsCrossed: shipsCrossed ?? this.shipsCrossed,
      missilesDestroyed: missilesDestroyed ?? this.missilesDestroyed,
    );
  }

  static GameState initial(GameMode mode) {
    return GameState(
      score: 0,
      lives: GameConfig.startLives[mode]!,
      wave: 1,
      diplomacy: 0.0,
      phase: GamePhase.playing,
      mode: mode,
    );
  }
}
