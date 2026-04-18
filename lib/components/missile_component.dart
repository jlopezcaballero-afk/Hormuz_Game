import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../models/enums.dart';
import '../models/game_config.dart';
import 'ship_component.dart';
import '../game/hormuz_game.dart';

/// An incoming missile that tracks a target ship.
class MissileComponent extends PositionComponent
    with HasGameReference<HormuzGame> {
  final MissileType type;
  ShipComponent? target;
  late Vector2 _dir;
  late double _speed;
  bool _destroyed = false;
  int _hitsRemaining = 1;
  bool _cracked = false;

  // Zigzag oscillation
  double _zigzagTimer = 0;

  double _trailTimer = 0;
  static final _bodyPaint = Paint();
  static final _flamePaint = Paint()..color = const Color(0xFFFF6600);
  static final _fastBodyPaint = Paint()..color = const Color(0xFFFF8C00);
  static final _clusterBodyPaint = Paint()..color = const Color(0xFFCC0066);
  static final _armoredBodyPaint = Paint()..color = const Color(0xFF607D8B);
  static final _crackPaint = Paint()
    ..color = const Color(0xFFFFFFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;

  MissileComponent({
    required Vector2 startPos,
    required this.target,
    required this.type,
  }) : super(
          position: startPos,
          size: Vector2(
              type == MissileType.fast ? 14 : (type == MissileType.armored ? 22 : 18),
              type == MissileType.fast ? 6 : (type == MissileType.armored ? 10 : 8)),
          anchor: Anchor.center,
        ) {
    if (type == MissileType.armored) {
      _hitsRemaining = 2;
    }
  }

  @override
  void onLoad() {
    _speed = type == MissileType.fast
        ? GameConfig.missileSpeedFast
        : GameConfig.missileSpeedStandard;
    _dir = Vector2(-1, 0); // must init before _updateDirection reads it
    _updateDirection();
  }

  bool hit() {
    if (_hitsRemaining > 1) {
      _hitsRemaining--;
      _cracked = true;
      return false; // not destroyed yet
    }
    return true; // destroyed
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_destroyed) return;

    // Weak homing
    if (target != null && target!.isMounted) {
      _updateDirection();
    }

    // Zigzag: sine-wave perpendicular offset
    if (type == MissileType.zigzag) {
      _zigzagTimer += dt;
      final perp = Vector2(-_dir.y, _dir.x);
      position += perp * math.sin(_zigzagTimer * 5.0) * 60 * dt;
    }

    position += _dir * _speed * dt;

    if (position.x < -30) {
      _destroy(scored: false);
    }
  }

  void destroy({bool scored = true}) => _destroy(scored: scored);

  void _destroy({required bool scored}) {
    if (_destroyed) return;
    _destroyed = true;
    game.onMissileDestroyed(this, scored: scored);
    removeFromParent();
  }

  void _updateDirection() {
    if (target == null || !target!.isMounted) {
      _dir = Vector2(-1, 0);
      return;
    }
    final toTarget = target!.position - position;
    if (toTarget.length > 0.1) {
      final direct = toTarget.normalized();
      _dir = (_dir * 0.92 + direct * 0.08).normalized();
    }
  }

  @override
  void render(Canvas canvas) {
    if (_destroyed) return;

    final w = size.x;
    final h = size.y;

    final angle = math.atan2(_dir.y, _dir.x);
    canvas.save();
    canvas.rotate(angle);

    // Body color by type
    switch (type) {
      case MissileType.standard:
        _bodyPaint.color = const Color(0xFFCC0000);
      case MissileType.fast:
        _bodyPaint.color = _fastBodyPaint.color;
      case MissileType.cluster:
        _bodyPaint.color = _clusterBodyPaint.color;
      case MissileType.zigzag:
        _bodyPaint.color = const Color(0xFF9C27B0); // purple
      case MissileType.armored:
        _bodyPaint.color = _armoredBodyPaint.color;
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w, height: h),
          Radius.circular(h / 2)),
      _bodyPaint,
    );

    // Nose cone
    final nosePath = Path()
      ..moveTo(w * 0.5, 0)
      ..lineTo(w * 0.5 + h * 1.5, 0)
      ..lineTo(w * 0.5, -h * 0.5)
      ..close();
    canvas.drawPath(nosePath, _bodyPaint);

    // Armored crack overlay
    if (_cracked) {
      canvas.drawLine(
          Offset(-w * 0.1, -h * 0.4), Offset(w * 0.2, h * 0.4), _crackPaint);
      canvas.drawLine(
          Offset(w * 0.1, -h * 0.4), Offset(-w * 0.1, h * 0.4), _crackPaint);
    }

    // Flame trail
    _trailTimer += 0.016;
    final flameLen = h * 2.0 + math.sin(_trailTimer * 20) * h * 0.5;
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(-w * 0.4, 0), width: flameLen, height: h * 0.7),
      _flamePaint,
    );

    canvas.restore();
  }
}
