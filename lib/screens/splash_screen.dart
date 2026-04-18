import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'mode_selection_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _goNext() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ModeSelectionScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _goNext,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D3B6E),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Subtle wave background
            CustomPaint(painter: _WavePainter()),
            // Content
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Game logo
                Text(
                  'HORMUZ',
                  style: GoogleFonts.bangers(
                    fontSize: 64,
                    color: Colors.orangeAccent,
                    letterSpacing: 6,
                    shadows: const [
                      Shadow(color: Colors.black, blurRadius: 12, offset: Offset(2, 3)),
                    ],
                  ),
                ),
                Text(
                  'DEFENDER',
                  style: GoogleFonts.bangers(
                    fontSize: 40,
                    color: Colors.cyanAccent,
                    letterSpacing: 10,
                  ),
                ),
                const SizedBox(height: 24),
                // Ship silhouette divider
                const _ShipDivider(),
                const SizedBox(height: 48),
                // Tap to start (pulsing)
                AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, __) => Opacity(
                    opacity: 0.4 + _pulse.value * 0.6,
                    child: Text(
                      '▶  TAP TO START',
                      style: GoogleFonts.roboto(
                        fontSize: 22,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 60),
                Text(
                  'Defend the Strait',
                  style: GoogleFonts.roboto(
                    color: Colors.white38,
                    fontSize: 14,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ShipDivider extends StatelessWidget {
  const _ShipDivider();
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(width: 60, height: 1, color: Colors.white24),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text('⚓', style: TextStyle(fontSize: 24)),
        ),
        Container(width: 60, height: 1, color: Colors.white24),
      ],
    );
  }
}

class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x221A5276)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (int i = 0; i < 8; i++) {
      final path = Path();
      final y = size.height * 0.1 + i * size.height * 0.12;
      path.moveTo(0, y);
      for (double x = 0; x <= size.width; x += 4) {
        path.lineTo(x, y + 6 * (0.5 - (x / size.width).abs() * 0.2));
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
