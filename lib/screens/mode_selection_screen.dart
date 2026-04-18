import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/enums.dart';
import '../providers/game_provider.dart';
import 'game_screen.dart';
import 'high_score_screen.dart';

class ModeSelectionScreen extends ConsumerWidget {
  const ModeSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text('SELECT MODE',
                style: GoogleFonts.bangers(
                    fontSize: 36,
                    color: Colors.orangeAccent,
                    letterSpacing: 6)),
            const SizedBox(height: 6),
            Text('Choose your side',
                style: GoogleFonts.roboto(
                    color: Colors.white38, fontSize: 13, letterSpacing: 2)),
            const SizedBox(height: 24),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _ModeCard(
                    mode: GameMode.usNavy,
                    flag: '🇺🇸',
                    title: 'US NAVY',
                    subtitle: '5 lives · Fast turret · Patriot System',
                    colors: [const Color(0xFF0A3161), const Color(0xFFB31942)],
                    abilities: const [
                      'Turret cooldown: 0.3s (fastest)',
                      'Special: Patriot — destroys 3 missiles (30s)',
                      'Trump appears more frequently',
                    ],
                    onSelect: () => _startGame(context, ref, GameMode.usNavy),
                  ),
                  const SizedBox(height: 14),
                  _ModeCard(
                    mode: GameMode.iranian,
                    flag: '🟢',
                    title: 'IRANIAN',
                    subtitle: '3 lives · Slower missiles · Hard mode',
                    colors: [const Color(0xFF239F40), const Color(0xFFCC0000)],
                    abilities: const [
                      'Turret cooldown: 0.5s',
                      'Missiles move 20% slower',
                      'Narrative: protect Iranian vessels',
                    ],
                    onSelect: () => _startGame(context, ref, GameMode.iranian),
                  ),
                  const SizedBox(height: 14),
                  _ModeCard(
                    mode: GameMode.liberationCoalition,
                    flag: '🔵',
                    title: 'COALITION',
                    subtitle: '4 lives · Balanced · Coalition Strike',
                    colors: [const Color(0xFF003580), const Color(0xFFFFD700)],
                    abilities: const [
                      'Turret cooldown: 0.5s',
                      'Special: Coalition Strike — clears ALL missiles (60s)',
                      'All characters appear equally',
                    ],
                    onSelect: () =>
                        _startGame(context, ref, GameMode.liberationCoalition),
                  ),
                  const SizedBox(height: 24),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const HighScoreScreen()),
                    ),
                    icon: const Icon(Icons.leaderboard, color: Colors.amber),
                    label: Text('HIGH SCORES',
                        style: GoogleFonts.roboto(
                            color: Colors.amber,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startGame(BuildContext context, WidgetRef ref, GameMode mode) {
    ref.read(gameModeProvider.notifier).state = mode;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const GameScreen()),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final GameMode mode;
  final String flag;
  final String title;
  final String subtitle;
  final List<Color> colors;
  final List<String> abilities;
  final VoidCallback onSelect;

  const _ModeCard({
    required this.mode,
    required this.flag,
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.abilities,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSelect,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white24, width: 1),
          boxShadow: const [
            BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(2, 4))
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(flag, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.bangers(
                            fontSize: 26,
                            color: Colors.white,
                            letterSpacing: 3)),
                    Text(subtitle,
                        style: GoogleFonts.roboto(
                            color: Colors.white70, fontSize: 12)),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('PLAY',
                      style: GoogleFonts.bangers(
                          color: colors[0],
                          fontSize: 18,
                          letterSpacing: 2)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...abilities.map((a) => Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    children: [
                      const Text('• ',
                          style: TextStyle(color: Colors.white60, fontSize: 12)),
                      Expanded(
                        child: Text(a,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12)),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
