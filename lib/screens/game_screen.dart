import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../game/hormuz_game.dart';
import '../models/enums.dart';
import '../models/game_config.dart';
import '../providers/game_provider.dart';
import 'game_over_screen.dart';

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen>
    with WidgetsBindingObserver {
  HormuzGame? _game;
  int? _gamePointer; // pointer ID for game-area touch

  HormuzGame _getOrCreate(GameMode mode) {
    if (_game != null) return _game!;
    _game = HormuzGame(gameMode: mode);
    _game!.onGameOver = (score) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => GameOverScreen(
            finalScore: score,
            mode: mode,
            shipsCrossed: _game!.activeShips.length,
          ),
        ),
      );
    };
    return _game!;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _game?.onGameOver = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(gameModeProvider);
    final game = _getOrCreate(mode);
    final size = MediaQuery.of(context).size;
    final hudH = size.height * GameConfig.hudFraction;
    final ctrlH = size.height * GameConfig.controlFraction;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Game canvas + gesture capture
          Listener(
            onPointerDown: (e) {
              final pos =
                  Vector2(e.localPosition.dx, e.localPosition.dy);
              if (pos.y > hudH && pos.y < size.height - ctrlH) {
                _gamePointer = e.pointer;
                game.onTouchDown(pos);
              }
            },
            onPointerMove: (e) {
              if (e.pointer == _gamePointer) {
                final pos =
                    Vector2(e.localPosition.dx, e.localPosition.dy);
                game.onTouchMove(pos);
              }
            },
            onPointerUp: (e) {
              if (e.pointer == _gamePointer) {
                final pos =
                    Vector2(e.localPosition.dx, e.localPosition.dy);
                game.onTouchUp(pos);
                _gamePointer = null;
              }
            },
            onPointerCancel: (e) {
              if (e.pointer == _gamePointer) {
                _gamePointer = null;
              }
            },
            child: GameWidget(game: game),
          ),

          // Pause button
          Positioned(
            top: hudH - 28,
            right: 8,
            child: ValueListenableBuilder<GamePhase>(
              valueListenable: game.phaseNotifier,
              builder: (_, phase, __) => IconButton(
                icon: Icon(
                  phase == GamePhase.paused
                      ? Icons.play_arrow
                      : Icons.pause,
                  color: Colors.white70,
                ),
                onPressed: () {
                  if (phase == GamePhase.paused) {
                    game.resume();
                  } else {
                    game.pause();
                  }
                },
              ),
            ),
          ),

          // Control zone (bottom 20%)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: ctrlH,
            child: _ControlZone(game: game, mode: mode),
          ),

          // Pause overlay
          ValueListenableBuilder<GamePhase>(
            valueListenable: game.phaseNotifier,
            builder: (_, phase, __) {
              if (phase != GamePhase.paused) return const SizedBox.shrink();
              return _PauseOverlay(
                onResume: game.resume,
                onQuit: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Control Zone ─────────────────────────────────────────────────────────────

class _ControlZone extends StatelessWidget {
  final HormuzGame game;
  final GameMode mode;
  const _ControlZone({required this.game, required this.mode});

  @override
  Widget build(BuildContext context) {
    final isIran = mode == GameMode.iranian;
    final modeColor = switch (mode) {
      GameMode.usNavy => Colors.blue.shade400,
      GameMode.iranian => Colors.green.shade400,
      _ => Colors.lightBlueAccent,
    };

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xCC0A1628),
            const Color(0xFF050E1A),
          ],
        ),
        border: Border(
            top: BorderSide(color: modeColor.withAlpha(80), width: 1.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // FIRE / ATTACK button
          _CtrlButton(
            label: isIran ? 'ATTACK' : 'FIRE',
            icon: isIran ? Icons.local_fire_department : Icons.gps_fixed,
            color: isIran ? Colors.green : Colors.redAccent,
            onTap: () {
              if (isIran) {
                // Auto-aim at nearest ship
                if (game.activeShips.isEmpty) return;
                final nearest = game.activeShips
                    .where((s) => s.isMounted && !s.isSinking)
                    .reduce((a, b) =>
                        (a.position - game.turret.position).length <
                                (b.position - game.turret.position).length
                            ? a
                            : b);
                game.handleTap(nearest.position.clone());
              } else {
                // Auto-aim at nearest missile
                if (game.activeMissiles.isEmpty) return;
                final nearest = game.activeMissiles
                    .where((m) => m.isMounted)
                    .reduce((a, b) =>
                        (a.position - game.turret.position).length <
                                (b.position - game.turret.position).length
                            ? a
                            : b);
                game.handleTap(nearest.position.clone());
              }
            },
          ),

          // SHIELD (placeholder V2)
          _CtrlButton(
            label: 'SHIELD',
            icon: Icons.shield,
            color: Colors.blueAccent,
            onTap: () {},
          ),

          // SPECIAL ability
          ValueListenableBuilder<double>(
            valueListenable: game.specialCooldownNotifier,
            builder: (_, cd, __) {
              final ready = cd <= 0;
              final label = switch (mode) {
                GameMode.usNavy => ready ? 'PATRIOT' : '${cd.toStringAsFixed(0)}s',
                GameMode.iranian =>
                  ready ? 'SILKWORM' : '${cd.toStringAsFixed(0)}s',
                _ => ready ? 'UN RES.' : '${cd.toStringAsFixed(0)}s',
              };
              return _CtrlButton(
                label: label,
                icon: switch (mode) {
                  GameMode.usNavy => Icons.rocket_launch,
                  GameMode.iranian => Icons.open_in_full,
                  _ => Icons.balance,
                },
                color: ready ? Colors.amber : Colors.grey,
                onTap: ready ? game.activateSpecial : null,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CtrlButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  const _CtrlButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: onTap != null
                  ? color.withAlpha(50)
                  : Colors.grey.withAlpha(25),
              shape: BoxShape.circle,
              border: Border.all(
                  color: onTap != null ? color : Colors.grey, width: 2),
            ),
            child: Icon(icon,
                color: onTap != null ? color : Colors.grey, size: 26),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: GoogleFonts.roboto(
                  color: onTap != null ? color : Colors.grey,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1)),
        ],
      ),
    );
  }
}

// ── Pause Overlay ─────────────────────────────────────────────────────────────

class _PauseOverlay extends StatelessWidget {
  final VoidCallback onResume;
  final VoidCallback onQuit;
  const _PauseOverlay({required this.onResume, required this.onQuit});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withAlpha(160),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('PAUSED',
                style: GoogleFonts.bangers(
                    fontSize: 48,
                    color: Colors.white,
                    letterSpacing: 6)),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: onResume,
              icon: const Icon(Icons.play_arrow),
              label: Text('RESUME',
                  style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 36, vertical: 14)),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onQuit,
              icon: const Icon(Icons.exit_to_app, color: Colors.white54),
              label: Text('QUIT',
                  style: GoogleFonts.roboto(color: Colors.white54)),
              style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white24)),
            ),
          ],
        ),
      ),
    );
  }
}
