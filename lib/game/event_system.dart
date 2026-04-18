import 'dart:math' as math;
import 'package:flame/components.dart';
import '../models/enums.dart';
import '../models/game_config.dart';
import '../components/political_character_component.dart';
import 'hormuz_game.dart';

/// Manages timed appearances of political characters and the truce chain.
class EventSystem extends Component with HasGameReference<HormuzGame> {
  final _rng = math.Random();

  double _khomeiniTimer = 0;
  double _trumpTimer = 0;
  bool _popupActive = false;
  bool _truceSequenceRunning = false;
  int _netanyahuInterruptCount = 0;

  final List<_Scheduled> _scheduled = [];

  @override
  void onLoad() {
    _resetKhomeiniTimer();
    _resetTrumpTimer();
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Drain scheduled actions
    for (final s in List.of(_scheduled)) {
      s.remaining -= dt;
      if (s.remaining <= 0) {
        s.action();
        _scheduled.remove(s);
      }
    }

    if (game.phase != GamePhase.playing) return;
    if (_truceSequenceRunning) return;

    _khomeiniTimer -= dt;
    if (_khomeiniTimer <= 0) {
      _showKhomeini(false);
      _resetKhomeiniTimer();
    }

    _trumpTimer -= dt;
    if (_trumpTimer <= 0) {
      _showTrump();
      _resetTrumpTimer();
    }

    // Diplomacy low triggers Khomeini sooner
    if (game.diplomacy < GameConfig.diplomacyLowThreshold &&
        !_popupActive &&
        _khomeiniTimer > GameConfig.khomeiniMinInterval) {
      _khomeiniTimer = GameConfig.khomeiniMinInterval * 0.25;
    }
  }

  // ── Public triggers ───────────────────────────────────────────────────────

  /// Near-truce (80%): Netanyahu interrupts urgently.
  void triggerNearTruce() {
    if (_truceSequenceRunning) return;
    if (_netanyahuInterruptCount >= GameConfig.maxNetanyahuInterrupts) return;
    _truceSequenceRunning = true;
    _netanyahuInterruptCount++;
    _showNetanyahuInterrupt();
  }

  /// Full truce (100%): ceasefire bonus round.
  void triggerTruceEvent() {
    if (_truceSequenceRunning) return;

    // If Netanyahu can still interrupt, he does so now
    if (_netanyahuInterruptCount < GameConfig.maxNetanyahuInterrupts) {
      triggerNearTruce();
      return;
    }

    // All 3 interruptions used up — actual ceasefire!
    _truceSequenceRunning = true;
    game.startCeasefireBonus();
  }

  /// Khomeini cheers (Iran mode: ship sunk).
  void triggerKhomeiniCheer() {
    if (_popupActive) return;
    final quotes = [
      'Allah-u Akbar! The strait is ours!',
      'Another Western ship SUNK!',
      'Praise the revolution!',
    ];
    _spawnCharacter(
      PoliticalCharacter.khomeini,
      quotes[_rng.nextInt(quotes.length)],
      () {},
      fromLeft: false,
    );
  }

  // ── Private ───────────────────────────────────────────────────────────────

  void _showKhomeini(bool retaliation) {
    if (_popupActive) return;
    final quotes = retaliation
        ? ['THEN WE BOMB THE GULF STATES!']
        : [
            'By here NO ONE passes!',
            'Death to the infidel ships!',
            'The strait belongs to Iran!',
          ];
    final quote = quotes[_rng.nextInt(quotes.length)];
    final missileCount = retaliation
        ? GameConfig.khomeiniRetaliationMin +
            _rng.nextInt(
                GameConfig.khomeiniRetaliationMax -
                    GameConfig.khomeiniRetaliationMin +
                    1)
        : GameConfig.khomeiniMissileMin +
            _rng.nextInt(
                GameConfig.khomeiniMissileMax -
                    GameConfig.khomeiniMissileMin +
                    1);

    _spawnCharacter(PoliticalCharacter.khomeini, quote, () {
      game.waveManager.queueMissileWave(missileCount);
      if (retaliation) {
        _truceSequenceRunning = false;
        game.setPhase(GamePhase.playing);
      }
    });
  }

  void _showTrump() {
    if (_popupActive) return;
    final quotes = [
      'I will solve this in 2 weeks!',
      'The best deal, believe me!',
      'Nobody knows missiles like me!',
    ];
    _spawnCharacter(
        PoliticalCharacter.trump, quotes[_rng.nextInt(quotes.length)], () {
      game.activateTrumpNegotiation();
    });
  }

  void _showNetanyahuInterrupt() {
    if (_popupActive) return;
    final quotes = [
      'A truce is AGAINST Greater Israel!',
      'Peace? Not on my watch!',
      'I\'m calling the bombers RIGHT NOW!',
      'Greater Israel needs NO truce!',
    ];
    _spawnCharacter(
      PoliticalCharacter.netanyahu,
      quotes[_rng.nextInt(quotes.length)],
      () {
        // Diplomacy drops to 50%, not 0 — gives player another chance
        game.netanyahuInterruptDiplomacy();
        _after(0.5, () => _showKhomeini(true));
      },
      fromLeft: false,
      fast: true,
    );
  }

  void _showNetanyahuFinal() {
    if (_popupActive) return;
    _spawnCharacter(
      PoliticalCharacter.netanyahu,
      'You think this ceasefire will LAST?! Ha!',
      () {
        game.endCeasefireBonus();
        _truceSequenceRunning = false;
      },
      fromLeft: false,
    );
  }

  void _spawnCharacter(
    PoliticalCharacter char,
    String quote,
    void Function() onDone, {
    bool fromLeft = true,
    bool fast = false,
  }) {
    _popupActive = true;
    final comp = PoliticalCharacterComponent(
      character: char,
      quote: quote,
      onComplete: () {
        _popupActive = false;
        onDone();
      },
      fromLeft: fromLeft,
      fast: fast,
    );
    game.add(comp);
  }

  void _after(double seconds, void Function() action) =>
      _scheduled.add(_Scheduled(seconds, action));

  void _resetKhomeiniTimer() {
    _khomeiniTimer = GameConfig.khomeiniMinInterval +
        _rng.nextDouble() *
            (GameConfig.khomeiniMaxInterval - GameConfig.khomeiniMinInterval);
  }

  void _resetTrumpTimer() {
    final minT = game.gameMode == GameMode.usNavy
        ? GameConfig.trumpUSNavyMinInterval
        : GameConfig.trumpMinInterval;
    final maxT = game.gameMode == GameMode.usNavy
        ? GameConfig.trumpUSNavyMaxInterval
        : GameConfig.trumpMaxInterval;
    _trumpTimer = minT + _rng.nextDouble() * (maxT - minT);
  }

  // Called by HormuzGame when ceasefire ends (Netanyahu walks on to kick it)
  void triggerNetanyahuFinalEntry() {
    _after(1.5, _showNetanyahuFinal);
  }
}

class _Scheduled {
  double remaining;
  final void Function() action;
  _Scheduled(this.remaining, this.action);
}
