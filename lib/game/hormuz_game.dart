import 'dart:math' as math;
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../models/enums.dart';
import '../models/game_config.dart';
import '../components/sea_background.dart';
import '../components/ship_component.dart';
import '../components/missile_component.dart';
import '../components/explosion_component.dart';
import '../components/turret_component.dart';
import '../components/hud_component.dart';
import '../components/projectile_component.dart';
import '../components/floating_text_component.dart';
import 'wave_manager.dart';
import 'event_system.dart';
import 'audio_service.dart';

class HormuzGame extends FlameGame {
  // ── Mode & config ─────────────────────────────────────────────────────────
  final GameMode gameMode;
  late final int startingLives;

  // ── ValueNotifiers for Flutter overlays ───────────────────────────────────
  final scoreNotifier = ValueNotifier<int>(0);
  final livesNotifier = ValueNotifier<int>(5);
  final waveNotifier = ValueNotifier<int>(1);
  final diplomacyNotifier = ValueNotifier<double>(0.0);
  final phaseNotifier = ValueNotifier<GamePhase>(GamePhase.playing);
  final trumpActiveNotifier = ValueNotifier<bool>(false);
  final specialCooldownNotifier = ValueNotifier<double>(0.0);
  final comboNotifier = ValueNotifier<int>(0);

  // ── Raw state ─────────────────────────────────────────────────────────────
  int _score = 0;
  int _lives = 5;
  int _wave = 1;
  double _diplomacy = 0.0;
  double _trumpMultiplierTimer = 0;
  double _specialCooldown = 0;
  double _waveScoreAccum = 0;
  double _ceasefireTimer = 0;

  // Combo
  int _comboCount = 0;
  double _comboTimer = 0;
  double _slowMoTimer = 0;

  // Rapid fire
  double _rapidFireTimer = 0;
  double _rapidFireShootTimer = 0;
  final List<double> _tapTimes = [];

  // Charge shot
  double _chargeHoldTimer = 0;
  bool _holdingCharge = false;
  double _chargeShotCooldown = 0;

  // Screen shake
  final _shakeRng = math.Random();
  double _shakeDuration = 0;
  double _shakeIntensity = 0;
  double _shakeX = 0;
  double _shakeY = 0;

  // Coalition freeze (UN Resolution)
  double _freezeTimer = 0;

  // ── Entities ──────────────────────────────────────────────────────────────
  final List<ShipComponent> activeShips = [];
  final List<MissileComponent> activeMissiles = [];
  late WaveManager waveManager;
  late EventSystem eventSystem;
  late TurretComponent turret;

  // ── Turret ────────────────────────────────────────────────────────────────
  double _turretCooldown = 0;
  double get _maxTurretCooldown => gameMode == GameMode.usNavy
      ? GameConfig.turretCooldownUSNavy
      : GameConfig.turretCooldownDefault;

  // ── Callbacks ─────────────────────────────────────────────────────────────
  void Function(int finalScore)? onGameOver;

  // ── Getters ───────────────────────────────────────────────────────────────
  int get score => _score;
  int get lives => _lives;
  int get wave => _wave;
  double get diplomacy => _diplomacy;
  int get comboCount => _comboCount;
  bool get trumpMultiplierActive => _trumpMultiplierTimer > 0;
  GamePhase get phase => phaseNotifier.value;
  bool get specialReady => _specialCooldown <= 0;
  bool get isFrozen => _freezeTimer > 0;
  double get gameSpeedFactor {
    if (_freezeTimer > 0) return 0.0;
    if (_slowMoTimer > 0) return GameConfig.comboSlowMoFactor;
    if (phase == GamePhase.truceEvent) return GameConfig.truceSlowdownFactor;
    return 1.0;
  }

  HormuzGame({required this.gameMode});

  // ═══════════════════════════════════════════════════════════════════════════
  // onLoad
  // ═══════════════════════════════════════════════════════════════════════════

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    startingLives = GameConfig.startLives[gameMode]!;
    _lives = startingLives;
    livesNotifier.value = _lives;

    // Coalition starts at 50% balance
    _diplomacy = gameMode == GameMode.liberationCoalition ? 50.0 : 0.0;
    diplomacyNotifier.value = _diplomacy;

    add(SeaBackground());
    add(HudComponent());

    turret = TurretComponent();
    turret.maxCooldown = _maxTurretCooldown;
    add(turret);

    waveManager = WaveManager();
    add(waveManager);

