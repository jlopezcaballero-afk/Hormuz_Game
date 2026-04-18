import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'high_score_service.dart';

class HighScoreScreen extends StatelessWidget {
  const HighScoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scores = HighScoreService.loadTop5();

    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white70),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('HIGH SCORES',
            style: GoogleFonts.bangers(
                fontSize: 26, color: Colors.amber, letterSpacing: 4)),
        centerTitle: true,
      ),
      body: scores.isEmpty
          ? Center(
              child: Text('No scores yet — play a game first!',
                  style: GoogleFonts.roboto(
                      color: Colors.white38, fontSize: 16)),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              itemCount: scores.length,
              itemBuilder: (context, i) {
                final entry = scores[i];
                final score = entry['score'] as int? ?? 0;
                final mode = entry['mode'] as String? ?? '—';
                final date = _parseDate(entry['date'] as String?);
                return _ScoreRow(
                    rank: i + 1, score: score, mode: mode, date: date);
              },
            ),
    );
  }

  String _parseDate(String? iso) {
    if (iso == null) return '';
    try {
      final d = DateTime.parse(iso);
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return '';
    }
  }
}

class _ScoreRow extends StatelessWidget {
  final int rank;
  final int score;
  final String mode;
  final String date;

  const _ScoreRow({
    required this.rank,
    required this.score,
    required this.mode,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    final isTop = rank == 1;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isTop
            ? const Color(0xFF1A2840)
            : const Color(0xFF0F1C2E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isTop ? Colors.amber.withAlpha(80) : Colors.white12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              isTop ? '🏆' : '#$rank',
              style: GoogleFonts.bangers(
                  color: isTop ? Colors.amber : Colors.white38,
                  fontSize: isTop ? 22 : 18),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_modeLabel(mode),
                    style: GoogleFonts.roboto(
                        color: Colors.white54, fontSize: 12, letterSpacing: 1)),
                Text(date,
                    style: const TextStyle(color: Colors.white24, fontSize: 11)),
              ],
            ),
          ),
          Text(
            '$score',
            style: GoogleFonts.bangers(
                color: isTop ? Colors.amber : Colors.white,
                fontSize: isTop ? 30 : 24,
                letterSpacing: 2),
          ),
        ],
      ),
    );
  }

  String _modeLabel(String mode) {
    return switch (mode) {
      'usNavy' => '🇺🇸  US NAVY',
      'iranian' => '🟢  IRANIAN',
      'liberationCoalition' => '🔵  COALITION',
      _ => mode,
    };
  }
}
