import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// A text that floats upward and fades out. Used for combos, near-miss, etc.
class FloatingTextComponent extends PositionComponent {
  final String text;
  final Color color;
  double _t = 0;
  static const double _duration = 1.3;
  static const double _riseSpeed = 50.0;

  FloatingTextComponent({
    required Vector2 position,
    required this.text,
    this.color = Colors.yellowAccent,
  }) : super(position: position, anchor: Anchor.center, priority: 60);

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt / _duration;
    position.y -= _riseSpeed * dt;
    if (_t >= 1.0) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final opacity = (1.0 - _t).clamp(0.0, 1.0);
    final scale = 1.0 + _t * 0.3;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color.withAlpha((opacity * 255).toInt()),
          fontSize: 18 * scale,
          fontWeight: FontWeight.bold,
          shadows: [
            Shadow(
                color: Colors.black.withAlpha((opacity * 200).toInt()),
                blurRadius: 4)
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
  }
}
