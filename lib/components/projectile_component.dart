import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../models/game_config.dart';
import '../components/explosion_component.dart';
import '../game/hormuz_game.dart';

/// A projectile fired from the turret toward a tap point.
/// In normal modes it destroys missiles; in Iran mode it attacks ships.
class ProjectileComponent extends PositionComponent
    with HasGameReference<HormuzGame> {
  final Vector2 _velocity;
  final bool attackShips;
  final bool isCharged; // charge shot — large, slow, destroys everything in path

  static const int _trailLength = 5;
  final List<Vector2> _trail = [];

  bool _destroyed = false;
  double _nearMissTimer = 0;

  static final _corePaint = Paint()..color = Colors.white;
  static final _glowPaint = Paint()..color = const Color(0xFFFFEE44);
  static final _chargedCorePaint = Paint()..color = Colors.white;
  static final _chargedGlowPaint = Paint()..color = const Color(0xFFFF6600);

  ProjectileComponent({
    required Vector2 startPos,
    required Vector2 direction,
    this.attackShips = false,
    this.isCharged = false,
  })  : _velocity = direction.normalized() *
            (isCharged
                ? GameConfig.chargeShotSpeed
                : GameConfig.projectileSpeed),
        super(
          position: startPos,
          size: Vector2.all(isCharged ? GameConfig.chargeShotRadius * 2 : 10),
          anchor: Anchor.center,
          priority: 10,
        );

  @override
  void update(double dt) {
    super.update(dt);
    if (_destroyed) return;

    // Trail
    _trail.add(position.clone());
    if (_trail.length > _trailLength) _trail.removeAt(0);

    position += _velocity * dt;

    // Off-screen
    if (position.x < -40 ||
        position.x > game.size.x + 40 ||
        position.y < -40 ||
        position.y > game.size.y + 40) {
      _destroy();
      return;
    }

    _checkCollisions();
  }

  void _checkCollisions() {
    if (attackShips) {
      for (final s in List.of(game.activeShips)) {
        if (!s.isMounted) continue;
        final dist = (s.position - position).length;
        if (dist < 28 + (isCharged ? GameConfig.chargeShotRadius : 0)) {
          s.takeDamage(isCharged ? 99 : 1);
          game.add(ExplosionComponent(position: position.clone()));
          _destroy();
          if (!isCharged) return;
        }
      }
    } else {
      bool hitAny = false;
      for (final m in List.of(game.activeMissiles)) {
        if (!m.isMounted) continue;
        final dist = (m.position - position).length;
        final hitRadius = isCharged ? GameConfig.chargeShotRadius + 12 : 16.0;
        if (dist < hitRadius) {
          m.destroy(scored: true);
          game.add(ExplosionComponent(position: m.position.clone()));
          if (!isCharged) {
            _destroy();
            return;
          }
          hitAny = true;
        } else if (!isCharged && dist < 20 && _nearMissTimer <= 0) {
          // Near miss
          _nearMissTimer = 1.0;
          game.spawnFloatingText('NEAR MISS!', position.clone(), Colors.orangeAccent);
        }
      }
      if (isCharged && !hitAny) {
        // charged shot keeps going
      }
    }
    if (_nearMissTimer > 0) _nearMissTimer -= 0.016;
  }

  void _destroy() {
    if (_destroyed) return;
    _destroyed = true;
    removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    if (_destroyed) return;

    final r = isCharged ? GameConfig.chargeShotRadius : 5.0;
    final core = isCharged ? _chargedCorePaint : _corePaint;
    final glow = isCharged ? _chargedGlowPaint : _glowPaint;

    // Trail
    for (int i = 0; i < _trail.length; i++) {
      final trailPos = _trail[i] - position;
      final frac = (i + 1) / _trail.length;
      canvas.drawCircle(
        Offset(trailPos.x, trailPos.y),
        r * frac * 0.7,
        Paint()..color = glow.color.withAlpha((frac * 120).toInt()),
      );
    }

    // Glow ring
    canvas.drawCircle(Offset.zero, r * 1.6,
        Paint()..color = glow.color.withAlpha(80));

    // Core
    canvas.drawCircle(Offset.zero, r, core);

    // Charged shot: pulsing ring
    if (isCharged) {
      canvas.drawCircle(
        Offset.zero,
        r * 2.0 + math.sin(DateTime.now().millisecondsSinceEpoch * 0.01) * 4,
        Paint()
          ..color = Colors.orange.withAlpha(100)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }
}
