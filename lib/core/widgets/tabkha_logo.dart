import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The Tabkha pot mark (steaming pot with a heart), drawn in code.
class TabkhaLogo extends StatelessWidget {
  const TabkhaLogo({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: PotPainter()),
      );
}

class PotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 36, size.height / 36);
    final steam = Paint()
      ..color = AppColors.saffron
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.2;
    for (final p in [const Offset(12, 2), const Offset(18, 1), const Offset(24, 2)]) {
      canvas.drawPath(
        Path()
          ..moveTo(p.dx, p.dy)
          ..relativeCubicTo(0, 2, -2, 3, -2, 5)
          ..relativeCubicTo(0, 2, 2, 3, 2, 5),
        steam,
      );
    }
    canvas.drawCircle(const Offset(18, 14), 2.6, Paint()..color = AppColors.saffron);

    final green = Paint()..color = AppColors.herb;
    canvas.drawPath(
      Path()
        ..moveTo(9, 17)
        ..relativeLineTo(18, 0)
        ..relativeCubicTo(1.2, 0, 2.2, 1, 2.2, 2)
        ..lineTo(6.8, 19)
        ..relativeCubicTo(0, -1, 1, -2, 2.2, -2)
        ..close(),
      green,
    );
    canvas.drawPath(
      Path()
        ..moveTo(7, 20)
        ..relativeLineTo(22, 0)
        ..relativeCubicTo(0, 0, -0.6, 13, -11, 13)
        ..cubicTo(7.6, 33, 7, 20, 7, 20)
        ..close(),
      green,
    );
    canvas.drawPath(
      Path()
        ..moveTo(18, 30)
        ..cubicTo(12.5, 26, 13.5, 21.8, 16.5, 22.2)
        ..cubicTo(17.3, 22.3, 17.8, 22.9, 18, 23.5)
        ..cubicTo(18.2, 22.9, 18.7, 22.3, 19.5, 22.2)
        ..cubicTo(22.5, 21.8, 23.5, 26, 18, 30)
        ..close(),
      Paint()..color = AppColors.mint,
    );

    final handle = Paint()
      ..color = AppColors.herb
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.2;
    canvas.drawPath(
      Path()
        ..moveTo(7, 22)
        ..lineTo(4, 22)
        ..relativeCubicTo(-1.2, 0, -2.2, 1, -2.2, 2.2)
        ..relativeCubicTo(0, 1.2, 1, 2.2, 2.2, 2.2)
        ..relativeLineTo(3, 0),
      handle,
    );
    canvas.drawPath(
      Path()
        ..moveTo(29, 22)
        ..lineTo(32, 22)
        ..relativeCubicTo(1.2, 0, 2.2, 1, 2.2, 2.2)
        ..relativeCubicTo(0, 1.2, -1, 2.2, -2.2, 2.2)
        ..relativeLineTo(-3, 0),
      handle,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
