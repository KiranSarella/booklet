import 'package:flutter/material.dart';

const _folderCurve = Curves.easeInOutCubic;

Duration _folderDuration(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 180);

class FolderDisclosureArrow extends StatelessWidget {
  const FolderDisclosureArrow({
    super.key,
    required this.expanded,
    this.size,
    this.color,
  });

  final bool expanded;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final quarterTurn = Directionality.of(context) == TextDirection.rtl
        ? -0.25
        : 0.25;
    return AnimatedRotation(
      turns: expanded ? quarterTurn : 0,
      duration: _folderDuration(context),
      curve: _folderCurve,
      child: Icon(Icons.chevron_right, size: size, color: color),
    );
  }
}

class FolderIcon extends StatelessWidget {
  const FolderIcon({
    super.key,
    this.size = 24,
    this.create = false,
    this.expanded = false,
  });

  final double size;
  final bool create;

  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final target = expanded ? 1.0 : 0.0;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: target, end: target),
      duration: _folderDuration(context),
      curve: _folderCurve,
      builder: (context, openness, _) => CustomPaint(
        size: Size.square(size),
        painter: _FolderPainter(
          dark: Theme.of(context).brightness == Brightness.dark,
          create: create,
          openness: openness,
        ),
      ),
    );
  }
}

class _FolderPainter extends CustomPainter {
  const _FolderPainter({
    required this.dark,
    required this.create,
    required this.openness,
  });

  final bool dark;
  final bool create;
  final double openness;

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
        Rect.fromLTRB(3, 9 - 2 * openness, 20, 17),
        const Radius.circular(1),
      ),
      Paint()..color = const Color(0xfffff5d9),
    );
    // Keep the lower hinge fixed as the lip swings out and reveals the paper.
    final dx = 2.5 * openness;
    final top = 7 + 5 * openness;
    final flap = Path()
      ..moveTo(1, 18.5)
      ..lineTo(1 + dx, top + 1.5)
      ..quadraticBezierTo(1 + dx, top, 3 + dx, top)
      ..lineTo(19.5 + dx, top)
      ..quadraticBezierTo(21 + dx, top, 21 + dx, top + 2)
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
      Offset(3 + dx, top + 0.5),
      Offset(19.5 + dx, top + 0.5),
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
      openness != oldDelegate.openness ||
      dark != oldDelegate.dark ||
      create != oldDelegate.create;
}
