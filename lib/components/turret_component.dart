import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../models/enums.dart';
import '../models/game_config.dart';
import '../game/hormuz_game.dart';

/// Player's defense turret. Fires projectiles toward tap position.
class TurretComponent extends PositionComponent
    with HasGameReference<HormuzGame> {
  Vector2? tapTarget;
  double cooldownRemaining = 0;
  double maxCooldown = GameConfig.turretCooldownDefault;

  // Charge shot visual
  double chargeProgress = 0.0; // 0..1
  bool isRapidFire = false;
  double rapidFireTimer = 0.0;

  static final _basePaint = Paint()..color = const Color(0xFF2E4057);
  static final _baseRimPaint = Paint()
    ..color = const Color(0xFF4A6078)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
  static final _barrelPaint = Paint()..color = const Color(0xFF4A6078);
  static final _targetLinePaint = Paint()
    ..color = const Color(0x66FF4444)
    ..strokeWidth = 1.2
    ..style = PaintingStyle.stroke;
  static final _cdArcPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;
  static final _rapidGlowPaint = Paint()..color = const Color(0x88FF2222);
  static final _iranBasePaint = Paint()..color = const Color(0xFF1B5E20);
  static final _iranBarrelPaint = Paint()..color = const Color(0xFF388E3C);
  static final _chargeRingPaint = Paint()
    ..color = const Color(0xFFFF6600)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;

  TurretComponent()
      : super(
          size: Vector2(44, 44),
          anchor: Anchor.center,
        );

  @override
  void update(double dt) {
    super.update(dt);
    if (cooldownRemaining > 0) cooldownRemaining -= dt;
    if (rapidFireTimer > 0) rapidFireTimer -= dt;

    // Position depends on mode
    final isIran = game.gameMode == GameMode.iranian;
    position = Vector2(
      isIran ? game.size.x * 0.9 : game.size.x * 0.5,
      game.size.y * (1 - GameConfig.controlFraction) - 10,
    );
  }

  @override
  void render(Canvas canvas) {
    final isIran = game.gameMode == GameMode.iranian;
    final basePaint = isIran ? _iranBasePaint : _basePaint;
    final barrelPaint = isIran ? _iranBarrelPaint : _barrelPaint;

    // Targeting line (dashed-like via short segments)
    if (tapTarget != null) {
      final localTarget = tapTarget! - position;
      _drawDashedLine(canvas, Offset.zero,
          Offset(localTarget.x, localTarget.y), _targetLinePaint);
    }

    // Barrel aimed at target
    final angle = tapTarget != null
        ? math.atan2(tapTarget!.y - position.y, tapTarget!.x - position.x)
        : -math.pi / 2;

    // Draw barrel (rectangle rotating from center)
    canvas.save();
    canvas.rotate(angle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, -4, 26, 8),
        const Radius.circular(3),
      ),
      barrelPaint,
    );
    canvas.restore();

    // Rapid fire glow
    if (rapidFireTimer > 0) {
      canvas.drawCircle(Offset.zero, 24, _rapidGlowPaint);
    }

    // Base circle
    canvas.drawCircle(Offset.zero, 18, basePaint);
    canvas.drawCircle(Offset.zero, 18, _baseRimPaint);

    // Inner ring
    canvas.drawCircle(
        Offset.zero, 10, Paint()..color = const Color(0xFF3D566E));

    // Charge shot expanding ring
    if (chargeProgress > 0) {
      _chargeRingPaint.color = Color.lerp(
              Colors.yellow, Colors.orange, chargeProgress)!
          .withAlpha(180);
      canvas.drawCircle(
          Offset.zero, 20 + chargeProgress * 30, _chargeRingPaint);
    }

    // Cooldown arc
    if (cooldownRemaining > 0) {
      final frac = cooldownRemaining / maxCooldown;
      _cdArcPaint.color = (isIran ? Colors.green : Colors.orange)
          .withAlpha(180);
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: 22),
        -math.pi / 2,
        -math.pi * 2 * frac,
        false,
        _cdArcPaint,
      );
    }
  }

  void _drawDashedLine(
      Canvas canvas, Offset start, Offset end, Paint paint) {
    const dashLen = 6.0;
    const gapLen = 4.0;
    final dir = (end - start);
    final totalLen = dir.distance;
    if (totalLen < 1) return;
    final norm = dir / totalLen;
    double traveled = 0;
    bool drawing = true;
    while (traveled < totalLen) {
      final segLen =
          math.min(drawing ? dashLen : gapLen, totalLen - traveled);
      if (drawing) {
        canvas.drawLine(
          start + norm * traveled,
          start + norm * (traveled + segLen),
          paint,
        );
      }
      traveled += segLen;
      drawing = !drawing;
    }
  }
}
