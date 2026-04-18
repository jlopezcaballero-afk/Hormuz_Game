import 'dart:math' as math;
import 'package:flame/components.dart';
import '../models/enums.dart';
import '../models/game_config.dart';
import '../components/ship_component.dart';
import '../components/missile_component.dart';
import 'hormuz_game.dart';

/// Manages enemy missile spawn timing and ship spawning.
class WaveManager extends Component with HasGameReference<HormuzGame> {
  final _rng = math.Random();

  double _missileTimer = 3.0;
  double _shipTimer = 0.5; // first ship fast
  double _missilePauseTimer = 0;

  final List<_Delayed> _pending = [];

  @override
  void onMount() {
    super.onMount();
    _spawnOneShip(); // Spawn immediately so screen isn't empty
  }

  void pauseMissiles(double seconds) => _missilePauseTimer = seconds;

  void queueMissileWave(int count) {
    for (int i = 0; i < count; i++) {
      _pending.add(_Delayed(0.3 * i, _spawnOneMissile));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    final phase = game.phase;
    if (phase == GamePhase.truceEvent ||
        phase == GamePhase.ceasefireBonus ||
        phase == GamePhase.paused ||
        phase == GamePhase.gameOver) {
      // Ships still spawn during ceasefire bonus (5x score)
      if (phase == GamePhase.ceasefireBonus) {
        _shipTimer -= dt;
        if (_shipTimer <= 0 &&
            game.activeShips.length < GameConfig.maxShipsOnScreen) {
          _spawnOneShip();
          _shipTimer = GameConfig.shipSpawnInterval * 0.5; // faster during bonus
        }
      }
      return;
    }

    // Advance pending spawns
    for (final d in List.of(_pending)) {
      d.timer -= dt;
      if (d.timer <= 0) {
        d.action();
        _pending.remove(d);
      }
    }

    // Missile pause — ships still spawn during pause
    if (_missilePauseTimer > 0) {
      _missilePauseTimer -= dt;
    } else {
      _missileTimer -= dt;
      if (_missileTimer <= 0) {
        _spawnOneMissile();
        _missileTimer = _calcMissileInterval();
      }
    }

    _shipTimer -= dt;
    if (_shipTimer <= 0 &&
        game.activeShips.length < GameConfig.maxShipsOnScreen) {
      _spawnOneShip();
      _shipTimer = GameConfig.shipSpawnInterval;
    }
  }

  // ── Private ───────────────────────────────────────────────────────────────

  void _spawnOneMissile() {
    if (game.activeShips.isEmpty) return;
    // In Iran mode missiles don't spawn (ships are the targets)
    if (game.gameMode == GameMode.iranian) return;

    final fieldTop = game.size.y * GameConfig.hudFraction;
    final fieldBottom = game.size.y * (1 - GameConfig.controlFraction);
    final y = fieldTop + _rng.nextDouble() * (fieldBottom - fieldTop);
    final startPos = Vector2(game.size.x + 12, y);
    final target = game.activeShips[_rng.nextInt(game.activeShips.length)];

    final type = _pickMissileType();
    final missile = MissileComponent(
      startPos: startPos,
      target: target,
      type: type,
    );
    game.add(missile);
    game.activeMissiles.add(missile);
  }

  void _spawnOneShip() {
    final fieldTop = game.size.y * GameConfig.hudFraction;
    final fieldBottom = game.size.y * (1 - GameConfig.controlFraction);
    final laneH = (fieldBottom - fieldTop) / 3;
    final lane = _rng.nextInt(3);
    final y = fieldTop + lane * laneH + laneH * 0.5;

    final roll = _rng.nextDouble();
    final shipSize = roll < 0.50
        ? ShipSize.small
        : (roll < 0.85 ? ShipSize.medium : ShipSize.large);

    final ship = ShipComponent(startY: y, shipSize: shipSize);
    game.add(ship);
    game.activeShips.add(ship);
  }

  MissileType _pickMissileType() {
    final wave = game.wave;
    final roll = _rng.nextDouble();
    if (wave >= 6 && roll < 0.10) return MissileType.armored;
    if (wave >= 5 && roll < 0.20) return MissileType.cluster;
    if (wave >= 4 && roll < 0.20) return MissileType.zigzag;
    if (wave >= 3 && roll < 0.30) return MissileType.fast;
    return MissileType.standard;
  }

  double _calcMissileInterval() {
    final wave = game.wave;
    final reductions =
        (wave ~/ GameConfig.wavesPerDifficulty) * GameConfig.missileIntervalDecrement;
    return (GameConfig.baseMissileInterval - reductions).clamp(0.5, 99.0);
  }
}

class _Delayed {
  double timer;
  final void Function() action;
  _Delayed(this.timer, this.action);
}
