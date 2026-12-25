part of 'page_border_painter.dart';

extension _ThemedBorders on PageBorderPainter {
  static const _red = Color(0xffc51b39),
      _navy = Color(0xff132442),
      _pine = Color(0xff16614d),
      _amber = Color(0xffffc04e),
      _cream = Color(0xfffff2c7);
  Paint _shade(Rect bounds, Color light, Color deep) => Paint()
    ..shader = RadialGradient(
      center: const Alignment(-.35, -.45),
      radius: .84,
      colors: [light, deep],
    ).createShader(bounds);
  void _orb(Canvas c, double x, double y, double r, Color light, Color deep) {
    final rect = Rect.fromCircle(center: Offset(x, y), radius: r);
    c.drawOval(rect, _shade(rect, light, deep));
  }

  void _corner(Canvas c, Size size, int index) {
    c.translate(index.isOdd ? size.width : 0, index >= 2 ? size.height : 0);
    c.scale(index.isOdd ? -1 : 1, index >= 2 ? -1 : 1);
  }

  void _web(Canvas c, Size s) {
    final silk = dark ? const Color(0xffb2cfec) : _navy;
    c.drawRect((Offset.zero & s).deflate(13), _line(_red, 3));
    c.drawRect(
      (Offset.zero & s).deflate(18),
      _line(const Color(0xff2b60a2), 1),
    );
    for (int i = 0; i < 4; i++) {
      c.save();
      _corner(c, s, i);
      c.translate(5, 5);
      final web = _line(silk, 1.15);
      for (int j = 0; j < 7; j++) {
        final a = j * pi / 12;
        c.drawLine(
          Offset.zero,
          Offset.fromDirection(a, 113 - 48 * sin(a * 2)),
          web,
        );
        if (j == 0) continue;
        for (double r = 16; r < 70; r += 16) {
          final start = Offset.fromDirection(a - pi / 12, r),
              end = Offset.fromDirection(a, r),
              mid = Offset.fromDirection(a - pi / 24, r * .85);
          c.drawPath(
            Path()
              ..moveTo(start.dx, start.dy)
              ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy),
            web,
          );
        }
      }
      c.restore();
    }
    c.save();
    c.translate(s.width / 2, 28);
    const mask = Rect.fromLTWH(-21, -24, 42, 50);
    c.drawOval(
      mask,
      _shade(mask, const Color(0xffff5756), const Color(0xff940628)),
    );
    c.drawOval(mask, _line(_navy, 2));
    c.save();
    c.clipPath(Path()..addOval(mask));
    for (int i = 0; i < 12; i++) {
      c.drawLine(
        Offset.zero,
        Offset.fromDirection(i * pi / 6, 31),
        _line(_navy, .8),
      );
    }
    for (double r = 7; r < 28; r += 7) {
      c.drawCircle(Offset.zero, r, _line(_navy, .7));
    }
    c.restore();
    for (final sign in [-1.0, 1.0]) {
      c.save();
      c.scale(sign, 1);
      final eye = Path()
        ..moveTo(3, 4)
        ..quadraticBezierTo(10, 0, 17, -10)
        ..cubicTo(19, 7, 10, 14, 3, 4);
      c.drawPath(eye, Paint()..color = Colors.white);
      c.drawPath(eye, _line(_navy, 3));
      c.restore();
    }
    c.restore();
  }

  void _night(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawRect((Offset.zero & s).deflate(12), _line(_navy, 5));
    c.drawRect((Offset.zero & s).deflate(15), _line(_amber, 1));
    final random = Random(7);
    for (double x = 10; x < w - 12;) {
      final width = min(w - 10 - x, 10 + random.nextDouble() * 15);
      final height = 16.0 + random.nextInt(25).toDouble();
      final roof = h - height - 9;
      if (random.nextBool()) {
        c.drawLine(
          Offset(x + width / 2, roof),
          Offset(x + width / 2, roof - 9),
          _line(_navy, 2),
        );
      }
      c.drawRect(
        Rect.fromLTWH(x, roof, width, height),
        Paint()..color = random.nextBool() ? _navy : const Color(0xff263856),
      );
      for (double y = roof + 4; y < h - 14; y += 6) {
        for (double u = x + 3; u < x + width - 2; u += 5) {
          if (random.nextBool()) {
            c.drawRect(Rect.fromLTWH(u, y, 2, 3), Paint()..color = _amber);
          }
        }
      }
      x += width;
    }
    c.save();
    c.translate(w / 2, 28);
    const oval = Rect.fromLTWH(-45, -23, 90, 46);
    c.drawOval(oval, _shade(oval, _cream, _amber));
    c.drawOval(oval, _line(_navy, 3));
    for (final sign in [-1.0, 1.0]) {
      c.save();
      c.scale(sign, 1);
      c.drawPath(
        Path()
          ..moveTo(-.2, -6)
          ..lineTo(3, -6)
          ..lineTo(6, -13)
          ..lineTo(7, -4)
          ..quadraticBezierTo(19, -2, 17, -14)
          ..quadraticBezierTo(33, -12, 39, 1)
          ..quadraticBezierTo(25, -4, 25, 8)
          ..quadraticBezierTo(13, 3, 13, 12)
          ..quadraticBezierTo(5, 7, -.2, 18)
          ..close(),
        Paint()..color = const Color(0xff101323),
      );
      c.restore();
    }
    c.restore();
  }

  void _winter(Canvas c, Size s) {
    final ice = dark ? const Color(0xffb9eaff) : const Color(0xff549ac4);
    c.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & s).deflate(17),
        const Radius.circular(25),
      ),
      _line(ice.withAlpha(145)),
    );
    for (int i = 0; i < 4; i++) {
      c.save();
      _corner(c, s, i);
      for (final (x, y, r) in const [
        (32.0, 32.0, 27.0),
        (79.0, 17.0, 13.0),
        (21.0, 92.0, 15.0),
      ]) {
        c.save();
        c.translate(x, y);
        c.rotate(i * .3);
        c.scale(r / 27);
        final pen = _line(ice, 2);
        for (int k = 0; k < 6; k++) {
          c.rotate(pi / 3);
          c.drawLine(Offset.zero, const Offset(0, 25), pen);
          for (double b = 11; b <= 20; b += 8) {
            c.drawPath(
              Path()
                ..moveTo(-5, b + 4)
                ..lineTo(0, b)
                ..lineTo(5, b + 4),
              pen,
            );
          }
          _dot(c, 0, 25, 2, ice);
        }
        _orb(c, 0, 0, 5, Colors.white, ice);
        c.restore();
      }
      for (final p in const [
        Offset(12, 55),
        Offset(60, 30),
        Offset(35, 72),
        Offset(105, 18),
      ]) {
        _dot(c, p.dx, p.dy, 2, ice);
      }
      c.restore();
    }
  }

  void _garden(Canvas c, Size s) {
    final love = style == PageBorderStyle.roses;
    c.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & s).deflate(16),
        const Radius.circular(26),
      ),
      _line(love ? const Color(0xffd38d87) : gold),
    );
    for (int i = 0; i < 2; i++) {
      c.save();
      if (i == 1) {
        c.translate(s.width, s.height);
        c.rotate(pi);
      }
      for (int side = 0; side < 2; side++) {
        c.save();
        if (side == 1) {
          c.rotate(pi / 2);
          c.scale(1, -1);
        }
        c.drawPath(
          Path()
            ..moveTo(18, 26)
            ..quadraticBezierTo(62, 7, 105, 18)
            ..quadraticBezierTo(132, 27, 145, 12),
          _line(_pine, 1.5),
        );
        for (int j = 0; j < 6; j++) {
          _leaf(
            c,
            29.0 + j * 16,
            18,
            j.isEven ? .53 : -.24,
            38.0 - j * 2,
            false,
          );
        }
        c.restore();
      }
      if (love) {
        _rose(c, 67, 21, 13);
        _rose(c, 21, 67, 14);
        _rose(c, 33, 33, 25);
      } else {
        _orb(c, 20, 56, 15, _amber, const Color(0xffd5580a));
        _orb(c, 34, 30, 23, const Color(0xffffda53), const Color(0xffeb6100));
        _leaf(c, 30, 10, .17, 31, false);
        c.save();
        c.translate(65, 24);
        _dot(c, 0, 0, 18, const Color(0xffeb780a));
        _dot(c, 0, 0, 16, _cream);
        for (int j = 0; j < 10; j++) {
          c.rotate(pi / 5);
          c.drawArc(
            const Rect.fromLTWH(-14, -14, 28, 28),
            .035,
            .55,
            true,
            _shade(
              const Rect.fromLTWH(0, 0, 14, 8),
              _amber,
              const Color(0xffff890e),
            ),
          );
        }
        _dot(c, 0, 0, 2, _cream);
        c.restore();
      }
      c.restore();
    }
    if (love) {
      for (final y in [17.0, s.height - 17]) {
        c.save();
        c.translate(s.width / 2, y);
        for (final x in [-21.0, 21.0, 0.0]) {
          c.save();
          c.translate(x, 0);
          if (x != 0) c.scale(.57);
          final heart = Path()
            ..moveTo(0, 15)
            ..cubicTo(-29, -4, -10, -21, 0, -9)
            ..cubicTo(10, -21, 29, -4, 0, 15);
          c.drawPath(
            heart,
            _shade(
              heart.getBounds(),
              const Color(0xffff8498),
              const Color(0xffa30834),
            ),
          );
          c.drawPath(heart, _line(gold, .9));
          c.restore();
        }
        c.restore();
      }
    }
  }

  void _rose(Canvas c, double x, double y, double r) {
    c.save();
    c.translate(x, y);
    c.scale(r / 24);
    _dot(c, 0, 0, 21, const Color(0xff810d31));
    for (int i = 0; i < 18; i++) {
      c.rotate(2.4);
      final petal = Path()
        ..moveTo(-17, 3)
        ..cubicTo(-33, -14, -7, -32, 12, -19)
        ..quadraticBezierTo(22, -14, 16, -3)
        ..cubicTo(11, -19, -10, -7, -17, 3);
      c.drawPath(
        petal,
        _shade(
          petal.getBounds(),
          const Color(0xffff6580),
          const Color(0xff8b052c),
        ),
      );
      c.drawPath(petal, _line(const Color(0xfffd8598), .7));
      c.scale(.9);
    }
    c.restore();
  }

  void _sprig(Canvas c, double x, double y, double angle) {
    c.save();
    c.translate(x, y);
    c.rotate(angle);
    c.drawLine(Offset.zero, const Offset(73, 0), _line(_pine, 2));
    for (int j = 0; j < 15; j++) {
      for (final sign in [-1.0, 1.0]) {
        final a = j * 4.3;
        c.drawPath(
          Path()
            ..moveTo(a, 0)
            ..quadraticBezierTo(a + 10, sign * 4, a + 16, sign * (12 - j * .5)),
          _line(j.isEven ? _pine : const Color(0xff48865a), 1.9),
        );
      }
    }
    c.restore();
  }

  void _bells(Canvas c, Size s) {
    final w = s.width;
    c.drawRect((Offset.zero & s).deflate(13), _line(gold, 1.2));
    for (int i = 0; i < 4; i++) {
      c.save();
      _corner(c, s, i);
      _sprig(c, 12, 15, .03);
      _sprig(c, 15, 12, pi / 2 - .03);
      _leaf(c, 13, 13, .73, 39, false);
      for (final p in const [Offset(17, 16), Offset(28, 18), Offset(19, 27)]) {
        _orb(
          c,
          p.dx,
          p.dy,
          5,
          const Color(0xffff6365),
          const Color(0xff9b0522),
        );
      }
      c.restore();
    }

    for (int side = 0; side < 2; side++) {
      c.save();
      if (side == 1) {
        c.translate(w, 0);
        c.scale(-1, 1);
      }
      for (int j = 0; j < 2; j++) {
        final x = 19.0 + j * 23, y = 117.0 - j * 49;
        c.drawLine(Offset(x, 13), Offset(x, y), _line(gold, 1));
        c.save();
        c.translate(x, y);
        c.rotate(j == 0 ? .22 : -.19);
        final bell = Path()
          ..moveTo(-15, 12)
          ..cubicTo(-5, 3, -13, -15, 0, -15)
          ..cubicTo(13, -15, 5, 3, 15, 12)
          ..quadraticBezierTo(0, 17, -15, 12);
        _orb(c, 0, 15, 4, _cream, gold);
        c.drawPath(
          bell,
          _shade(
            bell.getBounds(),
            j == 0 ? const Color(0xffff7462) : const Color(0xff69b58e),
            j == 0 ? const Color(0xff910a21) : _pine,
          ),
        );
        c.drawPath(bell, _line(gold, 1.2));
        for (int k = 0; k < 3; k++) {
          c.drawPath(
            Path()
              ..moveTo(-9.0 - k * 2, k * 3.0 + 3)
              ..quadraticBezierTo(0, 7.0 + k * 3, 9.0 + k * 2, k * 3.0 + 3),
            _line(_cream, .95),
          );
        }
        for (int k = -1; k <= 1; k++) {
          c.drawCircle(Offset(k * 5.0, 1), 2.3, _line(_cream, 1));
        }
        c.restore();
      }
      c.restore();
    }
    c.save();
    c.translate(w / 2, 16);
    for (final sign in [-1.0, 1.0]) {
      c.save();
      c.scale(sign, 1);
      final bow = Path()
        ..moveTo(0, 0)
        ..cubicTo(28, -21, 33, 14, 0, 3)
        ..lineTo(17, 20)
        ..lineTo(7, 17)
        ..close();
      c.drawPath(bow, _shade(bow.getBounds(), const Color(0xffff7575), _red));
      c.restore();
    }
    _orb(c, 0, 1, 6, _amber, _red);
    c.restore();
  }

  void _candlelight(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & s).deflate(10),
        const Radius.circular(8),
      ),
      _line(gold, 1.1),
    );
    for (int side = 0; side < 2; side++) {
      c.save();
      if (side == 1) {
        c.translate(w, 0);
        c.scale(-1, 1);
      }
      for (final (x, y, r) in const [
        (21.0, 62.0, 7.0),
        (36.0, 98.0, 10.0),
        (53.0, 40.0, 6.0),
      ]) {
        c.drawLine(Offset(x, 10), Offset(x, y - r), _line(gold, .9));
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x - 3, y - r - 4, 6, 6),
            const Radius.circular(1),
          ),
          Paint()..color = gold,
        );
        final glow = Rect.fromCircle(center: Offset(x, y), radius: r * 2.2);
        c.drawOval(
          glow,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0x99ffba38), Color(0x00ffba38)],
            ).createShader(glow),
        );
        _orb(c, x, y, r, const Color(0xfffffce5), const Color(0xffef9015));
        _dot(c, x - r * .33, y - r * .35, r * .2, Colors.white);
        c.drawCircle(Offset(x, y), r, _line(gold, .65));
      }
      c.restore();
    }
    c.save();
    c.translate(w - 32, h - 12);
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-21, -2, 42, 5),
        const Radius.circular(2),
      ),
      Paint()..color = gold,
    );
    for (int j = 0; j < 2; j++) {
      c.save();
      c.translate(j * 20.0 - 10, 0);
      final y = j == 0 ? -26.0 : -37.0;
      final wax = Rect.fromLTRB(-8, y, 8, 0);
      c.drawRect(
        wax,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xffca872e), _cream, _amber],
          ).createShader(wax),
      );
      c.drawOval(
        Rect.fromCenter(center: Offset(0, y), width: 16, height: 4),
        Paint()..color = _cream,
      );
      c.translate(0, y);
      c.drawPath(
        Path()
          ..moveTo(0, -1)
          ..cubicTo(-9, -5, 0, -11, 0, -17)
          ..cubicTo(1, -12, 10, -5, 0, -1),
        _shade(const Rect.fromLTWH(-5, -16, 10, 16), _amber, _red),
      );
      _dot(c, 0, -5, 2, _cream);
      c.restore();
    }
    c.restore();
  }

  void _traditionalKolam(Canvas c, Size s) {
    final dotted = style == PageBorderStyle.dottedKolam;
    final chalk = dark ? const Color(0xfffff9ec) : const Color(0xff94462c);
    final rect = Offset.zero & s;
    for (int side = 0; side < 4; side++) {
      final length = side.isEven ? s.width : s.height;
      final origin = [
        rect.topLeft,
        rect.topRight,
        rect.bottomRight,
        rect.bottomLeft,
      ][side];
      c.save();
      c.translate(origin.dx, origin.dy);
      c.rotate(side * pi / 2);
      // Fit complete repeats between the corners, without stretching the loops.
      final available = length - 98;
      final count = max(3, (available / (dotted ? 19 : 38)).round());
      final pitch = available / (count + 1);
      c.translate(49 + pitch, 0);
      if (dotted) {
        c.translate(0, 11);
        c.scale(pitch / 26);
      } else {
        c.translate(0, 40);
        c.scale(pitch / 38);
      }
      final pen = _line(chalk, dotted ? 3.25 : 4.1);
      final step = dotted ? 26.0 : 38.0;
      final path = Path();
      for (int j = 0; j < count; j++) {
        final x = j * step;
        if (dotted) {
          path.moveTo(x - 13, 0);
          path.cubicTo(x - 2, -11, x + 2, -11, x + 13, 0);
          _dot(c, x, 0, 2.7, chalk);
          path.moveTo(x - 13, 0);
          path.cubicTo(x - 2, 10, x + 7, 20, x + 7, 26);
          path.cubicTo(x + 7, 36, x - 7, 36, x - 7, 26);
          path.cubicTo(x - 7, 20, x + 2, 10, x + 13, 0);
          _dot(c, x, 26, 2.6, chalk);
        } else {
          path.moveTo(x - 19, 0);
          path.cubicTo(x - 4, 12, x + 4, 12, x + 19, 0);
          path.moveTo(x - 19, 0);
          if (j.isEven) {
            path.cubicTo(x - 5, -13, x + 8, -16, x + 8, -25);
            path.cubicTo(x + 8, -36, x - 8, -36, x - 8, -25);
            path.cubicTo(x - 8, -16, x + 5, -13, x + 19, 0);
          } else {
            path.cubicTo(x - 4, -12, x + 4, -12, x + 19, 0);
          }
        }
      }
      for (int end = 0; end < 2; end++) {
        final x = end == 0 ? -step / 2 : (count - .5) * step;
        final dir = end == 0 ? -1.0 : 1.0;
        final tip = x + dir * step * (dotted ? 1.0 : .75);
        path.moveTo(x, 0);
        path.cubicTo(tip, -step * .68, tip, step * .68, x, 0);
        if (dotted) _dot(c, x + dir * 12, 0, 2.6, chalk);
      }
      c.drawPath(path, pen);
      c.restore();
    }
  }
}
