import 'enums.dart';

/// Central constants for the entire game.
class GameConfig {
  GameConfig._();

  // ── Layout fractions (portrait) ──────────────────────────────────────────
  static const double hudFraction = 0.20;
  static const double gameFraction = 0.60;
  static const double controlFraction = 0.20;

  // ── Ships ────────────────────────────────────────────────────────────────
  static const int maxShipsOnScreen = 4;
  static const double shipSpawnInterval = 4.0;

  static const Map<ShipSize, double> shipSpeed = {
    ShipSize.small: 65.0,
    ShipSize.medium: 42.0,
    ShipSize.large: 26.0,
  };
  static const Map<ShipSize, int> shipHealth = {
    ShipSize.small: 2,
    ShipSize.medium: 3,
    ShipSize.large: 4,
  };
  static const Map<ShipSize, int> shipScore = {
    ShipSize.small: 100,
    ShipSize.medium: 200,
    ShipSize.large: 400,
  };
  static const Map<ShipSize, double> shipWidth = {
    ShipSize.small: 80.0,
    ShipSize.medium: 110.0,
    ShipSize.large: 150.0,
  };
  static const Map<ShipSize, double> shipHeight = {
    ShipSize.small: 26.0,
    ShipSize.medium: 36.0,
    ShipSize.large: 46.0,
  };

  // ── Missiles ─────────────────────────────────────────────────────────────
  static const double baseMissileInterval = 3.0;
  static const double missileIntervalDecrement = 0.3;
  static const int wavesPerDifficulty = 3;
  static const double missileSpeedStandard = 120.0;
  static const double missileSpeedFast = 210.0;
  static const double clusterChildSpeed = 140.0;
  static const int clusterChildCount = 3;
  static const double tapRadius = 44.0;
  static const int missileScoreBonus = 50;

  // ── Turret ───────────────────────────────────────────────────────────────
  static const double turretCooldownDefault = 0.5;
  static const double turretCooldownUSNavy = 0.3;

  // ── Projectile ────────────────────────────────────────────────────────────
  static const double projectileSpeed = 600.0;
  static const double chargeShotHoldDuration = 0.8;
  static const double chargeShotCooldown = 15.0;
  static const double chargeShotRadius = 12.0;
  static const double chargeShotSpeed = 300.0;

  // ── Rapid fire ────────────────────────────────────────────────────────────
  static const double rapidFireDuration = 3.0;
  static const double rapidFireInterval = 0.1;
  static const int rapidFireTapCount = 3;
  static const double rapidFireTapWindow = 0.5;

  // ── Combo ─────────────────────────────────────────────────────────────────
  static const double comboResetTime = 2.0;
  static const int combo2Threshold = 3;
  static const int combo3Threshold = 5;
  static const int combo5Threshold = 8;
  static const double comboSlowMoDuration = 1.0;
  static const double comboSlowMoFactor = 0.7;

  // ── Diplomacy bar ────────────────────────────────────────────────────────
  static const double diplomacyDrainPerSecond = 0.0; // drain now handled by hits
  static const double diplomacyPerCrossing = 15.0;  // was 10
  static const double diplomacyLostPerHit = 5.0;    // new: missile hits ship
  static const double diplomacyLowThreshold = 20.0;
  static const double nearTruceThreshold = 80.0;

  // ── Lives by mode ────────────────────────────────────────────────────────
  static const Map<GameMode, int> startLives = {
    GameMode.usNavy: 5,
    GameMode.iranian: 3,
    GameMode.liberationCoalition: 4,
  };

  // ── Political character timers ────────────────────────────────────────────
  static const double khomeiniMinInterval = 45.0;
  static const double khomeiniMaxInterval = 90.0;
  static const double trumpMinInterval = 60.0;
  static const double trumpMaxInterval = 120.0;
  static const double trumpUSNavyMinInterval = 40.0;
  static const double trumpUSNavyMaxInterval = 80.0;
  static const double characterPopupDuration = 3.5;
  static const double characterSlideSeconds = 0.45;

  // ── Truce ─────────────────────────────────────────────────────────────────
  static const double truceSlowdownFactor = 0.5;
  static const double truceNetanyahuDelay = 2.0;
  static const int maxNetanyahuInterrupts = 3;
  static const double netanyahuInterruptDiplomacyDrop = 50.0; // drops to 50% (not 0)
  static const double ceasefireDuration = 30.0;
  static const double ceasefireScoreMultiplier = 5.0;
  static const double nearTruceMissilePause = 3.0; // seconds missiles paused during crossing

  // ── Missile waves from characters ─────────────────────────────────────────
  static const int khomeiniMissileMin = 5;
  static const int khomeiniMissileMax = 8;
  static const int khomeiniRetaliationMin = 10;
  static const int khomeiniRetaliationMax = 15;

  // ── Trump negotiation ─────────────────────────────────────────────────────
  static const double trumpPauseDuration = 10.0;
  static const double trumpScoreMultiplier = 2.0;

  // ── Special ability cooldowns ─────────────────────────────────────────────
  static const double patriotCooldown = 30.0;
  static const double silkwormCooldown = 25.0;
  static const double coalitionStrikeCooldown = 60.0;
  static const double unResolutionCooldown = 120.0;
  static const double unResolutionFreezeDuration = 5.0;

  // ── Wave progression ──────────────────────────────────────────────────────
  static const int scorePerWave = 1000;

  // ── Screen shake ─────────────────────────────────────────────────────────
  static const double shakeShipHit = 3.0;
  static const double shakeShipSunk = 8.0;
  static const double shakeNetanyahuBomb = 15.0;
  static const double shakeChargeShot = 5.0;
  static const double shakeDurationShort = 0.2;
  static const double shakeDurationMedium = 0.4;
  static const double shakeDurationLong = 0.6;

  // ── Satirical score titles ─────────────────────────────────────────────────
  static String scoreTitleFor(int score) {
    if (score > 10000) return 'Master of Chaos';
    if (score > 6000) return 'Warhawk';
    if (score > 3000) return 'Oil Baron';
    if (score > 1500) return 'Pentagon Strategist';
    if (score > 500) return 'CIA Analyst';
    return 'UN Intern';
  }
}
