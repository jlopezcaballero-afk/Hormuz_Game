enum GameMode { usNavy, iranian, liberationCoalition }

enum MissileType { standard, fast, cluster, zigzag, armored }

enum ShipSize { small, medium, large }

enum GamePhase {
  menu,
  modeSelect,
  playing,
  paused,
  truceEvent,
  nearTruce,
  ceasefireBonus,
  gameOver,
}

enum PoliticalCharacter { khomeini, trump, netanyahu }

enum CharacterTrigger { random, diplomacyLow, nearTruce, truce, retaliation }

enum SoundEffect { explosion, missileLaunch, shipSink, chime, truce, bgm }
