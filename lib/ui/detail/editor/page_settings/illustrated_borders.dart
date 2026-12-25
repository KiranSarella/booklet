part of 'page_border_painter.dart';

extension _IllustratedBorders on PageBorderPainter {
  static const _outline = Color(0xff122339),
      _blue = Color(0xff196bcc),
      _yellow = Color(0xffffb72d),
      _coral = Color(0xffef5044),
      _aqua = Color(0xff39bbc4);
  void _shape(Canvas c, Path path, Color color, [double edge = 0]) {
    c.drawPath(path, Paint()..color = color);
    if (edge > 0) c.drawPath(path, _line(_outline, edge));
  }

  void _oval(
    Canvas c,
    double x,
    double y,
    double rx,
    double ry,
    Color color, [
    double edge = 0,
  ]) {
    _shape(
      c,
      Path()..addOval(
        Rect.fromCenter(center: Offset(x, y), width: 2 * rx, height: 2 * ry),
      ),
      color,
      edge,
    );
  }

  void _donald(Canvas c, Size s) {
    final rect = Offset.zero & s;
    c.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(15), const Radius.circular(22)),
      _line(_blue, 4),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(20), const Radius.circular(17)),
      _line(_yellow, 1.6),
    );
    for (int i = 0; i < 4; i++) {
      c.save();
      _corner(c, s, i);
      c.translate(24, 24);
      c.drawCircle(Offset.zero, 13, _line(Colors.white, 8));
      for (int j = 0; j < 4; j++) {
        c.rotate(pi / 2);
        c.drawArc(
          const Rect.fromLTWH(-13, -13, 26, 26),
          .38,
          .81,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8
            ..color = _coral,
        );
      }
      for (final r in [9.0, 17.0]) {
        c.drawCircle(Offset.zero, r, _line(_outline, .95));
      }
      c.restore();
    }
    c.save();
    c.translate(s.width / 2, 30);
    _shape(
      c,
      Path()
        ..moveTo(-12, -21)
        ..quadraticBezierTo(-29, -19, -34, -9)
        ..lineTo(-26, -10)
        ..lineTo(-28, -6)
        ..lineTo(-9, -15),
      _outline,
    );
    _oval(c, 0, 0, 19, 18, Colors.white, 1.5);
    _shape(
      c,
      Path()
        ..moveTo(-13, -11)
        ..cubicTo(-38, -26, 5, -34, 17, -22)
        ..quadraticBezierTo(23, -14, 11, -10)
        ..close(),
      _blue,
      1.6,
    );
    _oval(c, 0, -14, 15, 3.6, _outline);
    for (final sign in [-1.0, 1.0]) {
      c.save();
      c.scale(sign, 1);
      _oval(c, 6, -3, 6.4, 10.3, const Color(0xffddf7ff), 1.25);
      _oval(c, 4, 0, 2.55, 5, _outline);
      _dot(c, 4, -2, 1, Colors.white);
      _shape(
        c,
        Path()
          ..moveTo(0, 22)
          ..quadraticBezierTo(18, 10, 16, 26)
          ..quadraticBezierTo(16, 33, 0, 24),
        _coral,
        1.4,
      );
      c.restore();
    }
    _oval(c, 0, 23, 4, 4, _coral, 1);
    _shape(
      c,
      Path()
        ..moveTo(-16, 8)
        ..quadraticBezierTo(0, 34, 16, 8)
        ..close(),
      _yellow,
      1.4,
    );
    _shape(
      c,
      Path()
        ..moveTo(-11, 10)
        ..quadraticBezierTo(0, 27, 11, 10),
      _outline,
    );
    _oval(c, 0, 15, 5, 2, _coral);
    _shape(
      c,
      Path()
        ..moveTo(-19, 3)
        ..cubicTo(-11, 8, -6, 0, 0, 3)
        ..cubicTo(6, 0, 13, 7, 19, 2)
        ..cubicTo(22, 10, -1, 19, -19, 7)
        ..close(),
      _yellow,
      1.35,
    );
    c.restore();
    c.save();
    c.translate(s.width / 2, s.height - 24);
    final anchor = _line(_blue, 3.6);
    c.drawCircle(const Offset(0, -12), 4, anchor);
    c.drawLine(const Offset(0, -8), const Offset(0, 14), anchor);
    c.drawLine(const Offset(-8, -4), const Offset(8, -4), anchor);
    c.drawPath(
      Path()
        ..moveTo(-15, 3)
        ..quadraticBezierTo(0, 27, 15, 3),
      anchor,
    );
    c.restore();
  }

  void _mechanical(Canvas c, Size s) {
    const steel = LinearGradient(
      colors: [
        Color(0xff596878),
        Color(0xffe1ebef),
        Color(0xff8898a7),
        Color(0xff4c5d6e),
      ],
    );
    final rect = Offset.zero & s;
    c.drawRect(rect.deflate(15), _line(const Color(0xff536071), 10));
    c.drawRect(rect.deflate(15), _line(const Color(0xffacb8c1), 6));
    for (int i = 0; i < 4; i++) {
      c.save();
      _corner(c, s, i);
      c.translate(17, 17);
      for (final p in const [Offset.zero, Offset(80, -2), Offset(-2, 80)]) {
        c.save();
        c.translate(p.dx, p.dy);
        c.rotate(i * .75);
        final r = p == Offset.zero ? 10.0 : 5.5;
        c.drawCircle(
          Offset.zero,
          r,
          Paint()
            ..shader = steel.createShader(
              Rect.fromCircle(center: Offset.zero, radius: r),
            ),
        );
        c.drawCircle(Offset.zero, r, _line(_outline, 1));
        for (int j = 0; j < 2; j++) {
          c.rotate(pi / 2);
          c.drawLine(
            Offset(-r * .55, 0),
            Offset(r * .55, 0),
            _line(_outline, 1.7),
          );
        }
        c.restore();
      }
      c.translate(24, 24);
      c.scale(.81);
      c.rotate(pi / 4);
      final wrench = Path()
        ..moveTo(-5, 14)
        ..cubicTo(-17, 22, -9, 35, 0, 34)
        ..cubicTo(10, 34, 15, 21, 5, 14)
        ..lineTo(5, -11)
        ..cubicTo(15, -17, 15, -28, 6, -34)
        ..lineTo(6, -22)
        ..lineTo(0, -18)
        ..lineTo(-6, -22)
        ..lineTo(-6, -34)
        ..cubicTo(-15, -28, -15, -17, -5, -11)
        ..close();
      final cut = Path.combine(
        PathOperation.difference,
        wrench,
        Path()..addPolygon([
          for (int k = 0; k < 6; k++)
            const Offset(0, 24) + Offset.fromDirection(k * pi / 3, 5.5),
        ], true),
      );
      c.drawPath(cut, Paint()..shader = steel.createShader(cut.getBounds()));
      c.drawPath(cut, _line(_outline, 1.25));
      c.drawLine(
        const Offset(0, -10),
        const Offset(0, 12),
        _line(const Color(0xff516580), 2),
      );
      c.restore();
    }
  }

  void _birds(Canvas c, Size s) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & s).deflate(15),
        const Radius.circular(28),
      ),
      _line(const Color(0xff98815c), 1.7),
    );
    for (int i = 0; i < 4; i++) {
      c.save();
      c.translate(i.isOdd ? s.width : 0, i >= 2 ? s.height - 66 : 0);
      if (i.isOdd) c.scale(-1, 1);
      c.drawPath(
        Path()
          ..moveTo(14, 60)
          ..quadraticBezierTo(51, 44, 110, 52),
        _line(const Color(0xff85562c), 3),
      );
      _leaf(c, 84, 50, -.53, 30, false);
      _leaf(c, 97, 50, .23, 25, false);
      c.translate(39, 33);
      final color = [
        _blue,
        const Color(0xff168a74),
        const Color(0xffa16442),
        dark ? const Color(0xff52678a) : const Color(0xff262d44),
      ][i];
      if (i == 2) {
        for (final sign in [-1.0, 1.0]) {
          c.save();
          c.scale(sign, 1);
          _shape(
            c,
            Path()
              ..moveTo(6, -13)
              ..lineTo(17, -24)
              ..lineTo(16, -5),
            color,
          );
          c.restore();
        }
        _oval(c, 0, 0, 18, 19, color);
        _oval(c, 0, 8, 13, 10, const Color(0xffeab577));
        for (final x in [-7.0, 7.0]) {
          _dot(c, x, -5, 8, Colors.white);
          _dot(c, x, -5, 5, _yellow);
          _dot(c, x, -5, 3, _outline);
        }
        _shape(
          c,
          Path()
            ..moveTo(-4, 2)
            ..lineTo(0, 8)
            ..lineTo(4, 2),
          _yellow,
        );
      } else {
        _shape(
          c,
          Path()
            ..moveTo(-8, 3)
            ..lineTo(-31, 16)
            ..lineTo(-16, 15)
            ..lineTo(-24, 21)
            ..lineTo(2, 12),
          color,
        );
        _oval(c, 0, 2, 17, 15, color);
        _oval(c, 5, 5, 12, 11, i == 0 ? _coral : _ThemedBorders._cream);
        _dot(c, 9, -10, 12, color);
        if (i == 0) {
          _shape(
            c,
            Path()
              ..moveTo(6, -18)
              ..lineTo(-6, -26)
              ..lineTo(0, -11),
            color,
          );
        }
        if (i == 1) _oval(c, 14, -8, 7, 8, Colors.white);
        _shape(
          c,
          Path()
            ..moveTo(18, -13)
            ..quadraticBezierTo(
              i == 3 ? 49 : 30,
              -14,
              i == 3 ? 46 : 28,
              i == 0 ? -8 : 0,
            )
            ..lineTo(19, -5),
          _yellow,
        );
        if (i == 3) _dot(c, 12, -12, 4.2, _yellow);
        _dot(c, 12, -12, 3, _outline);
        _dot(c, 13, -13, 1, Colors.white);
        final wing = Path()
          ..moveTo(4, 5)
          ..quadraticBezierTo(-6, -13, -20, 9)
          ..quadraticBezierTo(-3, 15, 4, 5);
        c.drawPath(
          wing,
          _shade(wing.getBounds(), i == 1 ? _yellow : _aqua, color),
        );
      }
      c.restore();
    }
  }

  void _ocean(Canvas c, Size s) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & s).deflate(16),
        const Radius.circular(38),
      ),
      _line(_aqua, 2),
    );
    for (int i = 0; i < 4; i++) {
      c.save();
      c.translate(i.isOdd ? s.width - 32 : 32, i >= 2 ? s.height - 31 : 30);
      if (i.isOdd) c.scale(-1, 1);
      for (final (x, y, r) in const [
        (39.0, -9.0, 4.0),
        (50.0, -17.0, 2.0),
        (57.0, -5.0, 3.0),
      ]) {
        c.drawCircle(Offset(x, y), r, _line(_aqua, 1.2));
      }
      switch (i) {
        case 0:
          _shape(
            c,
            Path()
              ..moveTo(-10, 0)
              ..lineTo(-25, -12)
              ..lineTo(-25, 12),
            _coral,
            1,
          );
          _oval(c, 3, 0, 21, 14, _coral, 1);
          c.save();
          c.clipPath(Path()..addOval(const Rect.fromLTWH(-18, -14, 42, 28)));
          for (final x in [-9.0, 6.0]) {
            c.drawPath(
              Path()
                ..moveTo(x, -15)
                ..quadraticBezierTo(x - 8, 0, x, 15),
              _line(Colors.white, 5),
            );
          }
          c.restore();
          _dot(c, 15, -3, 3, _outline);
        case 1:
          const green = Color(0xff48aa89);
          for (final x in [-12.0, 10.0]) {
            for (final y in [-13.0, 13.0]) {
              _oval(c, x, y, 5, 9, green);
            }
          }
          _oval(c, 20, 0, 10, 8, green);
          _dot(c, 24, -2, 2, _outline);
          _oval(c, -3, 0, 19, 15, const Color(0xff206853), 2);
          _shape(
            c,
            Path()..addPolygon([
              for (int j = 0; j < 6; j++)
                const Offset(-3, 0) + Offset.fromDirection(j * pi / 3, 10),
            ], true),
            const Color(0xff89bf65),
          );
        case 2:
          const purple = Color(0xff9561b8);
          for (int j = -2; j <= 2; j++) {
            c.drawPath(
              Path()
                ..moveTo(j * 5, 3)
                ..cubicTo(j * 6, 23, j * 13, 21, j * 11, 12),
              _line(purple, 5),
            );
          }
          _oval(c, 0, -5, 18, 17, purple);
          for (final x in [-7.0, 7.0]) {
            _dot(c, x, -5, 4, Colors.white);
            _dot(c, x, -5, 2, _outline);
          }
          c.drawArc(
            const Rect.fromLTWH(-4, -2, 8, 6),
            0,
            pi,
            false,
            _line(_outline, 1.5),
          );
        default:
          _shape(
            c,
            Path()
              ..moveTo(-22, -4)
              ..quadraticBezierTo(-21, -14, -30, -14)
              ..quadraticBezierTo(-30, 2, -15, 3)
              ..lineTo(-13, -14)
              ..quadraticBezierTo(-20, -12, -22, -4),
            _blue,
          );
          _oval(c, 3, 2, 22, 15, _blue);
          _oval(c, 6, 10, 16, 6, const Color(0xffa4def2));
          _dot(c, 14, 0, 2.5, _outline);
          for (final d in [-1.0, 1.0]) {
            c.drawPath(
              Path()
                ..moveTo(2, -14)
                ..quadraticBezierTo(2, -29, 2 + d * 9, -22),
              _line(_aqua, 2),
            );
          }
      }
      c.restore();
    }
  }

  void _sciFi(Canvas c, Size s) {
    final cyan = dark ? const Color(0xff61f5ff) : const Color(0xff00899f);
    for (int i = 0; i < 4; i++) {
      final rect = Offset.zero & s;
      final p = [
        rect.topLeft,
        rect.topRight,
        rect.bottomRight,
        rect.bottomLeft,
      ][i];
      final length = i.isEven ? s.width : s.height;
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(i * pi / 2);
      final rail = Path()
        ..moveTo(12, 40)
        ..lineTo(40, 12)
        ..lineTo(length - 40, 12);
      c.drawPath(rail, _line(_outline, 7));
      c.drawPath(rail, _line(cyan, 1.4));
      _shape(
        c,
        Path()
          ..moveTo(18, 56)
          ..lineTo(18, 43)
          ..lineTo(43, 18)
          ..lineTo(97, 18)
          ..lineTo(81, 31)
          ..lineTo(48, 31)
          ..close(),
        _outline,
      );
      for (int j = 0; j < 4; j++) {
        c.drawLine(
          Offset(53 + j * 8, 22),
          Offset(48 + j * 8, 27),
          _line(cyan, 2),
        );
      }
      c.drawPath(
        Path()
          ..moveTo(94, 28)
          ..lineTo(104, 18)
          ..lineTo(length - 64, 18)
          ..lineTo(length - 50, 32),
        _line(cyan, 1.5),
      );
      _dot(c, length - 50, 32, 3, cyan);
      _orb(c, 31, 31, 6, Colors.white, cyan);
      c.restore();
    }
    c.save();
    c.translate(s.width / 2, 30);
    c.rotate(-.35);
    _orb(c, 0, 0, 21, const Color(0xffc7fbff), const Color(0xff6444c0));
    const orbit = Rect.fromLTWH(-43, -9, 86, 18);
    c.drawArc(orbit, -1, pi + 2, false, _line(cyan, 3));
    _dot(c, 36, -5, 4, _yellow);
    c.restore();
  }
}