    eventSystem = EventSystem();
    add(eventSystem);

    AudioService.startBgm();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // update
  // ═══════════════════════════════════════════════════════════════════════════

  @override
  void update(double dt) {
    super.update(dt);

    if (phase == GamePhase.paused || phase == GamePhase.gameOver) return;

    final eff = dt * gameSpeedFactor;

    // Timers
    if (_turretCooldown > 0) {
      _turretCooldown -= eff;
      turret.cooldownRemaining = _turretCooldown.clamp(0, 99);
    }
    if (_trumpMultiplierTimer > 0) {
      _trumpMultiplierTimer -= eff;
      if (_trumpMultiplierTimer <= 0) {
        _trumpMultiplierTimer = 0;
        trumpActiveNotifier.value = false;
      }
    }
    if (_specialCooldown > 0) {
      _specialCooldown -= eff;
      specialCooldownNotifier.value = _specialCooldown.clamp(0, 999);
    }
    if (_chargeShotCooldown > 0) _chargeShotCooldown -= eff;

    // Combo timer
    if (_comboTimer > 0) {
      _comboTimer -= dt;
      if (_comboTimer <= 0) {
        _comboCount = 0;
        comboNotifier.value = 0;
      }
    }

    // Slow-mo
    if (_slowMoTimer > 0) _slowMoTimer -= dt;

    // Freeze (UN Resolution)
    if (_freezeTimer > 0) _freezeTimer -= dt;

    // Rapid fire auto-shoot
    if (_rapidFireTimer > 0) {
      _rapidFireTimer -= dt;
      turret.isRapidFire = true;
      turret.rapidFireTimer = _rapidFireTimer;
      _rapidFireShootTimer -= dt;
      if (_rapidFireShootTimer <= 0 && activeMissiles.isNotEmpty) {
        _rapidFireShootTimer = GameConfig.rapidFireInterval;
        _fireAtNearestMissile();
      }
    } else {
      turret.isRapidFire = false;
    }

    // Ceasefire countdown
    if (phase == GamePhase.ceasefireBonus) {
      _ceasefireTimer -= dt;
      if (_ceasefireTimer <= 0) {
        eventSystem.triggerNetanyahuFinalEntry();
      }
      return; // skip diplomacy drain during ceasefire
    }

    // Diplomacy drain only on missile hits (no constant drain in V2)
    // Coalition balance: check out-of-bounds
    if (gameMode == GameMode.liberationCoalition) {
      if (_diplomacy > 80.0 && phase == GamePhase.playing) {
        // Iran retaliates: missile burst
        waveManager.queueMissileWave(4);
        _diplomacy = 60.0;
        diplomacyNotifier.value = _diplomacy;
      } else if (_diplomacy < 10.0 && phase == GamePhase.playing) {
        // West retaliates: extra ships
        _spawnExtraShip();
        _diplomacy = 30.0;
        diplomacyNotifier.value = _diplomacy;
      }
    }

    // Shake update
    if (_shakeDuration > 0) {
      _shakeDuration -= dt;
      if (_shakeDuration < 0) _shakeDuration = 0;
    }

    // Wave progression
    _waveScoreAccum = _score.toDouble();
    final newWave = (_waveScoreAccum / GameConfig.scorePerWave).floor() + 1;
    if (newWave > _wave) {
      _wave = newWave;
      waveNotifier.value = _wave;
    }

    // Missile–ship collisions
    for (final missile in List.of(activeMissiles)) {
      if (!missile.isMounted) continue;
      for (final ship in List.of(activeShips)) {
        if (!ship.isMounted) continue;
        if (missile.toRect().overlaps(ship.toRect())) {
          final destroyed = missile.hit();
          if (destroyed) {
            ship.takeDamage(1);
            missile.destroy(scored: false);
            AudioService.playExplosion();
            add(ExplosionComponent(position: missile.position.clone()));
            // Diplomacy drain on hit
            _adjustDiplomacy(-GameConfig.diplomacyLostPerHit);
            triggerShake(GameConfig.shakeShipHit, GameConfig.shakeDurationShort);
          } else {
            // Armored missile survived — still damages ship
            ship.takeDamage(1);
            missile.destroy(scored: false);
            add(ExplosionComponent(position: missile.position.clone()));
            _adjustDiplomacy(-GameConfig.diplomacyLostPerHit);
            triggerShake(GameConfig.shakeShipHit, GameConfig.shakeDurationShort);
          }
          break;
        }
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // renderTree (screen shake)
  // ═══════════════════════════════════════════════════════════════════════════

  @override
  void renderTree(Canvas canvas) {
    if (_shakeDuration > 0 && _shakeIntensity > 0) {
      _shakeX = (_shakeRng.nextDouble() * 2 - 1) * _shakeIntensity;
      _shakeY = (_shakeRng.nextDouble() * 2 - 1) * _shakeIntensity;
      canvas.save();
      canvas.translate(_shakeX, _shakeY);
      super.renderTree(canvas);
      canvas.restore();
    } else {
      super.renderTree(canvas);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Input
  // ═══════════════════════════════════════════════════════════════════════════

  /// Called on pointer DOWN — starts charge timer.
  void onTouchDown(Vector2 pos) {
    if (phase != GamePhase.playing && phase != GamePhase.truceEvent) return;
    _holdingCharge = true;
    _chargeHoldTimer = 0;

    turret.tapTarget = pos.clone();

    // Track tap for rapid-fire triple-tap detection
    final now = DateTime.now().millisecondsSinceEpoch / 1000.0;
    _tapTimes.add(now);
    _tapTimes.removeWhere(
        (t) => now - t > GameConfig.rapidFireTapWindow);
    if (_tapTimes.length >= GameConfig.rapidFireTapCount) {
      _activateRapidFire();
      _tapTimes.clear();
    }
  }

  /// Called each frame while holding — updates charge progress.
  void onTouchMove(Vector2 pos) {

    turret.tapTarget = pos.clone();
    if (_holdingCharge) {
      _chargeHoldTimer += 0.016;
      turret.chargeProgress =
          (_chargeHoldTimer / GameConfig.chargeShotHoldDuration).clamp(0, 1);
    }
  }

  /// Called on pointer UP — fires if not already fired.
  void onTouchUp(Vector2 pos) {
    if (!_holdingCharge) return;
    _holdingCharge = false;
    turret.chargeProgress = 0;

    if (phase != GamePhase.playing && phase != GamePhase.truceEvent) return;

    if (_chargeHoldTimer >= GameConfig.chargeShotHoldDuration &&
        _chargeShotCooldown <= 0) {
      // Charge shot
      _fireChargeShotAt(pos);
    } else {
      // Normal tap shot
      handleTap(pos);
    }
    _chargeHoldTimer = 0;
  }

  void handleTap(Vector2 screenPos) {
    if (phase != GamePhase.playing && phase != GamePhase.truceEvent) return;
    if (_turretCooldown > 0) return;

    turret.tapTarget = screenPos.clone();

    if (gameMode == GameMode.iranian) {
      _fireAtShip(screenPos);
    } else {
      _fireProjectile(screenPos, attackShips: false, charged: false);
    }
  }

  void _fireProjectile(Vector2 toward, {required bool attackShips, bool charged = false}) {
    if (_turretCooldown > 0 && !charged) return;
    final dir = toward - turret.position;
    if (dir.length < 1) return;
    add(ProjectileComponent(
      startPos: turret.position.clone(),
      direction: dir,
      attackShips: attackShips,
      isCharged: charged,
    ));
    if (!charged) {
      _turretCooldown = _maxTurretCooldown;
      AudioService.playMissileLaunch();
    }
  }

  void _fireAtShip(Vector2 screenPos) {
    // Iran mode: find nearest ship to tap
    ShipComponent? hitShip;
    double bestDist = GameConfig.tapRadius * 2;
    for (final s in activeShips) {
      if (!s.isMounted) continue;
      final d = (s.position - screenPos).length;
      if (d < bestDist) {
        bestDist = d;
        hitShip = s;
      }
    }
    if (hitShip != null) {
      add(ProjectileComponent(
        startPos: turret.position.clone(),
        direction: hitShip.position - turret.position,
        attackShips: true,
      ));
      _turretCooldown = _maxTurretCooldown;
      AudioService.playMissileLaunch();
    } else {
      // Fire toward tap even without a target
      _fireProjectile(screenPos, attackShips: true);
    }
  }

  void _fireAtNearestMissile() {
    if (activeMissiles.isEmpty) return;
    final nearest = activeMissiles
        .where((m) => m.isMounted)
        .reduce((a, b) => (a.position - turret.position).length <
                (b.position - turret.position).length
            ? a
            : b);
    add(ProjectileComponent(
      startPos: turret.position.clone(),
      direction: nearest.position - turret.position,
      attackShips: false,
    ));
  }

  void _fireChargeShotAt(Vector2 pos) {
    if (_chargeShotCooldown > 0) return;
    _chargeShotCooldown = GameConfig.chargeShotCooldown;
    final dir = pos - turret.position;
    if (dir.length < 1) return;
    add(ProjectileComponent(
      startPos: turret.position.clone(),
      direction: dir,
      attackShips: gameMode == GameMode.iranian,
      isCharged: true,
    ));
    triggerShake(GameConfig.shakeChargeShot, GameConfig.shakeDurationMedium);
    AudioService.playMissileLaunch();
  }

  void _activateRapidFire() {
    _rapidFireTimer = GameConfig.rapidFireDuration;
    _rapidFireShootTimer = 0;
    spawnFloatingText('RAPID FIRE!', turret.position.clone(), Colors.redAccent);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Special abilities
  // ═══════════════════════════════════════════════════════════════════════════

  void activateSpecial() {
    if (!specialReady) return;

    switch (gameMode) {
      case GameMode.usNavy:
        // Patriot: auto-destroy 3 nearest missiles
        var count = 0;
        final sorted = List.of(activeMissiles)
          ..sort((a, b) => (a.position - turret.position)
              .length
              .compareTo((b.position - turret.position).length));
        for (final m in sorted) {
          if (count >= 3) break;
          m.destroy(scored: true);
          add(ExplosionComponent(position: m.position.clone()));
          count++;
        }
        _specialCooldown = GameConfig.patriotCooldown;
        spawnFloatingText('PATRIOT!', turret.position.clone(), Colors.blueAccent);

      case GameMode.iranian:
        // Silkworm Salvo: fire at 5 nearest ships
        final nearShips = List.of(activeShips)
          ..sort((a, b) => (a.position - turret.position)
              .length
              .compareTo((b.position - turret.position).length));
        for (final s in nearShips.take(5)) {
          add(ProjectileComponent(
            startPos: turret.position.clone(),
            direction: s.position - turret.position,
            attackShips: true,
          ));
        }
        _specialCooldown = GameConfig.silkwormCooldown;
        spawnFloatingText('SILKWORM SALVO!', turret.position.clone(),
            Colors.greenAccent);

      case GameMode.liberationCoalition:
        // UN Resolution: freeze all movement
        _freezeTimer = GameConfig.unResolutionFreezeDuration;
        _specialCooldown = GameConfig.unResolutionCooldown;
        spawnFloatingText('UN RESOLUTION!', turret.position.clone(),
            Colors.lightBlueAccent);
    }

    specialCooldownNotifier.value = _specialCooldown;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Game events
  // ═══════════════════════════════════════════════════════════════════════════

  void onMissileDestroyed(MissileComponent m, {required bool scored}) {
    activeMissiles.remove(m);
    if (scored) {
      _comboTimer = GameConfig.comboResetTime;
      _comboCount++;
      comboNotifier.value = _comboCount;
      _handleCombo();
      final multiplier = _scoreMultiplier;
      _addScore((GameConfig.missileScoreBonus * multiplier).round());
    }
  }

  void _handleCombo() {
    if (_comboCount == GameConfig.combo2Threshold) {
      spawnFloatingText('COMBO ×2!', turret.position.clone(), Colors.yellow);
    } else if (_comboCount == GameConfig.combo3Threshold) {
      spawnFloatingText('COMBO ×3! NICE!', turret.position.clone(),
          Colors.orange);
    } else if (_comboCount == GameConfig.combo5Threshold) {
      spawnFloatingText('INSANE! ×5!', turret.position.clone(),
          Colors.redAccent);
      _slowMoTimer = GameConfig.comboSlowMoDuration;
    }
  }

  void onShipCrossed(ShipComponent ship) {
    activeShips.remove(ship);

    if (gameMode == GameMode.iranian) {
      // Iran mode: ship crossed = enemy escaped = -life
      _lives--;
      livesNotifier.value = _lives;
      if (_lives <= 0) _triggerGameOver();
    } else {
      // Normal: ship crossed = protected = +score +diplomacy
      _addScore(ship.scoreValue);
      _adjustDiplomacy(GameConfig.diplomacyPerCrossing);

      if (_diplomacy >= 100.0 && phase == GamePhase.playing) {
        eventSystem.triggerTruceEvent();
      } else if (_diplomacy >= GameConfig.nearTruceThreshold &&
          phase == GamePhase.playing) {
        eventSystem.triggerNearTruce();
      }
    }
  }

  void onShipSunk(ShipComponent ship) {
    activeShips.remove(ship);
    add(ExplosionComponent(position: ship.position.clone(), large: true));
    AudioService.playShipSink();
    triggerShake(GameConfig.shakeShipSunk, GameConfig.shakeDurationMedium);

    if (gameMode == GameMode.iranian) {
      // Iran mode: sinking ships is the goal!
      _addScore(ship.scoreValue * 2);
      eventSystem.triggerKhomeiniCheer();
    } else {
      _lives--;
      livesNotifier.value = _lives;
      if (_lives <= 0) _triggerGameOver();
    }
  }

  // ── Truce / ceasefire ─────────────────────────────────────────────────────

  void netanyahuInterruptDiplomacy() {
    // Netanyahu interrupts: diplomacy drops to 50%, not 0
    _diplomacy = 100.0 - GameConfig.netanyahuInterruptDiplomacyDrop;
    diplomacyNotifier.value = _diplomacy;
    triggerShake(
        GameConfig.shakeNetanyahuBomb, GameConfig.shakeDurationLong);
    add(ExplosionComponent(
        position: Vector2(size.x * 0.9, size.y * 0.5), large: true));
    add(ExplosionComponent(
        position: Vector2(size.x * 0.8, size.y * 0.35), large: false));
    AudioService.playExplosion();
  }

  void startCeasefireBonus() {
    phaseNotifier.value = GamePhase.ceasefireBonus;
    _ceasefireTimer = GameConfig.ceasefireDuration;
    // Clear all missiles
    for (final m in List.of(activeMissiles)) {
      m.destroy(scored: false);
      add(ExplosionComponent(position: m.position.clone()));
    }
    AudioService.playTruce();
    spawnFloatingText(
        '☮ CEASEFIRE ACHIEVED!', Vector2(size.x / 2, size.y / 2),
        Colors.white);
  }

  void endCeasefireBonus() {
    phaseNotifier.value = GamePhase.playing;
    _diplomacy = 0.0;
    diplomacyNotifier.value = 0.0;
  }

  void setPhase(GamePhase p) {
    phaseNotifier.value = p;
    if (p == GamePhase.paused) {
      pauseEngine();
    } else if (p == GamePhase.playing) {
      resumeEngine();
    }
  }

  void activateTrumpNegotiation() {
    waveManager.pauseMissiles(GameConfig.trumpPauseDuration);
    _trumpMultiplierTimer = GameConfig.trumpPauseDuration;
    trumpActiveNotifier.value = true;
  }

  void pause() => setPhase(GamePhase.paused);
  void resume() => setPhase(GamePhase.playing);

  // ── Screen shake ──────────────────────────────────────────────────────────

  void triggerShake(double intensity, double duration) {
    _shakeIntensity = intensity;
    _shakeDuration = duration;
  }

  // ── Floating text ─────────────────────────────────────────────────────────

  void spawnFloatingText(String text, Vector2 pos, Color color) {
    add(FloatingTextComponent(position: pos, text: text, color: color));
  }

  // ── Internal helpers ──────────────────────────────────────────────────────

  double get _scoreMultiplier {
    double m = 1.0;
    if (trumpMultiplierActive) m *= GameConfig.trumpScoreMultiplier;
    if (phase == GamePhase.ceasefireBonus) m *= GameConfig.ceasefireScoreMultiplier;
    if (_comboCount >= GameConfig.combo5Threshold) {
      m *= 5;
    } else if (_comboCount >= GameConfig.combo3Threshold) {
      m *= 3;
    } else if (_comboCount >= GameConfig.combo2Threshold) {
      m *= 2;
    }
    return m;
  }

  void _addScore(int pts) {
    _score += pts;
    scoreNotifier.value = _score;
  }

  void _adjustDiplomacy(double delta) {
    _diplomacy = (_diplomacy + delta).clamp(0.0, 100.0);
    diplomacyNotifier.value = _diplomacy;
  }

  void _spawnExtraShip() {
    // Triggered in coalition mode when balance too low
    waveManager.queueMissileWave(2);
  }

  void _triggerGameOver() {
    phaseNotifier.value = GamePhase.gameOver;
    AudioService.stopBgm();
    onGameOver?.call(_score);
  }

  @override
  Color backgroundColor() => const Color(0xFF0D3B6E);
}
