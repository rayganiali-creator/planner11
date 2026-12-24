import 'package:flutter/material.dart';

import 'tokens.dart';
import 'widgets.dart';

/// A paper glider for an open day and a seal for a completed list.
class DayStatus extends StatelessWidget {
  const DayStatus(this.title, this.detail, {super.key, this.complete = false});
  final String title, detail;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final p = context.rp;
    final color = complete ? p.okInk : p.primary;
    return AppCard(
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : RpMotion.slow,
            curve: Curves.easeOutCubic,
            builder: (_, value, child) => Transform.translate(
              offset: Offset(-12 * (1 - value), 7 * (1 - value)),
              child: child,
            ),
            child: CustomPaint(
              size: const Size(160, 84),
              painter: _StatusArt(
                color,
                complete ? p.okSoft : p.primarySoft,
                p.gold,
                complete,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: rpText(RpType.title, weight: 800, color: p.text),
          ),
          const SizedBox(height: 5),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: rpText(RpType.body, weight: 500, color: p.muted),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _StatusArt extends CustomPainter {
  const _StatusArt(this.ink, this.soft, this.gold, this.complete);
  final Color ink, soft, gold;
  final bool complete;

  @override
  void paint(Canvas c, Size size) {
    final brush = Paint();
    c.drawCircle(const Offset(80, 42), 39, brush..color = soft);
    for (final point in const [
      Offset(29, 26),
      Offset(132, 56),
      Offset(118, 12),
    ]) {
      c.save();
      c.translate(point.dx, point.dy);
      c.drawPath(
        Path()
          ..moveTo(0, -7)
          ..lineTo(2, -2)
          ..lineTo(7, 0)
          ..lineTo(2, 2)
          ..lineTo(0, 7)
          ..lineTo(-2, 2)
          ..lineTo(-7, 0)
          ..lineTo(-2, -2)
          ..close(),
        brush..color = gold,
      );
      c.restore();
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = ink;
    if (complete) {
      c.drawCircle(const Offset(80, 42), 29, brush..color = ink);
      c.drawPath(
        Path()
          ..moveTo(66, 42)
          ..lineTo(76, 52)
          ..lineTo(95, 32),
        stroke
          ..color = soft
          ..strokeWidth = 6,
      );
      return;
    }
    final trail = Path()
      ..moveTo(6, 72)
      ..cubicTo(54, 86, 53, 42, 35, 54)
      ..cubicTo(19, 69, 59, 77, 73, 48);
    for (final m in trail.computeMetrics()) {
      for (double x = 0; x < m.length; x += 7) {
        c.drawPath(m.extractPath(x, x + 3), stroke..strokeWidth = 1.7);
      }
    }
    c.drawPath(
      Path()
        ..moveTo(43, 33)
        ..lineTo(111, 14)
        ..lineTo(93, 68)
        ..lineTo(72, 49)
        ..lineTo(67, 43)
        ..close(),
      brush..color = ink,
    );
    c.drawPath(
      Path()
        ..moveTo(67, 43)
        ..lineTo(111, 14)
        ..lineTo(74, 49)
        ..lineTo(70, 62)
        ..close(),
      brush..color = Color.lerp(ink, soft, .68)!,
    );
    c.drawPath(
      Path()
        ..moveTo(70, 62)
        ..lineTo(74, 49)
        ..lineTo(81, 56)
        ..close(),
      brush..color = Color.lerp(ink, soft, .25)!,
    );
  }

  @override
  bool shouldRepaint(_StatusArt old) =>
      old.complete != complete ||
      old.ink != ink ||
      old.soft != soft ||
      old.gold != gold;
}
