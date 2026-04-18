import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/enums.dart';
import 'high_score_service.dart';
import 'mode_selection_screen.dart';
import 'high_score_screen.dart';

class GameOverScreen extends StatefulWidget {
  final int finalScore;
  final GameMode mode;
  final int shipsCrossed;

  const GameOverScreen({
    super.key,
    required this.finalScore,
    required this.mode,
    required this.shipsCrossed,
  });

  @override
  State<GameOverScreen> createState() => _GameOverScreenState();
}

class _GameOverScreenState extends State<GameOverScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _slideIn;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _slideIn = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();

    _saveScore();
  }

  Future<void> _saveScore() async {
    if (_saved) return;
    _saved = true;
    await HighScoreService.save(widget.finalScore, widget.mode);
  }

  @override
  void dispose() {
    _slideIn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _slideIn, curve: Curves.easeOutCubic)),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('MISSION FAILED',
                      style: GoogleFonts.bangers(
                          fontSize: 46,
                          color: Colors.red,
                          letterSpacing: 4,
                          shadows: const [
                            Shadow(color: Colors.black, blurRadius: 10)
                          ])),
                  const SizedBox(height: 8),
                  Text(
                    _modeLabel,
                    style: GoogleFonts.roboto(
                        color: Colors.white38, fontSize: 14, letterSpacing: 3),
                  ),
                  const SizedBox(height: 40),
                  _StatRow(label: 'FINAL SCORE', value: '${widget.finalScore}',
                      large: true),
                  const Divider(color: Colors.white12, height: 32),
                  _StatRow(label: 'SHIPS SAVED', value: '${widget.shipsCrossed}'),
                  const SizedBox(height: 48),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                          builder: (_) => const ModeSelectionScreen()),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 48, vertical: 18),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                    ),
                    child: Text('PLAY AGAIN',
                        style: GoogleFonts.bangers(
                            fontSize: 26,
                            color: Colors.white,
                            letterSpacing: 3)),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const HighScoreScreen()),
                    ),
                    child: Text('VIEW HIGH SCORES',
                        style: GoogleFonts.roboto(
                            color: Colors.amber,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String get _modeLabel => switch (widget.mode) {
        GameMode.usNavy => '🇺🇸  US NAVY MODE',
        GameMode.iranian => '🟢  IRANIAN MODE',
        GameMode.liberationCoalition => '🔵  COALITION MODE',
      };
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final bool large;

  const _StatRow({
    required this.label,
    required this.value,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: GoogleFonts.roboto(
                color: Colors.white54,
                fontSize: large ? 16 : 14,
                letterSpacing: 2)),
        Text(value,
            style: GoogleFonts.bangers(
                color: Colors.yellow,
                fontSize: large ? 36 : 24,
                letterSpacing: 2)),
      ],
    );
  }
}
