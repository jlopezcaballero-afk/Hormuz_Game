import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../models/enums.dart';
import '../models/game_config.dart';
import '../game/hormuz_game.dart';

/// Full-screen walking character that crosses the game area while speaking.
/// Uses the PNG sprites from assets/images/.
class PoliticalCharacterComponent extends PositionComponent
    with HasGameReference<HormuzGame> {
  final PoliticalCharacter character;
  final String quote;
  final void Function() onComplete;

  static const double _charW = 88.0;
  static const double _charH = 120.0;
  static const double _walkSpeed = 115.0;
  static const double _fastWalkSpeed = 180.0; // Netanyahu interrupts urgently
  static const double _speakDuration = GameConfig.characterPopupDuration;

  _CharPhase _phase = _CharPhase.walkingIn;
  double _speakTimer = _speakDuration;
  double _walkCycle = 0.0;   // 0..1 one step cycle
  double _mouthTimer = 0.0;
  bool _mouthOpen = false;
  bool _fromLeft = true;
  double _currentSpeed = _walkSpeed;

  Sprite? _sprite;

  // Speech bubble bounce
  double _bubbleScale = 0.0;

  // Text layout cached
  late TextPainter _quotePainter;

  static final _bubbleBgPaint = Paint()..color = Colors.white;
  static final _bubbleBorderPaint = Paint()
    ..color = Colors.black87
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;
  static final _shadowPaint = Paint()..color = const Color(0x55000000);

  PoliticalCharacterComponent({
    required this.character,
    required this.quote,
    required this.onComplete,
    bool fromLeft = true,
    bool fast = false,
  })  : _fromLeft = fromLeft,
        _currentSpeed = fast ? _fastWalkSpeed : _walkSpeed,
        super(
          size: Vector2(_charW, _charH),
          anchor: Anchor.bottomCenter,
          priority: 50,
        );

  @override
  Future<void> onLoad() async {
    final imageName = switch (character) {
      PoliticalCharacter.khomeini => 'Ayatola 1.png',
      PoliticalCharacter.trump => 'Trump 1.png',
      PoliticalCharacter.netanyahu => 'Netanyahu 1.png',
    };
    try {
      _sprite = await game.loadSprite(imageName);
    } catch (_) {
      // Fallback to programmatic drawing if sprite fails
    }

    final gameBottom =
        game.size.y * (1 - GameConfig.controlFraction) - 20;
    position = Vector2(
      _fromLeft ? -_charW : game.size.x + _charW,
      gameBottom,
    );

    _quotePainter = TextPainter(
      text: TextSpan(
        text: quote,
        style: const TextStyle(
          color: Colors.black87,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          height: 1.35,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    _quotePainter.layout(maxWidth: 180.0);
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Mouth animation when speaking
    _mouthTimer += dt;
    if (_mouthTimer >= 0.15) {
      _mouthTimer = 0;
      if (_phase == _CharPhase.speaking) _mouthOpen = !_mouthOpen;
    }

    // Walk cycle
    _walkCycle = (_walkCycle + dt * 3.5) % 1.0;

    final centerX = game.size.x / 2.0;

    switch (_phase) {
      case _CharPhase.walkingIn:
        final step = _currentSpeed * dt * (_fromLeft ? 1 : -1);
        position.x += step;
        final reached = _fromLeft
            ? position.x >= centerX
            : position.x <= centerX;
        if (reached) {
          position.x = centerX;
          _phase = _CharPhase.speaking;
          _speakTimer = _speakDuration;
          _bubbleScale = 0.0;
        }

      case _CharPhase.speaking:
        _bubbleScale = (_bubbleScale + dt * 6.0).clamp(0.0, 1.0);
        _speakTimer -= dt;
        if (_speakTimer <= 0) _phase = _CharPhase.walkingOut;

      case _CharPhase.walkingOut:
        _mouthOpen = false;
        _bubbleScale = (_bubbleScale - dt * 8.0).clamp(0.0, 1.0);
        final step = _currentSpeed * dt * (_fromLeft ? 1 : -1);
        position.x += step;
        final offscreen = _fromLeft
            ? position.x > game.size.x + _charW
            : position.x < -_charW;
        if (offscreen) {
          onComplete();
          removeFromParent();
        }
    }
  }

  @override
  void render(Canvas canvas) {
    // Walking bob: shift up/down
    final bob = _phase != _CharPhase.speaking
        ? math.sin(_walkCycle * math.pi * 2) * 3.0
        : 0.0;
    final tilt = _phase != _CharPhase.speaking
        ? (_walkCycle < 0.5 ? -0.04 : 0.04)
        : 0.0;

    canvas.save();
    canvas.translate(0, bob);
    canvas.rotate(tilt);

    if (_sprite != null) {
      _sprite!.render(
        canvas,
        position: Vector2(-_charW / 2, -_charH),
        size: Vector2(_charW, _charH),
      );
    } else {
      _drawFallback(canvas);
    }

    canvas.restore();

    // Speech bubble
    if (_phase == _CharPhase.speaking && _bubbleScale > 0.01) {
      _drawSpeechBubble(canvas, bob);
    }
  }

  void _drawFallback(Canvas canvas) {
    final faceColor = switch (character) {
      PoliticalCharacter.khomeini => const Color(0xFF9B6E4A),
      PoliticalCharacter.trump => const Color(0xFFE8955A),
      PoliticalCharacter.netanyahu => const Color(0xFFD4A47C),
    };
    final suitColor = switch (character) {
      PoliticalCharacter.khomeini => const Color(0xFF1E1E1E),
      PoliticalCharacter.trump => const Color(0xFF1a237e),
      PoliticalCharacter.netanyahu => const Color(0xFF1C2833),
    };

    // Body
    canvas.drawRect(
      Rect.fromCenter(center: Offset(0, -_charH * 0.3), width: 40, height: 60),
      Paint()..color = suitColor,
    );
    // Head
    canvas.drawCircle(
      Offset(0, -_charH * 0.78),
      22,
      Paint()..color = faceColor,
    );
    // Hat/hair hint
    _drawFallbackHead(canvas, faceColor);
  }

  void _drawFallbackHead(Canvas canvas, Color faceColor) {
    switch (character) {
      case PoliticalCharacter.khomeini:
        // Black turban
        canvas.drawOval(
          Rect.fromCenter(
              center: Offset(0, -_charH * 0.87), width: 48, height: 30),
          Paint()..color = const Color(0xFF0D0D0D),
        );
      case PoliticalCharacter.trump:
        // Golden hair
        canvas.drawOval(
          Rect.fromCenter(
              center: Offset(4, -_charH * 0.87), width: 52, height: 26),
          Paint()..color = const Color(0xFFD4A017),
        );
      case PoliticalCharacter.netanyahu:
        // Gray side hair
        canvas.drawOval(
          Rect.fromCenter(
              center: Offset(0, -_charH * 0.84), width: 48, height: 22),
          Paint()..color = const Color(0xFF6B6B6B),
        );
    }
  }

  void _drawSpeechBubble(Canvas canvas, double bob) {
    const bubbleW = 204.0;
    final bubbleH = _quotePainter.height + 26;
    const bubbleX = -bubbleW / 2;
    final bubbleY = -_charH - bubbleH - 18 + bob;

    canvas.save();
    canvas.translate(0, 0);

    // Scale from center-bottom of bubble
    canvas.translate(0, bubbleY + bubbleH);
    canvas.scale(_bubbleScale, _bubbleScale);
    canvas.translate(0, -(bubbleY + bubbleH));

    final bubbleRect =
        Rect.fromLTWH(bubbleX, bubbleY, bubbleW, bubbleH);

    // Shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          bubbleRect.translate(3, 3), const Radius.circular(8)),
      _shadowPaint,
    );

    // Background
    canvas.drawRRect(
      RRect.fromRectAndRadius(bubbleRect, const Radius.circular(8)),
      _bubbleBgPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bubbleRect, const Radius.circular(8)),
      _bubbleBorderPaint,
    );

    // Triangle tail pointing down toward character head
    final triY = bubbleY + bubbleH;
    final tailPath = Path()
      ..moveTo(-9, triY)
      ..lineTo(0, triY + 13)
      ..lineTo(9, triY)
      ..close();
    canvas.drawPath(tailPath, _bubbleBgPaint);
    canvas.drawPath(tailPath, _bubbleBorderPaint);

    // Quote text
    _quotePainter.paint(canvas, Offset(bubbleX + 12, bubbleY + 11));

    canvas.restore();
  }
}

enum _CharPhase { walkingIn, speaking, walkingOut }
