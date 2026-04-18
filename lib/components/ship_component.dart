import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../models/enums.dart';
import '../models/game_config.dart';
import '../game/hormuz_game.dart';

/// A cargo ship crossing the strait from left to right.
class ShipComponent extends PositionComponent
    with HasGameReference<HormuzGame> {
  final ShipSize shipSize;
  late int health;
  late int maxHealth;
  late double speed;
  late int scoreValue;
  bool _sinking = false;
  double _sinkTimer = 0;
  bool get isSinking => _sinking;

  static const _colors = {
    ShipSize.small: Color(0xFF707B7C),
    ShipSize.medium: Color(0xFF7B241C),
    ShipSize.large: Color(0xFF1A3A5C),
  };
  static final _hullPaint = Paint();
  static final _hpBgPaint = Paint()..color = const Color(0xAA000000);
  static final _hpGreenPaint = Paint()..color = Colors.green;
  static final _hpRedPaint = Paint()..color = Colors.red;
  static final _chimneyPaint = Paint()..color = const Color(0xFF2C3E50);
  static final _smokePaint = Paint()..color = const Color(0x88AAAAAA);

  ShipComponent({required double startY, required this.shipSize})
      : super(
          position: Vector2(
            -(GameConfig.shipWidth[shipSize]! + 10),
            startY,
          ),
          size: Vector2(
            GameConfig.shipWidth[shipSize]!,
            GameConfig.shipHeight[shipSize]!,
          ),
          anchor: Anchor.center,
        );

  @override
  void onLoad() {
    health = GameConfig.shipHealth[shipSize]!;
    maxHealth = health;
    speed = GameConfig.shipSpeed[shipSize]!;
    scoreValue = GameConfig.shipScore[shipSize]!;
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (_sinking) {
      _sinkTimer -= dt;
      if (_sinkTimer <= 0) removeFromParent();
      return;
    }

    position.x += speed * dt * game.gameSpeedFactor;

    // Reached the right side — ship crossed successfully
    if (position.x > game.size.x + size.x) {
      game.onShipCrossed(this);
      removeFromParent();
    }
  }

  void takeDamage(int dmg) {
    health = (health - dmg).clamp(0, maxHealth);
    if (health <= 0) _startSinking();
  }

  void _startSinking() {
    _sinking = true;
    _sinkTimer = 0.8;
    game.onShipSunk(this);
  }

  @override
  void render(Canvas canvas) {
    if (_sinking) {
      // Flicker effect
      if ((_sinkTimer * 10).toInt().isOdd) return;
    }

    final w = size.x;
    final h = size.y;
    final color = _colors[shipSize]!;

    // Hull
    _hullPaint.color = color;
    final hull = Path()
      ..moveTo(0, h * 0.3)
      ..lineTo(w * 0.1, 0)
      ..lineTo(w, 0)
      ..lineTo(w * 0.95, h)
      ..lineTo(w * 0.05, h)
      ..close();
    canvas.drawPath(hull, _hullPaint);

    // Superstructure (bridge)
    _hullPaint.color = color.withAlpha(200);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.55, -h * 0.6, w * 0.25, h * 0.6),
      _hullPaint,
    );

    // Chimney
    canvas.drawRect(
      Rect.fromLTWH(w * 0.63, -h * 0.9, w * 0.07, h * 0.35),
      _chimneyPaint,
    );

    // Smoke puff
    canvas.drawCircle(
        Offset(w * 0.665, -h * 0.95), w * 0.035, _smokePaint);

    // Health bar (above ship)
    const barH = 4.0;
    final barW = w * 0.9;
    final barX = w * 0.05;
    final barY = -h * 0.3 - barH - 4;
    canvas.drawRect(Rect.fromLTWH(barX, barY, barW, barH), _hpBgPaint);
    final frac = health / maxHealth;
    final barColor = frac > 0.5 ? _hpGreenPaint : _hpRedPaint;
    canvas.drawRect(
        Rect.fromLTWH(barX, barY, barW * frac, barH), barColor);
  }
}
