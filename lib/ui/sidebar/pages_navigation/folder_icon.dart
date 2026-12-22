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
      ..lineTo(19, 5.5)
      ..quadraticBezierTo(21, 5.5, 21, 7.5)
      ..lineTo(21, 19)
      ..lineTo(3, 20)
      ..quadraticBezierTo(1, 20, 1, 18)
      ..close();
    canvas.drawPath(
      back,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffffb633), Color(0xffb45309)],
        ).createShader(const Rect.fromLTRB(1, 3, 21, 12)),
    );

    // A sheet peeking out separates the back tab from the tilted front.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(3, 7, 20, 16),
        const Radius.circular(1),
      ),
      Paint()..color = const Color(0xfffff5d9),
    );
    final flap = Path()
      ..moveTo(1, 18.5)
      ..lineTo(3, 10.5)
      ..quadraticBezierTo(3.4, 9, 5, 9)
      ..lineTo(21.5, 9)
      ..quadraticBezierTo(23.5, 9, 23, 11)
      ..lineTo(21, 19)
      ..quadraticBezierTo(20.6, 20.5, 19, 20.5)
      ..lineTo(3, 20.5)
      ..quadraticBezierTo(0.5, 20.5, 1, 18.5)
      ..close();
    canvas.drawPath(
      flap.shift(const Offset(0, 1)),
      Paint()..color = const Color(0xffa84a08),
    );
    canvas.drawPath(
      flap,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xffffe68b),
            const Color(0xffffc337),
            dark ? const Color(0xffffa321) : const Color(0xffec8207),
          ],
        ).createShader(flap.getBounds()),
    );
    canvas.drawLine(
      const Offset(5, 9.5),
      const Offset(21.5, 9.5),
      Paint()
        ..color = const Color(0xffffefac)
        ..strokeWidth = 1,
    );
    if (create) {
      final plus = Paint()
        ..color = const Color(0xff713709)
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
