import 'dart:io';
import 'dart:math';

import 'package:booklet/application/page_settings_controller.dart';
import 'package:flutter/material.dart';

import 'page_border_painter.dart';

class PageTexturePainter extends CustomPainter {
  const PageTexturePainter(
    this.pattern,
    this.background, {
    this.preview = false,
  });
  final PageTexture pattern;
  final Color background;
  final bool preview;

  @override
  void paint(Canvas canvas, Size size) {
    if (pattern.fixed) {
      _paintArt(canvas, size);
      return;
    }
    final ink = background.computeLuminance() > 0.35
        ? Colors.black
        : Colors.white;
    final dots = pattern == PageTexture.dots;
    final paint = Paint()
      ..color = ink.withAlpha(
        preview
            ? 85
            : dots
            ? 42
            : 20,
      )
      ..strokeWidth = 0.8;
    final step = preview
        ? 10.0
        : pattern == PageTexture.lines
        ? 28.0
        : 20.0;
    final bounds = canvas.getLocalClipBounds().intersect(Offset.zero & size);
    double start(double edge) => ((edge / step).floor() + 0.5) * step;
    for (double y = start(bounds.top); y < bounds.bottom; y += step) {
      if (dots) {
        for (double x = start(bounds.left); x < bounds.right; x += step) {
          canvas.drawCircle(Offset(x, y), 1.1, paint);
        }
      } else {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
    }
    if (pattern == PageTexture.grid) {
      for (double x = start(bounds.left); x < bounds.right; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
    }
  }

  void _paintArt(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final light = background.computeLuminance() > 0.35;
    canvas.save();
    canvas.clipRect(rect);
    if (pattern == PageTexture.parchment || pattern == PageTexture.linen) {
      _paper(canvas, rect, light);
    } else if (pattern == PageTexture.watercolor) {
      _watercolor(canvas, rect, light);
    } else if (pattern == PageTexture.cubes ||
        pattern == PageTexture.waves ||
        pattern == PageTexture.contours ||
        pattern == PageTexture.blueprint) {
      _geometry(canvas, rect, light);
    } else if (pattern == PageTexture.blackboard) {
      final colors = light
          ? const [Color(0xffe3efe2), Color(0xffaccabb)]
          : const [Color(0xff234c45), Color(0xff0c2426)];
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.35, -.45),
            radius: 1.15,
            colors: colors,
          ).createShader(rect),
      );
      final random = Random(47);
      final chalk = Paint()..strokeCap = StrokeCap.round;
      for (int i = 0; i < (preview ? 55 : 950); i++) {
        final start = Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        );
        chalk
          ..color = Colors.white.withAlpha(3 + random.nextInt(12))
          ..strokeWidth = random.nextDouble() * (preview ? 2 : 6);
        canvas.drawLine(
          start,
          start +
              Offset(
                (preview ? 12 : 95) * random.nextDouble(),
                random.nextDouble() * 6 - 3,
              ),
          chalk,
        );
      }
    } else if (pattern == PageTexture.honeycomb) {
      final r = preview ? 8.0 : 34.0;
      final h = sqrt(3) * r;
      final path = Path();
      final gold = light ? const Color(0xffaa6206) : const Color(0xffffc867);
      final teal = light ? const Color(0xff007772) : const Color(0xff56dfdd);
      for (int col = 0; col * 1.5 * r < size.width + r; col++) {
        for (int row = -1; row * h < size.height + h; row++) {
          final center = Offset(
            col * 1.5 * r,
            row * h + (col.isOdd ? h / 2 : 0),
          );
          final hex = Path()
            ..addPolygon([
              for (int i = 0; i < 6; i++)
                center + Offset.fromDirection(pi * i / 3, r),
            ], true);
          path.addPath(hex, Offset.zero);
          final index = (col * 17 + row * 7) % 11;
          if (index < 3) {
            canvas.drawPath(
              hex,
              Paint()
                ..color = (index == 0 ? gold : teal).withAlpha(
                  preview ? 60 : 21,
                ),
            );
          }
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..shader = LinearGradient(
            colors: [
              teal.withAlpha(75),
              gold.withAlpha(44),
              teal.withAlpha(75),
            ],
          ).createShader(rect),
      );
    }
    canvas.restore();
  }

  void _paper(Canvas c, Rect rect, bool light) {
    final linen = pattern == PageTexture.linen;
    final colors = linen
        ? (light
              ? const [Color(0xfffaf9f1), Color(0xffe0ded3)]
              : const [Color(0xff333a40), Color(0xff1e2026)])
        : (light
              ? const [Color(0xfffff5d8), Color(0xfff4e2b9), Color(0xffd7ae78)]
              : const [
                  Color(0xff463526),
                  Color(0xff33251e),
                  Color(0xff211916),
                ]);
    c.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: .8,
          colors: colors,
        ).createShader(rect),
    );
    final random = Random(91);
    final paint = Paint()..strokeCap = StrokeCap.round;
    if (linen) {
      final gap = preview ? 3.0 : 5.0;
      for (int axis = 0; axis < 2; axis++) {
        final end = axis == 0 ? rect.width : rect.height;
        for (double d = 0; d < end; d += gap) {
          paint
            ..strokeWidth = 1 + random.nextDouble()
            ..color = (light ? Colors.brown : Colors.white).withAlpha(
              (preview ? 23 : 9) + random.nextInt(12),
            );
          c.drawLine(
            axis == 0 ? Offset(d, 0) : Offset(0, d),
            axis == 0 ? Offset(d, rect.height) : Offset(rect.width, d),
            paint,
          );
        }
      }
    } else {
      for (int i = 0; i < (preview ? 180 : 2400); i++) {
        final start = Offset(
          random.nextDouble() * rect.width,
          random.nextDouble() * rect.height,
        );
        paint
          ..color = (light ? const Color(0xff874619) : const Color(0xffefc887))
              .withAlpha(10 + random.nextInt(25))
          ..strokeWidth = .5 + random.nextDouble();
        c.drawLine(
          start,
          start +
              Offset.fromDirection(
                random.nextDouble() * pi,
                random.nextDouble() * (preview ? 2 : 6),
              ),
          paint,
        );
      }
    }
  }

  void _watercolor(Canvas c, Rect rect, bool light) {
    const pigments = [
      Color(0xff37b8bb),
      Color(0xff9564c9),
      Color(0xfff79d69),
      Color(0xffe7649c),
    ];
    final random = Random(9);
    final radius = rect.shortestSide * .58;
    for (int i = 0; i < 4; i++) {
      final center = [
        rect.topLeft,
        rect.topRight,
        rect.bottomLeft,
        rect.bottomRight,
      ][i];
      for (int j = 0; j < 9; j++) {
        final p =
            center +
            Offset.fromDirection(
              random.nextDouble() * 2 * pi,
              radius * random.nextDouble() * .52,
            );
        final pigment = pigments[i];
        final wash = Rect.fromCircle(
          center: p,
          radius: radius * (.45 + random.nextDouble() * .55),
        );
        c.drawOval(
          wash,
          Paint()
            ..shader = RadialGradient(
              colors: [
                pigment.withAlpha(light ? 30 : 36),
                pigment.withAlpha(12),
                pigment.withAlpha(0),
              ],
              stops: const [0, .72, 1],
            ).createShader(wash),
        );
      }
    }
  }

  void _geometry(Canvas c, Rect rect, bool light) {
    final blue = light ? const Color(0xff175787) : const Color(0xff86deff);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = preview ? .8 : 1
      ..color = blue.withAlpha(preview ? 91 : 38);
    final path = Path();
    if (pattern == PageTexture.blueprint) {
      c.drawRect(
        rect,
        Paint()
          ..color = light ? const Color(0xffe1f2fc) : const Color(0xff0b2847),
      );
      final step = preview ? 6.0 : 18.0;
      final major = Path();
      for (int i = 0; i * step < rect.longestSide; i++) {
        final grid = i % 4 == 0 ? major : path;
        final d = i * step;
        grid
          ..moveTo(d, 0)
          ..lineTo(d, rect.height)
          ..moveTo(0, d)
          ..lineTo(rect.width, d);
      }
      c.drawPath(major, pen);
      pen.color = blue.withAlpha(preview ? 38 : 15);
    } else if (pattern == PageTexture.waves) {
      final r = preview ? 12.0 : 42.0;
      for (int row = 0; row * r / 2 < rect.height + r; row++) {
        for (double x = row.isOdd ? 0 : -r; x < rect.width + r; x += 2 * r) {
          for (final f in [1.0, .84, .68, .52]) {
            final a = acos(.5 / f);
            path.addArc(
              Rect.fromCircle(
                center: Offset(x, row * r / 2 + r * .5),
                radius: r * f,
              ),
              -pi / 2 - a,
              2 * a,
            );
          }
        }
      }
    } else if (pattern == PageTexture.contours) {
      final gap = preview ? 6.0 : 20.0;
      for (double y = -2 * gap; y < rect.height + 3 * gap; y += gap) {
        for (double x = 0; x < rect.width + gap; x += gap * .5) {
          final dy =
              gap *
              (1.3 * sin(x / (4 * gap) + y / (7 * gap)) +
                  .65 * cos(x / (2 * gap) - y / (5 * gap)));
          if (x == 0) {
            path.moveTo(x, y + dy);
          } else {
            path.lineTo(x, y + dy);
          }
        }
      }
    } else {
      final r = preview ? 11.0 : 38.0;
      final half = r * sqrt(3) / 2;
      final faces = [Path(), Path()];
      for (int row = 0; row * r * 1.5 < rect.height + r; row++) {
        for (
          double x = row.isOdd ? half : 0;
          x < rect.width + half;
          x += 2 * half
        ) {
          final p = Offset(x, row * r * 1.5);
          Offset vertex(int i) =>
              p + Offset.fromDirection(pi / 6 + i * pi / 3, r);
          for (int i = 0; i < 2; i++) {
            faces[i].addPolygon([
              p,
              vertex(i * 2),
              vertex(i * 2 + 1),
              vertex(i * 2 + 2),
            ], true);
          }
          for (final i in [0, 2, 4]) {
            final v = vertex(i);
            path
              ..moveTo(p.dx, p.dy)
              ..lineTo(v.dx, v.dy);
          }
        }
      }
      c.drawPath(faces[0], Paint()..color = blue.withAlpha(preview ? 35 : 13));
      c.drawPath(
        faces[1],
        Paint()..color = const Color(0xff9083e2).withAlpha(preview ? 55 : 25),
      );
    }
    c.drawPath(path, pen);
  }

  @override
  bool shouldRepaint(PageTexturePainter oldDelegate) =>
      pattern != oldDelegate.pattern ||
      background != oldDelegate.background ||
      preview != oldDelegate.preview;
}

