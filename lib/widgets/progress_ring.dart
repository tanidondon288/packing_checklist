import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_design.dart';

/// 完了した割合を、円グラフと「42%」のようなパーセントで表示する。
///
/// すべて完了すると、色が緑に変わる。
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.done,
    required this.total,
    this.size = 56,
  });

  final int done;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : done / total;
    // 切り捨てにして、すべて完了するまでは 100% と表示しない。
    final percent = (ratio * 100).floor();
    final isComplete = total > 0 && done == total;
    // 割合が増えるにつれて、青→青緑→緑と少しずつ色が変わる。
    final design = AppDesign.of(context);
    final color = isComplete ? design.complete : design.progressColor(ratio);

    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(
          ratio: ratio,
          color: color,
          trackColor: design.track ?? design.separator,
        ),
        child: Center(
          child: isComplete
              ? Icon(Icons.check_rounded, color: color, size: size * 0.45)
              : Text(
                  '$percent%',
                  style: TextStyle(
                    color: color,
                    fontSize: size * 0.24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }
}

/// 円の下地と、完了した割合の弧を描く。
class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.ratio,
    required this.color,
    required this.trackColor,
  });

  final double ratio;
  final Color color;

  /// 円の下地の色。
  final Color trackColor;

  static const double _strokeWidth = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_strokeWidth / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = trackColor);
    if (ratio > 0) {
      // 12時の位置から時計回りに描く。
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * ratio,
        false,
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.ratio != ratio ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}
