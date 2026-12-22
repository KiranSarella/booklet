import 'package:flutter/material.dart';

class FolderIcon extends StatelessWidget {
  const FolderIcon({super.key, this.size = 24, this.create = false});

  final double size;
  final bool create;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _FolderPainter(
        dark: Theme.of(context).brightness == Brightness.dark,
        create: create,
      ),
    ),
  );
}

class _FolderPainter extends CustomPainter {
  const _FolderPainter({required this.dark, required this.create});

  final bool dark;
  final bool create;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final back = Path()
      ..moveTo(1, 5)
      ..quadraticBezierTo(1, 3, 3, 3)
      ..lineTo(8, 3)
      ..cubicTo(10, 3, 10, 5.5, 12, 5.5)
      ..lineTo(21, 5.5)
      ..quadraticBezierTo(23, 5.5, 23, 7.5)
      ..lineTo(23, 19)
      ..lineTo(3, 20)
      ..quadraticBezierTo(1, 20, 1, 18)
      ..close();
    canvas.drawPath(
      back,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff83526e), Color(0xff4a2541)],
        ).createShader(const Rect.fromLTRB(1, 3, 23, 12)),
    );

    // A sheet peeking out separates the back tab from the rounded front.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(3, 7, 21, 16),
        const Radius.circular(1),
      ),
      Paint()..color = const Color(0xfffff3ea),
    );
    const front = Rect.fromLTRB(1, 8.5, 23, 20.5);
    final flap = RRect.fromRectAndRadius(front, const Radius.circular(2));
    canvas.drawRRect(
      flap.shift(const Offset(0, 1)),
      Paint()..color = const Color(0xffa43816),
    );
    canvas.drawRRect(
      flap,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xffff914d),
            dark ? const Color(0xffff6b31) : const Color(0xffe95420),
          ],
        ).createShader(front),
    );
    canvas.drawLine(
      const Offset(3, 9),
      const Offset(21, 9),
      Paint()
        ..color = const Color(0xffffb17c)
        ..strokeWidth = 1,
    );
    if (create) {
      final plus = Paint()
        ..color = const Color(0xff502039)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(12, 12), const Offset(12, 18), plus);
      canvas.drawLine(const Offset(9, 15), const Offset(15, 15), plus);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FolderPainter oldDelegate) =>
      dark != oldDelegate.dark || create != oldDelegate.create;
}