class PageArtwork extends StatelessWidget {
  const PageArtwork({
    super.key,
    required this.theme,
    required this.viewportHeight,
    required this.pageTop,
    this.framePage = false,
  });
  final PageSettingsController theme;
  final double viewportHeight, pageTop;
  final bool framePage;
  @override
  Widget build(BuildContext context) {
    final pattern = theme.texture;
    final path = theme.backgroundImage;
    final art = pattern == PageTexture.image && path != null
        ? ListenableBuilder(
            listenable: theme,
            builder: (context, child) => Opacity(
              opacity: theme.backgroundColorTransparency / 100,
              child: child,
            ),
            child: Image.file(
              File(path),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          )
        : CustomPaint(
            painter: PageTexturePainter(pattern, theme.pageBackgroundColor),
          );
    final border = theme.borderEnabled
        ? PageBorderPainter(
            theme.borderStyle,
            dark: theme.pageBackgroundColor.computeLuminance() < .35,
          )
        : null;
    final fixedLayers = <Widget>[
      if (theme.textureEnabled && pattern.fixed) art,
      if (!framePage && border != null) CustomPaint(painter: border),
    ];
    return Stack(
      fit: StackFit.expand,
      children: [
        if (theme.textureEnabled && !pattern.fixed) art,
        if (fixedLayers.isNotEmpty)
          Flow(
            delegate: _BackgroundFlow(
              Scrollable.of(context).position,
              viewportHeight,
              pageTop,
            ),
            children: fixedLayers,
          ),
        if (framePage && border != null) CustomPaint(painter: border),
      ],
    );
  }
}

// Move only the artwork at paint time. Flow isolates its child for reuse.
class _BackgroundFlow extends FlowDelegate {
  _BackgroundFlow(this.position, this.height, this.top)
    : super(repaint: position);
  final ScrollPosition position;
  final double height, top;
  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tightFor(
        width: constraints.maxWidth,
        height: min(height, constraints.maxHeight),
      );
  @override
  void paintChildren(FlowPaintingContext context) {
    final dy = (position.pixels - top).clamp(
      0.0,
      context.size.height - context.getChildSize(0)!.height,
    );
    final transform = Matrix4.translationValues(0, dy, 0);
    for (int i = 0; i < context.childCount; i++) {
      context.paintChild(i, transform: transform);
    }
  }

  @override
  bool shouldRelayout(_BackgroundFlow oldDelegate) =>
      height != oldDelegate.height;
  @override
  bool shouldRepaint(_BackgroundFlow oldDelegate) =>
      position != oldDelegate.position ||
      top != oldDelegate.top ||
      height != oldDelegate.height;
}
