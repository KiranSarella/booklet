import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum FunTool {
  hammer('Hammer', Icons.gavel),
  gun('Gun', Icons.gps_fixed),
  fire('Flamethrower', Icons.local_fire_department),
  saw('Chainsaw', Icons.carpenter),
  spray('Spray paint', Icons.format_paint),
  liquidify('Liquidify', Icons.water_drop),
  convex('Convex', Icons.zoom_in, -.8),
  concave('Concave', Icons.zoom_out, 1.05);

  const FunTool(this.label, this.icon, [this.distortion]);
  final double? distortion;
  final String label;
  final IconData icon;

  FunTool get next => values[(index + 1) % values.length];
}

typedef _Layer = ({Path path, Color color, double width});

class HammerOverlay extends StatefulWidget {
  const HammerOverlay({
    super.key,
    this.tool = FunTool.hammer,
    this.onNextTool,
    this.viewerKey,
  });
  final GlobalKey? viewerKey;
  final VoidCallback? onNextTool;
  final FunTool tool;

  @override
  State<HammerOverlay> createState() => _HammerOverlayState();
}

class _HammerOverlayState extends State<HammerOverlay>
    with SingleTickerProviderStateMixin {
  _PageMesh? surface;
  final marks = <List<_Layer>>[];
  final random = Random();
  Offset? previous;
  int? activePointer;
  int hue = 0;
  late final swing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );
  Offset? pointer;

  Path crack(Offset point, double rotation) {
    final path = Path()..addOval(Rect.fromCircle(center: point, radius: 4));
    for (var i = 0; i < 10; i++) {
      final angle = rotation + i * pi / 5;
      path.moveTo(point.dx, point.dy);
      var end = point;
      final segments = 6 + random.nextInt(3);
      for (var j = 0; j < segments; j++) {
        end += Offset.fromDirection(
          angle + random.nextDouble() - .5,
          6 + random.nextDouble() * 10,
        );
        path.lineTo(end.dx, end.dy);
        if (j == 2) {
          final branch = end + Offset.fromDirection(angle + .8, 16);
          path.lineTo(branch.dx, branch.dy);
          path.moveTo(end.dx, end.dy);
        }
      }
    }
    return path;
  }

  ui.Image? lensImage;
  Size? lensSize;

  void movePointer(Offset point) {
    if (widget.tool.distortion != null) captureLens();
    setState(() => pointer = point);
  }

  @override
  void didUpdateWidget(HammerOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tool.distortion == null) {
      lensImage?.dispose();
      lensImage = null;
    } else if (pointer != null && lensImage == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.tool.distortion != null && pointer != null) {
          movePointer(pointer!);
        }
      });
    }
  }

  // Freeze the page and accumulated marks once, excluding the cursor.
  void captureLens() {
    final viewer = widget.viewerKey?.currentContext?.findRenderObject();
    if (viewer is! RenderRepaintBoundary || viewer.size.isEmpty) return;
    final size = viewer.size;
    if (lensImage != null && lensSize == size) return;
    lensImage?.dispose();
    lensSize = size;
    final scale = min(
      View.of(context).devicePixelRatio,
      4096 / size.longestSide,
    );
    final mesh = surface;
    if (mesh == null || mesh.size != size) {
      lensImage = viewer.toImageSync(pixelRatio: scale);
      return;
    }
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(scale);
    _PagePainter(mesh, mesh.revision).paint(canvas, size);
    _Effects(marks).paint(canvas, size);
    final picture = recorder.endRecording();
    lensImage = picture.toImageSync(
      (size.width * scale).ceil(),
      (size.height * scale).ceil(),
    );
    picture.dispose();
  }

  void draw(Offset point, {bool start = false}) {
    if (widget.tool.distortion != null) {
      movePointer(point);
      return;
    }
    final from = start ? point : previous ?? point;
    final distance = (point - from).distance;
    if (!start && distance < 5) return;
    previous = point;
    final layers = <_Layer>[];
    void add(Path path, Color color, [double width = 0]) =>
        layers.add((path: path, color: color, width: width));
    Path circle(Offset center, double radius) =>
        Path()..addOval(Rect.fromCircle(center: center, radius: radius));

    final rotation = widget.tool == FunTool.hammer
        ? random.nextDouble() * pi
        : 0.0;
    final ink = HSVColor.fromAHSV(.85, hue.toDouble(), .85, .98).toColor();
    final viewer = widget.viewerKey?.currentContext?.findRenderObject();
    if (viewer is RenderRepaintBoundary && !viewer.size.isEmpty) {
      if (surface?.size != viewer.size) {
        surface?.dispose();
        surface = _PageMesh(viewer, View.of(context).devicePixelRatio);
      }
      setState(() => surface!.apply(widget.tool, from, point, rotation, ink));
    }

    switch (widget.tool) {
      case FunTool.hammer:
        final path = crack(point, rotation);
        add(path, Colors.white70, 3);
        add(path, Colors.black87, 1.4);
      case FunTool.gun:
        final rim = Path();
        for (int i = 0; i < 24; i++) {
          final edge =
              point +
              Offset.fromDirection(
                i * pi / 12,
                i.isEven ? 9 : 11 + random.nextDouble() * 8,
              );
          if (i == 0) {
            rim.moveTo(edge.dx, edge.dy);
          } else {
            rim.lineTo(edge.dx, edge.dy);
          }
        }
        rim.close();
        add(rim, Colors.blueGrey.shade800);
        add(rim, Colors.white70, 1);
        add(circle(point, 8), Colors.blueGrey.shade200);
        add(circle(point.translate(0, -1), 7), Colors.black);
      case FunTool.saw:
        final cut = Path()..moveTo(from.dx, from.dy);
        final direction = (point - from).direction;
        final normal = Offset.fromDirection(direction + pi / 2, 4);
        final steps = max(1, (distance / 5).ceil());
        for (int i = 0; i < steps; i++) {
          final tooth =
              Offset.lerp(from, point, (i + .5) / steps)! +
              normal * (random.nextBool() ? 1 : -1);
          cut.lineTo(tooth.dx, tooth.dy);
        }
        cut.lineTo(point.dx, point.dy);
        add(cut, Colors.white70, 13);
        add(cut, Colors.brown, 10);
        add(cut, Colors.black, 6);
      case FunTool.fire:
      case FunTool.spray:
        final steps = max(1, (distance / 9).ceil());
        final dots = Path();
        for (int i = 1; i <= steps; i++) {
          final center = Offset.lerp(from, point, i / steps)!;
          if (widget.tool == FunTool.spray) {
            for (int j = 0; j < 36; j++) {
              final spot =
                  center +
                  Offset.fromDirection(
                    random.nextDouble() * pi * 2,
                    random.nextDouble() * 23,
                  );
              dots.addOval(
                Rect.fromCircle(
                  center: spot,
                  radius: .5 + random.nextDouble() * 1.6,
                ),
              );
            }
          } else {
            add(circle(center, 23), Colors.black54);
            final height = 25 + random.nextDouble() * 32;
            final flame = Path()
              ..moveTo(-16, 0)
              ..quadraticBezierTo(-18, -14, 6, -height)
              ..cubicTo(3, -24, 22, -15, 16, 0)
              ..quadraticBezierTo(0, 24, -16, 0);
            add(flame.shift(center), Colors.deepOrange);
            add(circle(center.translate(0, -3), 11), Colors.orange);
            add(circle(center, 6), Colors.yellowAccent);
          }
        }
        if (widget.tool == FunTool.spray) {
          add(dots, ink);
        }
      case FunTool.liquidify || FunTool.convex || FunTool.concave:
        return;
    }
    setState(() {
      if (marks.length >= 300) marks.removeAt(0);
      marks.add(layers);
    });
    if (start) {
      swing.forward(from: 0);
      SystemSound.play(SystemSoundType.click);
    }
  }

  @override
  void dispose() {
    surface?.dispose();
    lensImage?.dispose();
    swing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    autofocus: true,
    child: MouseRegion(
      cursor: SystemMouseCursors.precise,
      onHover: (event) => movePointer(event.localPosition),
      onExit: (_) => setState(() => pointer = null),
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          if (activePointer != null) return;
          if (event.buttons == kSecondaryMouseButton) {
            setState(() => pointer = event.localPosition);
            widget.onNextTool?.call();
            return;
          }
          if (event.buttons != kPrimaryMouseButton) return;
          activePointer = event.pointer;
          if (widget.tool == FunTool.spray) hue = (hue + 137) % 360;
          draw(event.localPosition, start: true);
        },
        onPointerMove: (event) {
          if (event.pointer != activePointer) return;
          setState(() => pointer = event.localPosition);
          if (widget.tool != FunTool.hammer && widget.tool != FunTool.gun) {
            draw(event.localPosition);
          }
        },
        onPointerUp: (event) {
          if (event.pointer == activePointer) activePointer = null;
        },
        onPointerCancel: (event) {
          if (event.pointer == activePointer) activePointer = null;
        },
        child: Stack(
          children: [
            if (surface case final mesh?)
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _PagePainter(mesh, mesh.revision),
                  ),
                ),
              ),
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(painter: _Effects(List.of(marks))),
              ),
            ),
            if (pointer case final point?) ...[
              if (widget.tool.distortion case final strength?)
                if (lensImage case final image?)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _GlassPainter(
                          image,
                          lensSize!,
                          point,
                          strength,
                        ),
                      ),
                    ),
                  ),
              Positioned(
                left: point.dx + (widget.tool.distortion == null ? 2 : 102),
                top: point.dy + (widget.tool.distortion == null ? -24 : 80),
                child: RotationTransition(
                  turns: Tween(
                    begin: -.16,
                    end: 0.0,
                  ).animate(swing.drive(CurveTween(curve: Curves.easeOutBack))),
                  child: Icon(widget.tool.icon, size: 28),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _Effects extends CustomPainter {
  _Effects(this.marks);
  final List<List<_Layer>> marks;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final paint = Paint()
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    for (final mark in marks) {
      for (final layer in mark) {
        canvas.drawPath(
          layer.path,
          paint
            ..style = layer.width == 0
                ? PaintingStyle.fill
                : PaintingStyle.stroke
            ..color = layer.color
            ..strokeWidth = layer.width,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Effects oldDelegate) =>
      oldDelegate.marks.lastOrNull != marks.lastOrNull;
}

// Deform the texture coordinates of a page snapshot, leaving the editor intact.
class _PageMesh {
  _PageMesh(RenderRepaintBoundary viewer, double scale)
    : size = viewer.size,
      image = viewer.toImageSync(
        pixelRatio: min(scale, 4096 / viewer.size.longestSide),
      );

  final Size size;
  final ui.Image image;
  int revision = 0;
  late final spacing = max(8.0, size.longestSide / 240);
  late final columns = (size.width / spacing).ceil() + 1;
  late final rows = (size.height / spacing).ceil() + 1;
  late final points = List.generate(
    columns * rows,
    (i) => Offset((i % columns) * spacing, (i ~/ columns) * spacing),
  );
  late final samples = List.of(points);
  late final indices = <int>[
    for (int y = 0; y < rows - 1; y++)
      for (int x = 0; x < columns - 1; x++) ...[
        y * columns + x,
        y * columns + x + 1,
        (y + 1) * columns + x,
        (y + 1) * columns + x,
        y * columns + x + 1,
        (y + 1) * columns + x + 1,
      ],
  ];

  late final tints = List<Color>.filled(points.length, Colors.white);

  void apply(FunTool tool, Offset from, Offset to, double rotation, Color ink) {
    final radius = switch (tool) {
      FunTool.hammer => 96.0,
      FunTool.gun => 44.0,
      FunTool.saw => 38.0,
      FunTool.fire => 56.0,
      FunTool.spray => 28.0,
      FunTool.liquidify => 84.0,
      FunTool.convex ||
      FunTool.concave => throw StateError("Lenses are live overlays"),
    };
    final normal = Offset.fromDirection((to - from).direction + pi / 2);
    final steps = max(1, ((to - from).distance / 14).ceil());
    final delta = (to - from) / steps.toDouble();
    for (var step = 1; step <= steps; step++) {
      final center = Offset.lerp(from, to, step / steps)!;
      final left = max(0, ((center.dx - radius) / spacing).floor());
      final top = max(0, ((center.dy - radius) / spacing).floor());
      for (var y = top; y < rows && y * spacing < center.dy + radius; y++) {
        for (
          var x = left;
          x < columns && x * spacing < center.dx + radius;
          x++
        ) {
          final i = y * columns + x;
          final radial = points[i] - center;
          final weight = 1 - radial.distanceSquared / (radius * radius);
          if (weight <= 0) continue;
          final falloff = weight * weight;
          switch (tool) {
            case FunTool.convex || FunTool.concave:
              return;
            case FunTool.hammer:
              // Offset each wedge independently along the matching crack rays.
              const arc = pi / 5;
              final sector = ((radial.direction - rotation) / arc).floor();
              final angle = rotation + (sector + .5) * arc;
              samples[i] -= Offset.fromDirection(
                angle,
                (sector.isEven ? 17 : 9) * falloff,
              );
              tints[i] = Color.lerp(
                tints[i],
                Colors.blueGrey,
                (sector.isEven ? .1 : .32) * falloff,
              )!;
            case FunTool.gun:
              samples[i] -= radial * (.65 * falloff);
              tints[i] = Color.lerp(tints[i], Colors.black, .85 * falloff)!;
            case FunTool.saw:
              final side = radial.dx * normal.dx + radial.dy * normal.dy;
              samples[i] -= normal * (side.sign * 6 * falloff);
            case FunTool.fire:
              samples[i] -= Offset(4 * sin(points[i].dy / 7), 8) * falloff;
              tints[i] = Color.lerp(
                tints[i],
                const Color(0xff381908),
                falloff,
              )!;
            case FunTool.spray:
              tints[i] = Color.lerp(
                tints[i],
                ink.withAlpha(255),
                .6 * falloff,
              )!;
            case FunTool.liquidify:
              final shift = from == to ? radial * .65 : delta;
              samples[i] -= shift * falloff;
          }
        }
      }
    }
    revision++;
  }

  void dispose() => image.dispose();
}

class _PagePainter extends CustomPainter {
  _PagePainter(this.mesh, this.revision);
  final _PageMesh mesh;
  final int revision;

  @override
  void paint(Canvas canvas, Size size) {
    if (mesh.size != size) return;
    final image = mesh.image;
    final shader = ui.ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.low,
    );
    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      mesh.points,
      indices: mesh.indices,
      colors: mesh.tints,
      textureCoordinates: [
        for (final p in mesh.samples)
          Offset(
            p.dx * image.width / size.width,
            p.dy * image.height / size.height,
          ),
      ],
    );
    canvas.clipRect(Offset.zero & size);
    canvas.drawVertices(vertices, BlendMode.modulate, Paint()..shader = shader);
    vertices.dispose();
    shader.dispose();
  }

  @override
  bool shouldRepaint(_PagePainter oldDelegate) =>
      mesh != oldDelegate.mesh || revision != oldDelegate.revision;
}

// Warp a local grid with a smooth return to the original page at the edge.
class _GlassPainter extends CustomPainter {
  _GlassPainter(this.image, this.pageSize, this.center, this.strength);
  final ui.Image image;
  final Size pageSize;
  final Offset center;
  final double strength;

  static const radius = 144.0;
  static const cells = 64;
  static const stride = cells + 1;
  static final grid = List.generate(
    stride * stride,
    (i) => Offset((i % stride) * 2 / cells - 1, (i ~/ stride) * 2 / cells - 1),
  );
  static final indices = <int>[
    for (int i = 0; i < stride * cells; i++)
      if (i % stride != cells) ...[
        i,
        i + 1,
        i + stride,
        i + stride,
        i + 1,
        i + stride + 1,
      ],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size != pageSize) return;
    final positions = <Offset>[];
    final samples = <Offset>[];
    for (final p in grid) {
      final weight = max(0.0, 1 - p.distanceSquared);
      final source = center + p * (radius * (1 + strength * weight * weight));
      positions.add(center + p * radius);
      samples.add(
        Offset(
          source.dx * image.width / size.width,
          source.dy * image.height / size.height,
        ),
      );
    }
    final shader = ui.ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.low,
    );
    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      positions,
      indices: indices,
      textureCoordinates: samples,
    );
    canvas.clipRect(Offset.zero & size);
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
    );
    canvas.drawVertices(vertices, BlendMode.srcOver, Paint()..shader = shader);
    vertices.dispose();
    shader.dispose();
  }

  @override
  bool shouldRepaint(_GlassPainter oldDelegate) =>
      oldDelegate.center != center ||
      oldDelegate.strength != strength ||
      oldDelegate.image != image;
}
