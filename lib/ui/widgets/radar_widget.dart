import 'dart:math' as math;
import 'package:flutter/material.dart';

class RadarWidget extends StatelessWidget {
  final List<Map<String, dynamic>> obstacles;

  const RadarWidget({super.key, required this.obstacles});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: SizedBox(
        height: 155,
        width: double.infinity,
        child: CustomPaint(painter: _RadarPainter(obstacles)),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<Map<String, dynamic>> obstacles;
  const _RadarPainter(this.obstacles);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF040711));
    final cx = size.width / 2;
    final cy = size.height * 0.86;
    final mr = math.min(size.width, size.height) * 0.74;
    final ringPaint = Paint()
      ..color = const Color(0x3322D3EE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (int i = 1; i <= 4; ++i) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: mr * i / 4),
        math.pi,
        math.pi,
        false,
        ringPaint,
      );
    }
    final cone = Path()
      ..moveTo(cx, cy)
      ..arcTo(
        Rect.fromCircle(center: Offset(cx, cy), radius: mr),
        -math.pi / 2 - math.pi / 12,
        math.pi / 6,
        false,
      )
      ..close();
    canvas.drawPath(cone, Paint()..color = const Color(0x1822D3EE));

    for (final o in obstacles) {
      final dm = o['distance_m'] is num ? (o['distance_m'] as num).toDouble() : 2.0;
      final r = math.min(4.0, math.max(0.2, dm)) * (mr / 4.0);
      final lane = (o['lane'] ?? 'center').toString();
      final ang = lane == 'left' ? -0.45 : (lane == 'right' ? 0.45 : 0.0);
      final px = cx + math.sin(ang) * r;
      final py = cy - math.cos(ang) * r;
      final color = o['is_emergency'] == true ? const Color(0xFFEF4444) : const Color(0xFFF59E0B);
      canvas.drawCircle(Offset(px, py), 5.5, Paint()..color = color);
    }
    canvas.drawCircle(Offset(cx, cy), 6, Paint()..color = const Color(0xFF22D3EE));
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) => oldDelegate.obstacles != obstacles;
}
