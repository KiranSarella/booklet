import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

enum PresentationTool {
  laser('Laser pointer', Icons.adjust),
  magnifier('Magnifier (2×)', Icons.zoom_in),
  spotlight('Spotlight', Icons.highlight);

  const PresentationTool(this.label, this.icon);
  final String label;
  final IconData icon;

  PresentationTool get next => values[(index + 1) % values.length];
}

class PresentationOverlay extends StatefulWidget {
  const PresentationOverlay({
    super.key,
    required this.tool,
    required this.onNextTool,
  });

  final PresentationTool tool;
  final VoidCallback onNextTool;

  @override
  State<PresentationOverlay> createState() => _PresentationOverlayState();
}

class _PresentationOverlayState extends State<PresentationOverlay> {
  Offset? pointer;
  int? drawingPointer;
  Path? stroke;
  final trails = <Path>[];

  @override
  void didUpdateWidget(PresentationOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tool != oldWidget.tool) {
      drawingPointer = null;
      stroke = null;
      trails.clear();
    }
  }

  void finishStroke(PointerEvent event) {
    if (event.pointer != drawingPointer) return;
    setState(() {
      if (stroke case final path?) {
        final end = event.localPosition;
        path.lineTo(end.dx, end.dy);
        trails.add(path);
      }
      drawingPointer = null;
      stroke = null;
    });
  }

  void track(PointerEvent event) =>
      setState(() => pointer = event.localPosition);

  @override
  Widget build(BuildContext context) => Focus(
    autofocus: true,
    child: MouseRegion(
      cursor: SystemMouseCursors.none,
      onEnter: track,
      onHover: track,
      onExit: (_) => setState(() => pointer = null),
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          track(event);
          if (event.buttons == kSecondaryMouseButton) {
            widget.onNextTool();
          } else if (widget.tool == PresentationTool.laser &&
              event.buttons == kPrimaryButton &&
              drawingPointer == null) {
            drawingPointer = event.pointer;
          }
        },
        onPointerMove: (event) {
          if (event.pointer == drawingPointer) {
            final end = event.localPosition;
            final start = end - event.localDelta;
            final middle = (start + end) / 2;
            stroke ??= Path()..moveTo(start.dx, start.dy);
            stroke!.quadraticBezierTo(start.dx, start.dy, middle.dx, middle.dy);
          }
          track(event);
        },
        onPointerUp: finishStroke,
        onPointerCancel: finishStroke,
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              for (final path in trails)
                TweenAnimationBuilder<double>(
                  key: ObjectKey(path),
                  duration: const Duration(seconds: 3),
                  curve: const Interval(2 / 3, 1),
                  tween: Tween(begin: 1.0, end: 0.0),
                  onEnd: () => setState(() => trails.remove(path)),
                  builder: (_, opacity, _) =>
                      CustomPaint(painter: _TrailPainter(path, opacity)),
                ),
              if (stroke case final path?)
                CustomPaint(painter: _TrailPainter(path, 1, pointer)),
              if (pointer case final point?)
                if (widget.tool == PresentationTool.magnifier)
                  Positioned(
                    left: point.dx - 90,
                    top: point.dy - 90,
                    child: const RawMagnifier(
                      size: Size.square(180),
                      magnificationScale: 2,
                      decoration: MagnifierDecoration(
                        shape: CircleBorder(
                          side: BorderSide(color: Colors.white, width: 3),
                        ),
                        shadows: [
                          BoxShadow(color: Colors.black54, blurRadius: 10),
                        ],
                      ),
                    ),
                  )
                else
                  CustomPaint(painter: _PointerPainter(point, widget.tool)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PointerPainter extends CustomPainter {
  const _PointerPainter(this.point, this.tool);
  final Offset point;
  final PresentationTool tool;

  @override
  void paint(Canvas canvas, Size size) {
    if (tool == PresentationTool.spotlight) {
      final shade = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addOval(Rect.fromCircle(center: point, radius: 110));
      canvas.drawPath(shade, Paint()..color = Colors.black54);
      return;
    }
    canvas.drawCircle(point, 15, Paint()..color = const Color(0x55ff1744));
    canvas.drawCircle(point, 8, Paint()..color = Colors.white);
    canvas.drawCircle(point, 6, Paint()..color = const Color(0xffe60032));
  }

  @override
  bool shouldRepaint(_PointerPainter oldDelegate) =>
      point != oldDelegate.point || tool != oldDelegate.tool;
}

class _TrailPainter extends CustomPainter {
  const _TrailPainter(this.path, this.opacity, [this.tip]);
  final Path path;
  final double opacity;
  final Offset? tip;

  @override
  void paint(Canvas canvas, Size size) {
    final curve = tip == null
        ? path
        : (Path.from(path)..lineTo(tip!.dx, tip!.dy));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 4
      ..color = const Color(0xffe60032).withValues(alpha: opacity);
    canvas.drawPath(curve, paint);
  }

  @override
  bool shouldRepaint(_TrailPainter oldDelegate) =>
      tip != null || path != oldDelegate.path || opacity != oldDelegate.opacity;
}
