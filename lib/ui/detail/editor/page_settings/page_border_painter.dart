import 'dart:math';

import 'package:booklet/application/page_settings_controller.dart';
import 'package:flutter/material.dart';

part 'themed_borders.dart';
part 'illustrated_borders.dart';

class PageBorderPainter extends CustomPainter {
  const PageBorderPainter(
    this.style, {
    this.preview = false,
    this.dark = false,
  });
  final PageBorderStyle style;
  final bool preview, dark;
  @override
  bool shouldRepaint(PageBorderPainter oldDelegate) =>
      oldDelegate.dark != dark ||
      oldDelegate.style != style ||
      oldDelegate.preview != preview;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRect(rect);
    if (style == PageBorderStyle.floral) {
      final gold = Paint()
        ..color = const Color(0xffc99552)
        ..style = PaintingStyle.stroke;
      final unit = preview
          ? size.shortestSide / 190
          : min(1.0, size.shortestSide / 400);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.deflate(16 * unit),
          Radius.circular(10 * unit),
        ),
        gold,
      );
      for (int corner = 0; corner < 2; corner++) {
        canvas.save();
        if (corner == 1) {
          canvas.translate(size.width, size.height);
          canvas.rotate(pi);
        }
        canvas.scale(unit);
        for (int i = 0; i < 2; i++) {
          canvas.save();
          if (i == 1) {
            canvas.rotate(pi / 2);
            canvas.scale(1, -1);
          }
          canvas.drawPath(
            Path()
              ..moveTo(16, 16)
              ..quadraticBezierTo(82, 48, 160, 10),
            gold,
          );
          for (int j = 0; j < 8; j++) {
            canvas.save();
            canvas.translate(36 + j * 15, 29 - pow(j - 2, 2) * .48);
            canvas.rotate(j.isEven ? -.75 : .55);
            canvas.drawOval(
              const Rect.fromLTWH(0, -4, 23, 8),
              Paint()
                ..color = j.isEven
                    ? const Color(0xaa54968a)
                    : const Color(0x9988ac77),
            );
            canvas.restore();
          }
          canvas.restore();
        }
        for (final center in const [
          Offset(28, 68),
          Offset(71, 24),
          Offset(31, 31),
        ]) {
          canvas.save();
          canvas.translate(center.dx, center.dy);
          final big = center.dy == 31;
          if (!big) canvas.scale(.6);
          for (int i = 0; i < 8; i++) {
            canvas.rotate(pi / 4);
            canvas.drawOval(
              const Rect.fromLTWH(-9, -29, 18, 29),
              Paint()
                ..color = big
                    ? const Color(0xdde7919e)
                    : const Color(0xddbf92bf),
            );
          }
          canvas.drawCircle(
            Offset.zero,
            7,
            Paint()..color = const Color(0xffffd18b),
          );
          canvas.restore();
        }
        canvas.restore();
      }
    } else {
      final scale = preview
          ? size.shortestSide / 238
          : min(1.0, size.shortestSide / 450);
      canvas.scale(scale);
      _frame(canvas, size / scale);
    }
    canvas.restore();
  }

  Color get gold => dark ? const Color(0xfff1c96d) : const Color(0xffab711c);
  Color get ink => dark ? const Color(0xfffff1cd) : const Color(0xff804721);
  Paint _line(Color color, [double width = 1.4]) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = width;
  void _dot(Canvas c, double x, double y, double radius, Color color) =>
      c.drawCircle(Offset(x, y), radius, Paint()..color = color);

  void _frame(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final rect = Offset.zero & s;
    switch (style) {
      case PageBorderStyle.donald:
        _donald(c, s);
      case PageBorderStyle.mechanical:
        _mechanical(c, s);
      case PageBorderStyle.birds:
        _birds(c, s);
      case PageBorderStyle.ocean:
        _ocean(c, s);
      case PageBorderStyle.sciFi:
        _sciFi(c, s);
      case PageBorderStyle.spider:
        _web(c, s);
      case PageBorderStyle.bat:
        _night(c, s);
      case PageBorderStyle.dottedKolam:
      case PageBorderStyle.loopKolam:
        _traditionalKolam(c, s);
      case PageBorderStyle.snow:
        _winter(c, s);
      case PageBorderStyle.oranges:
      case PageBorderStyle.roses:
        _garden(c, s);
      case PageBorderStyle.bells:
        _bells(c, s);
      case PageBorderStyle.candles:
        _candlelight(c, s);
      case PageBorderStyle.floral:
        break;
      case PageBorderStyle.mango:
      case PageBorderStyle.vineyard:
        final grapes = style == PageBorderStyle.vineyard;
        if (grapes) {
          for (int i = 0; i < 4; i++) {
            c.save();
            final p = [
              rect.topLeft,
              rect.topRight,
              rect.bottomRight,
              rect.bottomLeft,
            ][i];
            c.translate(p.dx, p.dy);
            c.rotate(i * pi / 2);
            _cane(c, i.isEven ? w : h);
            c.restore();
          }
        } else {
          c.drawRect(rect.deflate(17), _line(const Color(0xff89a544), 3));
          c.drawRect(rect.deflate(21), _line(const Color(0xffbeae59), .8));
        }
        for (int i = 0; i < 2; i++) {
          c.save();
          if (i == 1) {
            c.translate(w, h);
            c.rotate(pi);
          }
          _vine(c, grapes, fruit: i == 0);
          c.restore();
        }
      case PageBorderStyle.rangoli:
        for (int i = 0; i < 4; i++) {
          c.save();
          final p = [
            rect.topCenter,
            rect.centerRight,
            rect.bottomCenter,
            rect.centerLeft,
          ][i];
          c.translate(p.dx, p.dy);
          c.rotate(i * pi / 2);
          _kolam(c, i.isEven ? w : h);
          c.restore();
        }
      case PageBorderStyle.diwali:
        for (int i = 0; i < 2; i++) {
          c.save();
          if (i == 1) {
            c.translate(w, 0);
            c.scale(-1, 1);
          }
          for (int j = 0; j < 3; j++) {
            final x = 15.0 + j * 16, y = 10.0 + j * 6;
            final end = [92.0, 143.0, 68.0][j];
            c.drawPath(
              Path()
                ..moveTo(x, end - 15)
                ..lineTo(x, 22)
                ..cubicTo(x, -6, x - 16, 12, x - 6, 17)
                ..cubicTo(x + 12, 26, x + 21, y - 7, x + 57, y)
                ..cubicTo(w * .32, y + 6, w * .38, y + 4, w / 2, y + 4),
              _line(gold, 1.25),
            );
            for (double k = 35; k < end - 23; k += 21) {
              c.drawPath(
                Path()
                  ..moveTo(x, k - 6)
                  ..lineTo(x + 3.5, k)
                  ..lineTo(x, k + 6)
                  ..lineTo(x - 3.5, k)
                  ..close(),
                Paint()..color = gold,
              );
              _dot(c, x, k + 9, 1.7, ink);
            }
            c.save();
            c.translate(x, end);
            c.scale(.48);
            _lamp(c, filled: false);
            c.restore();
            for (int n = -2; n <= 2; n++) {
              c.drawLine(
                Offset(x, end + 9.5),
                Offset(x + n * 1.3, end + 20 - n.abs()),
                _line(gold, 1),
              );
            }
          }
          c.restore();
        }
        c.save();
        c.translate(w / 2, h - 12);
        _scrolls(c, w);
        c.restore();
      case PageBorderStyle.peacock:
        c.drawPath(
          Path()
            ..moveTo(17, 111)
            ..lineTo(17, h - 17)
            ..lineTo(w - 17, h - 17)
            ..lineTo(w - 17, 17)
            ..lineTo(132, 17)
            ..cubicTo(94, -5, 64, 11, 41, 36),
          _line(gold, 2.6),
        );
        _feather(c);
        for (int j = 0; j < 2; j++) {
          final x = w - 34 - j * 15, y = 53.0 - j * 14;
          c.drawLine(Offset(x, 17), Offset(x, y), _line(gold, 1));
          c.drawPath(
            Path()
              ..moveTo(x - 6, y + 10)
              ..cubicTo(x - 2, y + 9, x - 6, y, x, y)
              ..cubicTo(x + 6, y, x + 2, y + 9, x + 6, y + 10)
              ..close(),
            Paint()..color = gold,
          );
          _dot(c, x, y + 12, 1.6, ink);
        }
        for (int i = 0; i < 7; i++) {
          c.save();
          c.translate(w - 17, h * .5 + i * 19 - 57);
          c.scale(i.isEven ? -1 : 1, 1);
          c.drawPath(
            Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(13, -6, 10, -22)
              ..quadraticBezierTo(-2, -14, 0, 0),
            _line(gold, 1.1),
          );
          c.restore();
        }
        c.save();
        c.translate(w - 43, h - 32);
        c.scale(.84);
        _lamp(c, filled: true);
        c.restore();
      case PageBorderStyle.gold:
        for (int i = 0; i < 2; i++) {
          c.save();
          c.translate(w / 2, i == 0 ? h - 13 : 12);
          if (i == 1) c.scale(1, -1);
          _scrolls(c, w);
          c.restore();
        }
        c.save();
        c.translate(w / 2, h - 34);
        _lamp(c, filled: false);
        c.restore();
        for (final x in [-56.0, -39.0, 39.0, 56.0]) {
          _spark(
            c,
            x + w / 2,
            h - (x.abs() == 39 ? 48 : 34),
            x.abs() == 39 ? 6 : 4,
          );
        }
    }
  }

  void _cane(Canvas c, double length) {
    final rail = RRect.fromRectAndRadius(
      Rect.fromLTRB(5, 10, length - 5, 22),
      const Radius.circular(3),
    );
    c.drawRRect(
      rail,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xff92521d),
            Color(0xffefcb83),
            Color(0xffbc7e39),
            Color(0xff653619),
          ],
        ).createShader(rail.outerRect),
    );
    for (double x = 23; x < length - 42; x += 79) {
      c.drawPath(
        Path()
          ..moveTo(x, 17)
          ..quadraticBezierTo(x + 27, 11, x + 50, 17)
          ..quadraticBezierTo(x + 33, 14, x + 22, 17),
        _line(const Color(0x88814b20), .8),
      );
    }
    for (int i = -2; i <= 2; i++) {
      c.drawLine(
        Offset(9, 22 + i * 1.4),
        Offset(22, 9 + i * 1.4),
        _line(
          i.isEven ? const Color(0xff4c2718) : const Color(0xffab7242),
          1.6,
        ),
      );
    }
  }

  void _vine(Canvas c, bool grapes, {required bool fruit}) {
    const stem = Color(0xff627928);
    c.drawPath(
      Path()
        ..moveTo(112, 16)
        ..cubicTo(61, -4, 2, 13, 16, 68)
        ..cubicTo(40, 124, -11, 115, 18, 171)
        ..cubicTo(34, 203, 3, 220, 9, 194)
        ..cubicTo(12, 186, 17, 196, 13, 198),
      _line(stem, 2),
    );
    for (final (x, y, angle, length) in const [
      (17.0, 140.0, 1.15, 33.0),
      (22.0, 111.0, 2.10, 37.0),
      (19.0, 78.0, .98, 39.0),
      (21.0, 28.0, 1.82, 50.0),
      (35.0, 18.0, -.06, 59.0),
      (78.0, 13.0, .6, 40.0),
      (104.0, 15.0, .22, 32.0),
      (29.0, 20.0, -.39, 34.0),
    ]) {
      _leaf(c, x, y, angle, length, grapes);
    }
    if (!fruit) {
      for (final (angle, length) in const [
        (1.47, 61.0),
        (.05, 62.0),
        (.38, 51.0),
        (1.16, 50.0),
        (.77, 57.0),
      ]) {
        _leaf(c, 17, 17, angle, length, false);
      }
      return;
    }
    if (grapes) {
      final random = Random(35);
      for (int row = 4; row >= 0; row--) {
        for (int i = 0; i < 5 - row; i++) {
          final p = Offset(
            32 + (i - (4 - row) / 2) * 10 + random.nextDouble() * 3,
            33 + row * 9 + random.nextDouble() * 4,
          );
          c.drawCircle(
            p,
            7.3,
            Paint()
              ..shader = RadialGradient(
                center: const Alignment(-.35, -.5),
                radius: .78,
                colors: [
                  const Color(0xfff7c9ff),
                  row.isEven
                      ? const Color(0xffac51b5)
                      : const Color(0xff8942a5),
                  const Color(0xff421746),
                ],
              ).createShader(Rect.fromCircle(center: p, radius: 7.3)),
          );
          _dot(c, p.dx - 2.8, p.dy - 3, 1.15, Colors.white);
        }
      }
      _leaf(c, 21, 16, .36, 43, true);
    } else {
      for (final (x, y, a) in const [(32.0, 21.0, .55), (39.0, 21.0, -.45)]) {
        c.save();
        c.translate(x, y);
        c.rotate(a);
        final fruit = Path()
          ..moveTo(0, 0)
          ..cubicTo(17, 0, 17, 29, -5, 37)
          ..cubicTo(-17, 42, -7, 30, -12, 20)
          ..cubicTo(-16, 9, -9, 0, 0, 0);
        c.drawPath(
          fruit,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-.28, -.3),
              radius: .79,
              colors: [
                Color(0xfffff7a9),
                Color(0xffffd129),
                Color(0xffed870c),
                Color(0xffad4f16),
              ],
            ).createShader(fruit.getBounds()),
        );
        c.drawPath(fruit, _line(const Color(0xccac6416), .65));
        c.drawOval(
          const Rect.fromLTWH(-8, 6, 3, 7),
          Paint()..color = Colors.white70,
        );
        c.restore();
      }
      _leaf(c, 36, 20, .35, 30, false);
    }
  }

  void _leaf(
    Canvas c,
    double x,
    double y,
    double angle,
    double length,
    bool broad,
  ) {
    c.save();
    c.translate(x, y);
    c.rotate(angle);
    c.scale(length / 48, length / 48 * (broad ? 1.4 : .84));
    final blade = Path()
      ..moveTo(0, 0)
      ..cubicTo(11, -15, 28, -15, 48, 3)
      ..cubicTo(34, 1, 14, 19, 0, 0);
    c.drawPath(
      blade,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xff254d23),
            Color(0xffacca4a),
            Color(0xff51802b),
            Color(0xff163d28),
          ],
        ).createShader(blade.getBounds()),
    );
    c.drawPath(blade, _line(const Color(0xff456125), .65));
    c.clipPath(blade);
    c.drawPath(
      Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(26, -3, 48, 3),
      _line(const Color(0xafe2ee95), 1),
    );
    for (int j = 1; j < 6; j++) {
      final t = j * 6.0;
      for (final d in [-1, 1]) {
        c.drawPath(
          Path()
            ..moveTo(t, -.5)
            ..quadraticBezierTo(t + 7, d * 3, t + 11, d * 11),
          _line(const Color(0x77f3ffae), .65),
        );
      }
    }
    c.restore();
  }

  void _feather(Canvas c) {
    c.save();
    c.translate(16, 116);
    for (int i = 0; i < 47; i++) {
      final t = i / 52, y = -t * 99;
      final x = 26 * t * t;
      final span = 10 + 10 * sin(pi * t);
      for (final d in [-1, 1]) {
        final color = [
          const Color(0xff185e48),
          const Color(0xff87a33f),
          const Color(0xff389071),
          const Color(0xff145850),
        ][(i + d) % 4];
        c.drawPath(
          Path()
            ..moveTo(x, y)
            ..cubicTo(
              x + d * span * .7,
              y - 9,
              x + d * span,
              y - 11,
              x + d * span * (1 - pow(t, 5)) + 5,
              y - 15,
            ),
          _line(color, 1.4),
        );
      }
    }
    c.drawPath(
      Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-1, -55, 27, -99),
      _line(gold, 1.4),
    );
    c.translate(21, -82);
    c.rotate(.41);
    for (final (radius, color) in const [
      (19.0, Color(0xff134c3e)),
      (16.0, Color(0xffab8a38)),
      (13.0, Color(0xff0a5661)),
      (11.0, Color(0xff21bdb6)),
      (8.0, Color(0xff172e75)),
    ]) {
      c.drawOval(
        Rect.fromCenter(
          center: Offset(0, 8 - radius * .5),
          width: radius * 1.7,
          height: radius * 2.35,
        ),
        Paint()..color = color,
      );
    }
    _dot(c, 0, 12, 4, const Color(0xff21bdb6));
    c.restore();
  }

  void _spark(Canvas c, double x, double y, double r) {
    final star = Path();
    for (int i = 0; i < 16; i++) {
      final p =
          Offset(x, y) +
          Offset.fromDirection(
            i * pi / 8,
            i.isOdd
                ? r * .18
                : i % 4 == 0
                ? r
                : r * .65,
          );
      if (i == 0) {
        star.moveTo(p.dx, p.dy);
      } else {
        star.lineTo(p.dx, p.dy);
      }
    }
    c.drawPath(star..close(), Paint()..color = gold);
  }

  void _lamp(Canvas c, {required bool filled}) {
    final bowl = Path()
      ..moveTo(-28, -3)
      ..cubicTo(-12, 6, 7, -6, 28, 0)
      ..cubicTo(20, 27, -21, 26, -28, -3)
      ..close();
    final flame = Path()
      ..moveTo(0, -4)
      ..cubicTo(-17, -11, -3, -22, 1, -31)
      ..cubicTo(2, -21, 17, -11, 0, -4);
    final stroke = _line(filled ? ink : gold, 1.9);
    if (filled) {
      c.drawPath(
        bowl,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xff8e471e), Color(0xffe4a638), Color(0xffa2601c)],
          ).createShader(bowl.getBounds()),
      );
      c.drawPath(
        flame,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xffd75817), Color(0xffffcf44)],
          ).createShader(flame.getBounds()),
      );
    }
    c.drawPath(flame, stroke);
    c.drawPath(
      Path()
        ..moveTo(0, -4)
        ..quadraticBezierTo(-6, -9, 0, -17)
        ..quadraticBezierTo(6, -9, 0, -4),
      _line(gold, 1.35),
    );
    c.drawPath(bowl, stroke);
    c.drawPath(
      Path()
        ..moveTo(-28, -3)
        ..cubicTo(-16, -8, 17, 7, 28, 0),
      _line(gold, 1),
    );
    for (int i = -2; i <= 2; i++) {
      c.save();
      c.translate(0, 18);
      c.rotate(i * .58);
      c.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(-6, -6, 0, -13)
          ..quadraticBezierTo(6, -6, 0, 0),
        _line(filled ? ink : gold, 1.12),
      );
      c.restore();
    }
    for (int i = -3; i <= 3; i++) {
      final p =
          const Offset(0, -14) + Offset.fromDirection(i * .47 - pi / 2, 19);
      _dot(c, p.dx, p.dy, 1, gold);
    }
  }

  void _scrolls(Canvas c, double width) {
    for (int i = 0; i < 2; i++) {
      c.save();
      if (i == 1) c.scale(-1, 1);
      final end = width / 2 - 20;
      c.drawPath(
        Path()
          ..moveTo(0, -2)
          ..cubicTo(41, -2, 70, -29, 98, -13)
          ..cubicTo(118, -1, 83, 5, 85, -9)
          ..quadraticBezierTo(87, -15, 93, -12),
        _line(gold, 1.55),
      );
      c.drawPath(
        Path()
          ..moveTo(43, -14)
          ..cubicTo(108, -43, 115, 7, end, -9),
        _line(gold, .95),
      );
      _dot(c, end, -9, 2, gold);
      c.restore();
    }
  }

  void _kolam(Canvas c, double length) {
    c.save();
    c.translate(0, 27);
    final chalk = dark ? const Color(0xfff8f1df) : const Color(0xff934a36);
    final thread = _line(chalk, 2.3);
    for (final side in [-1, 1]) {
      c.save();
      c.scale(side.toDouble(), 1);
      for (final dir in [-1, 1]) {
        c.save();
        c.scale(1, dir.toDouble());
        c.drawPath(
          Path()
            ..moveTo(0, 0)
            ..cubicTo(15, -14, 27, -14, 42, 0)
            ..cubicTo(61, 17, 71, 7, 88, 0),
          thread,
        );
        c.restore();
      }
      _dot(c, 21, 0, 2.5, chalk);
      _dot(c, 64, 0, 2.5, chalk);
      final edge = length / 2 - 27;
      c.drawLine(const Offset(96, 0), Offset(edge, 0), _line(chalk, 1));
      _dot(c, edge, 0, 2.3, chalk);
      c.restore();
    }
    c.restore();
  }
}
