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
    if (pattern == PageTexture.blackboard) {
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
