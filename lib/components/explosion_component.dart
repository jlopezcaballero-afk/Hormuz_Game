import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// Simple expanding-ring explosion. Self-removes when animation ends.
class ExplosionComponent extends PositionComponent {
  final bool large;
  double _t = 0; // 0..1 progress
  static const _duration = 0.5;
  final _rng = math.Random();
  late final List<_Particle> _particles;

  ExplosionComponent({required Vector2 position, this.large = false})
      : super(position: position, anchor: Anchor.center);

  @override
  void onLoad() {
    final count = large ? 14 : 8;
    final radius = large ? 50.0 : 28.0;
    _particles = List.generate(count, (_) {
      final angle = _rng.nextDouble() * math.pi * 2;
      final dist = radius * (0.5 + _rng.nextDouble() * 0.5);
      return _Particle(
        offset: Offset(math.cos(angle) * dist, math.sin(angle) * dist),
        size: (large ? 10.0 : 6.0) * (0.6 + _rng.nextDouble() * 0.8),
        color: _randomFireColor(_rng),
      );
    });
  }

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt / _duration;
    if (_t >= 1.0) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final opacity = (1.0 - _t).clamp(0.0, 1.0);
    final scale = 0.4 + _t * 1.2;

    // Outer ring
    canvas.drawCircle(
      Offset.zero,
      (large ? 55 : 32) * scale,
      Paint()
        ..color = Colors.orangeAccent.withAlpha((opacity * 180).toInt())
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Inner fill
    canvas.drawCircle(
      Offset.zero,
      (large ? 30 : 16) * scale,
      Paint()
        ..color = Colors.yellow.withAlpha((opacity * 140).toInt()),
    );

    // Particles
    for (final p in _particles) {
      final pos = p.offset * scale;
      canvas.drawCircle(
        pos,
        p.size * (1 - _t * 0.7),
        Paint()
          ..color = p.color.withAlpha((opacity * 220).toInt()),
      );
    }
  }

  static Color _randomFireColor(math.Random rng) {
    final colors = [Colors.orange, Colors.yellow, Colors.red, Colors.deepOrange];
    return colors[rng.nextInt(colors.length)];
  }
}

class _Particle {
  final Offset offset;
  final double size;
  final Color color;
  _Particle({required this.offset, required this.size, required this.color});
}
