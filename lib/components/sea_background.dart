import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/hormuz_game.dart';

/// Scrolling animated sea that fills the full game canvas.
class SeaBackground extends Component with HasGameReference<HormuzGame> {
  double _scrollX = 0;

  static const _deepBlue = Color(0xFF0D3B6E);
  static const _midBlue = Color(0xFF1A5276);
  static const _waveBlue = Color(0xFF2471A3);
  static const _foamWhite = Color(0x33FFFFFF);

  static final _bgPaint = Paint()..color = _deepBlue;
  static final _midPaint = Paint()..color = _midBlue;
  static final _wavePaint = Paint()
    ..color = _waveBlue
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;
  static final _foamPaint = Paint()
    ..color = _foamWhite
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;

  @override
  void update(double dt) {
    super.update(dt);
    _scrollX += 25 * dt;
    if (_scrollX > 100) _scrollX -= 100;
  }

  @override
  void render(Canvas canvas) {
    final w = game.size.x;
    final h = game.size.y;

    // Deep background
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _bgPaint);

    // Slightly lighter mid section
    canvas.drawRect(Rect.fromLTWH(0, h * 0.3, w, h * 0.7), _midPaint);

    // Animated wave lines
    for (int i = 0; i < 8; i++) {
      _drawWave(canvas, w, 80 + i * 90.0, _wavePaint, amplitude: 4.0);
    }
    for (int i = 0; i < 5; i++) {
      _drawWave(canvas, w, 120 + i * 140.0, _foamPaint, amplitude: 2.5);
    }
  }

  void _drawWave(
    Canvas canvas,
    double w,
    double yCenter,
    Paint paint, {
    required double amplitude,
  }) {
    final path = Path();
    bool started = false;
    for (double x = -_scrollX; x <= w + 10; x += 4) {
      final y = yCenter + math.sin((x + _scrollX) * 0.07) * amplitude;
      if (!started) {
        path.moveTo(x, y);
        started = true;
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }
}
