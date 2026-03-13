import 'dart:math';
import 'package:flutter/material.dart';

class _Star {
  final double angle;
  final double timeOffset;
  final double size;
  final double baseOpacity;
  final double speed;
  final double rotationSpeed;
  final double initialRotation;
  final int points;
  final int colorIndex;

  _Star({
    required this.angle,
    required this.timeOffset,
    required this.size,
    required this.baseOpacity,
    required this.speed,
    required this.rotationSpeed,
    required this.initialRotation,
    required this.points,
    required this.colorIndex,
  });
}

class StarParticleBackground extends StatefulWidget {
  final double height;
  final bool compact;

  const StarParticleBackground({
    super.key,
    this.height = 280,
    this.compact = false,
  });

  @override
  State<StarParticleBackground> createState() => _StarParticleBackgroundState();
}

class _StarParticleBackgroundState extends State<StarParticleBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<_Star> _stars;
  final _random = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    _stars = _generateStars();
  }

  List<_Star> _generateStars() {
    final count = widget.compact ? 14 : 35;
    return List.generate(count, (i) => _createStar(i, count));
  }

  _Star _createStar(int index, int total) {
    return _Star(
      angle: _random.nextDouble() * 2 * pi,
      timeOffset: index / total + _random.nextDouble() * 0.1,
      size: widget.compact
          ? _random.nextDouble() * 3.5 + 1.5
          : _random.nextDouble() * 7 + 2.5,
      baseOpacity: _random.nextDouble() * 0.55 + 0.2,
      speed: _random.nextDouble() * 0.4 + 0.6,
      rotationSpeed: (_random.nextDouble() - 0.5) * 4,
      initialRotation: _random.nextDouble() * 2 * pi,
      points: [4, 4, 5, 5, 6][_random.nextInt(5)],
      colorIndex: _random.nextInt(5),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _StarParticlePainter(
            stars: _stars,
            progress: _controller.value,
            compact: widget.compact,
          ),
          size: Size.infinite,
        );
      },
    );

    return SizedBox(
      height: widget.height,
      child: child,
    );
  }
}

const _starColors = [
  Color(0xFFFFD700),
  Color(0xFFFFA500),
  Color(0xFFFFE4B5),
  Color(0xFFFFF8DC),
  Color(0xFFFFCC00),
];

class _StarParticlePainter extends CustomPainter {
  final List<_Star> stars;
  final double progress;
  final bool compact;

  _StarParticlePainter({
    required this.stars,
    required this.progress,
    required this.compact,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.38;
    final maxRadius = size.width * 0.55;

    for (final star in stars) {
      // Each star has its own evenly-distributed time offset so they never
      // all reset at the same moment.
      final t = (progress * star.speed + star.timeOffset) % 1.0;

      final dist = t * maxRadius;
      final x = cx + cos(star.angle) * dist;
      final y = cy + sin(star.angle) * dist * 0.75;

      // Smooth ease-in (first 20%) and ease-out (last 25%) using sine curves
      // so the transition from 1.0→0.0 is invisible.
      double fade;
      if (t < 0.2) {
        fade = 0.5 - 0.5 * cos(pi * t / 0.2);
      } else if (t > 0.75) {
        fade = 0.5 + 0.5 * cos(pi * (t - 0.75) / 0.25);
      } else {
        fade = 1.0;
      }

      final pulse = 0.7 + 0.3 * sin(progress * 2 * pi * star.speed * 5);
      final opacity = (star.baseOpacity * fade * pulse).clamp(0.0, 1.0);

      if (opacity < 0.01) continue;

      final rotation = star.initialRotation + progress * 2 * pi * star.rotationSpeed;
      final scaledSize = star.size * (0.4 + t * 0.6);

      final paint = Paint()
        ..color = _starColors[star.colorIndex].withOpacity(opacity)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rotation);
      _drawStar(canvas, scaledSize, star.points, paint);
      canvas.restore();
    }
  }

  void _drawStar(Canvas canvas, double radius, int points, Paint paint) {
    final path = Path();
    final innerRadius = radius * 0.42;
    final totalPoints = points * 2;

    for (int i = 0; i < totalPoints; i++) {
      final angle = (i * pi / points) - pi / 2;
      final r = i.isEven ? radius : innerRadius;
      final px = r * cos(angle);
      final py = r * sin(angle);
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _StarParticlePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
