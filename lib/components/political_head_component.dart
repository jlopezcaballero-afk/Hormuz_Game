import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../models/enums.dart';
import '../models/game_config.dart';
import '../game/hormuz_game.dart';

/// Animated popup panel for a political character.
/// Slides in from above, stays for [GameConfig.characterPopupDuration]s, slides out.
class PoliticalHeadComponent extends PositionComponent
    with HasGameReference<HormuzGame> {
  final PoliticalCharacter character;
  final String quote;
  final void Function() onComplete;

  static const _popupW = 340.0;
  static const _popupH = 120.0;

  double _slideY = -_popupH - 20; // current y, starts off-screen
  double _visibleY = 0; // target y once slid in (set in onLoad)
  double _stayTimer = 0;
  _Phase _phase = _Phase.slidingIn;
  double _wobble = 0;

  // Text painter cache
  final _namePainter = TextPainter(textDirection: TextDirection.ltr);
  final _quotePainter = TextPainter(textDirection: TextDirection.ltr);

  static final _bgPaint = Paint()..color = Colors.white;
  static final _shadowPaint = Paint()..color = const Color(0x66000000);
  static final _borderPaint = Paint()
    ..color = Colors.black87
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  PoliticalHeadComponent({
    required this.character,
    required this.quote,
    required this.onComplete,
  }) : super(size: Vector2(_popupW, _popupH), anchor: Anchor.topLeft);

  @override
  void onLoad() {
    _visibleY = game.size.y * GameConfig.hudFraction + 8;
    position = Vector2((game.size.x - _popupW) / 2, _slideY);
    _stayTimer = GameConfig.characterPopupDuration;
    _layoutText();
  }

  void _layoutText() {
    _namePainter
      ..text = TextSpan(
          text: _name,
          style: const TextStyle(
              color: Colors.black87,
              fontSize: 13,
              fontWeight: FontWeight.bold))
      ..layout(maxWidth: 80);
    _quotePainter
      ..text = TextSpan(
          text: '"$quote"',
          style: const TextStyle(
              color: Colors.black87,
              fontSize: 11,
              fontStyle: FontStyle.italic,
              height: 1.3))
      ..layout(maxWidth: _popupW - 110);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _wobble += dt * 8;

    switch (_phase) {
      case _Phase.slidingIn:
        _slideY += (_visibleY - _slideY) / GameConfig.characterSlideSeconds * dt * 3;
        if ((_slideY - _visibleY).abs() < 2) {
          _slideY = _visibleY;
          _phase = _Phase.visible;
        }
        break;
      case _Phase.visible:
        _stayTimer -= dt;
        if (_stayTimer <= 0) _phase = _Phase.slidingOut;
        break;
      case _Phase.slidingOut:
        final offY = -_popupH - 20;
        _slideY += (offY - _slideY) / GameConfig.characterSlideSeconds * dt * 3;
        if ((_slideY - offY).abs() < 2) {
          onComplete();
          removeFromParent();
        }
        break;
    }
    position.y = _slideY;
  }

  @override
  void render(Canvas canvas) {
    // Drop shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(4, 4, _popupW, _popupH), const Radius.circular(12)),
      _shadowPaint,
    );

    // White background
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, _popupW, _popupH), const Radius.circular(12)),
      _bgPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, _popupW, _popupH), const Radius.circular(12)),
      _borderPaint,
    );

    // Portrait (left side)
    _drawPortrait(canvas);

    // Name label
    _namePainter.paint(canvas, const Offset(88, 12));

    // Speech bubble
    _drawSpeechBubble(canvas);

    // Quote text inside bubble
    _quotePainter.paint(canvas, const Offset(106, 38));
  }

  void _drawPortrait(Canvas canvas) {
    final wobbleOff = math.sin(_wobble) * 2;
    canvas.save();
    canvas.translate(44, _popupH / 2 + wobbleOff);

    // Face circle
    canvas.drawCircle(Offset.zero, 36, Paint()..color = _faceColor);

    // Character-specific features
    switch (character) {
      case PoliticalCharacter.khomeini:
        _drawKhomeini(canvas);
        break;
      case PoliticalCharacter.trump:
        _drawTrump(canvas);
        break;
      case PoliticalCharacter.netanyahu:
        _drawNetanyahu(canvas);
        break;
    }

    canvas.restore();
  }

  void _drawKhomeini(Canvas canvas) {
    // White turban
    canvas.drawOval(
      const Rect.fromLTWH(-22, -46, 44, 28),
      Paint()..color = Colors.white,
    );
    // Beard
    canvas.drawOval(
      const Rect.fromLTWH(-18, 10, 36, 28),
      Paint()..color = const Color(0xFF4A4A4A),
    );
    // Eyes
    canvas.drawCircle(
        const Offset(-10, 0), 5, Paint()..color = Colors.black);
    canvas.drawCircle(
        const Offset(10, 0), 5, Paint()..color = Colors.black);
  }

  void _drawTrump(Canvas canvas) {
    // Hair — iconic swoop
    final hairPath = Path()
      ..moveTo(-24, -24)
      ..quadraticBezierTo(-30, -50, 0, -48)
      ..quadraticBezierTo(28, -46, 22, -24)
      ..close();
    canvas.drawPath(hairPath, Paint()..color = const Color(0xFFFFCC00));
    // Eyes
    canvas.drawCircle(
        const Offset(-10, 2), 5, Paint()..color = const Color(0xFF003399));
    canvas.drawCircle(
        const Offset(10, 2), 5, Paint()..color = const Color(0xFF003399));
    // Mouth — thumbs up suggestion
    canvas.drawArc(
      const Rect.fromLTWH(-10, 10, 20, 14),
      0,
      math.pi,
      false,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _drawNetanyahu(Canvas canvas) {
    // Gray hair
    canvas.drawOval(
      const Rect.fromLTWH(-24, -44, 48, 24),
      Paint()..color = const Color(0xFF888888),
    );
    // Suit collar
    canvas.drawRect(
      const Rect.fromLTWH(-22, 20, 44, 20),
      Paint()..color = const Color(0xFF222244),
    );
    // Eyes
    canvas.drawCircle(
        const Offset(-10, 0), 5, Paint()..color = Colors.black);
    canvas.drawCircle(
        const Offset(10, 0), 5, Paint()..color = Colors.black);
    // Stern mouth line
    canvas.drawLine(
      const Offset(-10, 16),
      const Offset(10, 16),
      Paint()
        ..color = Colors.black
        ..strokeWidth = 2,
    );
  }

  void _drawSpeechBubble(Canvas canvas) {
    final bubblePaint = Paint()..color = const Color(0xFFFFF9C4);
    final borderPaint = Paint()
      ..color = Colors.black54
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    const bubbleRect = Rect.fromLTWH(90, 26, _popupW - 100, _popupH - 36);
    canvas.drawRRect(
        RRect.fromRectAndRadius(bubbleRect, const Radius.circular(8)),
        bubblePaint);
    canvas.drawRRect(
        RRect.fromRectAndRadius(bubbleRect, const Radius.circular(8)),
        borderPaint);
    // Tail toward portrait
    final tailPath = Path()
      ..moveTo(90, bubbleRect.center.dy - 6)
      ..lineTo(82, bubbleRect.center.dy)
      ..lineTo(90, bubbleRect.center.dy + 6);
    canvas.drawPath(tailPath, bubblePaint);
    canvas.drawPath(tailPath, borderPaint);
  }

  Color get _faceColor => switch (character) {
        PoliticalCharacter.khomeini => const Color(0xFFB5855C),
        PoliticalCharacter.trump => const Color(0xFFFF9966),
        PoliticalCharacter.netanyahu => const Color(0xFFD4A574),
      };

  String get _name => switch (character) {
        PoliticalCharacter.khomeini => 'Ayatollah',
        PoliticalCharacter.trump => 'Donald Trump',
        PoliticalCharacter.netanyahu => 'Netanyahu',
      };
}

enum _Phase { slidingIn, visible, slidingOut }
