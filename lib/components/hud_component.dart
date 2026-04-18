import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../models/enums.dart';
import '../models/game_config.dart';
import '../game/hormuz_game.dart';

/// Fixed HUD rendered in the top 20% of the screen.
class HudComponent extends Component with HasGameReference<HormuzGame> {
  static final _bgPaint = Paint()..color = const Color(0xDD0A1628);
  static final _dividerPaint = Paint()
    ..color = const Color(0xFF2471A3)
    ..strokeWidth = 2;
  static final _dpGreenPaint = Paint()..color = Colors.green;
  static final _dpYellowPaint = Paint()..color = Colors.yellow;
  static final _dpRedPaint = Paint()..color = Colors.red;
  static final _dpBgPaint = Paint()..color = const Color(0x88000000);
  static final _dpBorderPaint = Paint()
    ..color = Colors.white38
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1;
  static final _shipAlivePaint = Paint()..color = Colors.cyanAccent;
  static final _shipLostPaint = Paint()
    ..color = Colors.white24
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;

  double _pulseTimer = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _pulseTimer += dt * 4;
  }

  @override
  void render(Canvas canvas) {
    final w = game.size.x;
    final h = game.size.y * GameConfig.hudFraction;

    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _bgPaint);
    canvas.drawLine(Offset(0, h), Offset(w, h), _dividerPaint);

    // Score
    _drawText(canvas, 'SCORE', const Offset(12, 6),
        style: const TextStyle(
            color: Colors.white60, fontSize: 10, letterSpacing: 1));
    _drawText(canvas, '${game.score}', const Offset(12, 18),
        style: const TextStyle(
            color: Colors.yellow,
            fontSize: 24,
            fontWeight: FontWeight.bold));

    // Satirical rank
    final rank = GameConfig.scoreTitleFor(game.score);
    _drawText(canvas, rank, const Offset(12, 46),
        style: const TextStyle(
            color: Colors.orangeAccent,
            fontSize: 10,
            fontStyle: FontStyle.italic));

    // Lives
    _drawLives(canvas, w, h);

    // Wave (top-right)
    _drawText(canvas, 'WAVE  ${game.wave}', Offset(w - 90, 8),
        style: const TextStyle(
            color: Colors.orangeAccent,
            fontSize: 18,
            fontWeight: FontWeight.bold));

    // Mode badge
    _drawText(canvas, _modeBadge, Offset(w - 90, 30),
        style: TextStyle(
            color: _modeColor, fontSize: 11, fontWeight: FontWeight.w600));

    // Trump multiplier
    if (game.trumpMultiplierActive) {
      _drawText(canvas, '★ 2× SCORE', Offset(w / 2 - 40, 8),
          style: const TextStyle(
              color: Colors.greenAccent,
              fontSize: 13,
              fontWeight: FontWeight.bold));
    }

    // Ceasefire bonus indicator
    if (game.phase == GamePhase.ceasefireBonus) {
      _drawText(canvas, '☮ 5× CEASEFIRE!', Offset(w / 2 - 54, 8),
          style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold));
    }

    // Combo counter
    if (game.comboCount >= 3) {
      final comboText = game.comboCount >= 8
          ? 'INSANE! ×5'
          : (game.comboCount >= 5 ? 'COMBO ×3' : 'COMBO ×2');
      final comboColor = game.comboCount >= 8
          ? Colors.redAccent
          : (game.comboCount >= 5 ? Colors.orangeAccent : Colors.yellow);
      _drawText(canvas, comboText, Offset(w / 2 - 35, 30),
          style: TextStyle(
              color: comboColor,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              shadows: const [Shadow(color: Colors.black, blurRadius: 4)]));
    }

    // Diplomacy bar
    _drawDiplomacyBar(canvas, w, h);
  }

  void _drawLives(Canvas canvas, double w, double h) {
    const iconR = 8.0;
    const startX = 12.0;
    const y = 68.0;
    final maxLives = game.startingLives;
    final lives = game.lives;
    for (int i = 0; i < maxLives; i++) {
      final cx = startX + iconR + i * (iconR * 2 + 5);
      if (i < lives) {
        _drawShipIcon(canvas, Offset(cx, y), iconR, _shipAlivePaint,
            filled: true);
      } else {
        _drawShipIcon(canvas, Offset(cx, y), iconR, _shipLostPaint,
            filled: false);
      }
    }
  }

  void _drawShipIcon(Canvas canvas, Offset center, double r, Paint paint,
      {required bool filled}) {
    final path = Path()
      ..moveTo(center.dx - r, center.dy + r * 0.3)
      ..lineTo(center.dx - r * 0.6, center.dy - r * 0.3)
      ..lineTo(center.dx + r * 0.8, center.dy - r * 0.3)
      ..lineTo(center.dx + r, center.dy + r * 0.3)
      ..close();
    if (filled) {
      canvas.drawPath(path, paint);
    } else {
      canvas.drawPath(path, paint..style = PaintingStyle.stroke);
    }
  }

  void _drawDiplomacyBar(Canvas canvas, double w, double h) {
    final isCoalition = game.gameMode == GameMode.liberationCoalition;
    final label = isCoalition ? 'BALANCE' : 'DIPLOMACY';

    const barH = 14.0;
    const barMargin = 8.0;
    final barW = w - barMargin * 2;
    final barY = h - barH - 5;

    canvas.drawRect(
        Rect.fromLTWH(barMargin, barY, barW, barH), _dpBgPaint);

    final frac = (game.diplomacy / 100.0).clamp(0.0, 1.0);
    final nearTruce = game.diplomacy >= GameConfig.nearTruceThreshold;

    Paint barColor;
    if (nearTruce) {
      // Gold pulsing near truce
      final pulse = (math.sin(_pulseTimer) * 0.3 + 0.7).clamp(0.0, 1.0);
      barColor = Paint()
        ..color = Color.lerp(
            const Color(0xFFFFD700), Colors.orange, pulse)!;
    } else if (frac > 0.5) {
      barColor = _dpGreenPaint;
    } else if (frac > 0.25) {
      barColor = _dpYellowPaint;
    } else {
      barColor = _dpRedPaint;
    }

    canvas.drawRect(
        Rect.fromLTWH(barMargin, barY, barW * frac, barH), barColor);

    // Coalition: show danger zones
    if (isCoalition) {
      // Min line at 40%
      canvas.drawLine(
        Offset(barMargin + barW * 0.4, barY),
        Offset(barMargin + barW * 0.4, barY + barH),
        Paint()..color = Colors.red.withAlpha(180)..strokeWidth = 2,
      );
      // Max line at 60%
      canvas.drawLine(
        Offset(barMargin + barW * 0.6, barY),
        Offset(barMargin + barW * 0.6, barY + barH),
        Paint()..color = Colors.red.withAlpha(180)..strokeWidth = 2,
      );
    }

    canvas.drawRect(
        Rect.fromLTWH(barMargin, barY, barW, barH), _dpBorderPaint);

    final barText = nearTruce && !isCoalition
        ? 'NEAR TRUCE...  ${game.diplomacy.toStringAsFixed(0)}%'
        : '$label  ${game.diplomacy.toStringAsFixed(0)}%';
    _drawText(canvas, barText, Offset(barMargin + barW / 2 - 55, barY + 1),
        style: TextStyle(
            color: nearTruce ? const Color(0xFFFFD700) : Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            shadows: const [
              Shadow(color: Colors.black, blurRadius: 4)
            ]));
  }

  void _drawText(Canvas canvas, String text, Offset offset,
      {required TextStyle style}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(canvas, offset);
  }

  String get _modeBadge => switch (game.gameMode) {
        GameMode.usNavy => '🇺🇸 US NAVY',
        GameMode.iranian => '🟢 IRANIAN',
        _ => '🔵 COALITION',
      };

  Color get _modeColor => switch (game.gameMode) {
        GameMode.usNavy => Colors.blue.shade300,
        GameMode.iranian => Colors.green.shade300,
        _ => Colors.lightBlueAccent,
      };
}
