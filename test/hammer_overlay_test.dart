import 'package:flutter/rendering.dart';
import 'package:flutter/gestures.dart';
import 'package:booklet/ui/hammer_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('tools change page pixels and exiting restores them', (
    tester,
  ) async {
    final viewer = GlobalKey();
    final output = GlobalKey();
    Widget app(FunTool? tool) => MaterialApp(
      home: RepaintBoundary(
        key: output,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              key: viewer,
              child: const Row(
                children: [
                  Expanded(
                    child: ColoredBox(
                      color: Colors.black,
                      child: SizedBox.expand(),
                    ),
                  ),
                  Expanded(
                    child: ColoredBox(
                      color: Colors.white,
                      child: SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
            if (tool != null) HammerOverlay(tool: tool, viewerKey: viewer),
          ],
        ),
      ),
    );
    Future<int?> red([int x = 410, int y = 300]) => tester.runAsync(() async {
      final boundary =
          output.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final data = await image.toByteData();
      final value = data!.getUint8((image.width * y + x) * 4);
      image.dispose();
      return value;
    });
    for (final entry in {
      FunTool.hammer: 460,
      FunTool.gun: 446,
      FunTool.fire: 450,
      FunTool.spray: 430,
    }.entries) {
      await tester.pumpWidget(app(entry.key));
      await tester.tapAt(const Offset(420, 300));
      await tester.pumpAndSettle();
      expect(await red(entry.value), lessThan(255), reason: entry.key.label);
      await tester.pumpWidget(app(null));
      await tester.pumpAndSettle();
      expect(await red(entry.value), 255);
    }
    for (final lens in [FunTool.convex, FunTool.concave]) {
      await tester.pumpWidget(app(lens));
      await tester.tapAt(const Offset(370, 300));
      await tester.pumpAndSettle();
      expect(await red(410), lens == FunTool.convex ? 0 : 255);
      expect(await red(392), lens == FunTool.convex ? 0 : 255);
      // The same straight edge bends back toward its original position.
      expect(await red(410, 405), 255);
      expect(await red(392, 405), 0);
      await tester.pumpWidget(app(null));
      await tester.pumpAndSettle();
      expect(await red(392), 0);
      expect(await red(410), 255);
    }
    await tester.pumpWidget(app(FunTool.saw));
    await tester.dragFrom(const Offset(388, 270), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(await red(402), lessThan(255));
    await tester.pumpWidget(app(null));
    await tester.pumpAndSettle();
    expect(await red(402), 255);
    await tester.pumpWidget(app(FunTool.liquidify));
    expect(await red(), 255);
    await tester.dragFrom(const Offset(390, 300), const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(await red(), 0);
    await tester.pumpWidget(app(null));
    await tester.pumpAndSettle();
    expect(await red(), 255);
  });

  testWidgets('right-click cycles through tools and wraps to hammer', (
    tester,
  ) async {
    var tool = FunTool.hammer;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (_, update) => HammerOverlay(
            tool: tool,
            onNextTool: () => update(() => tool = tool.next),
          ),
        ),
      ),
    );
    for (final next in [...FunTool.values.skip(1), FunTool.hammer]) {
      await tester.tapAt(
        const Offset(100, 100),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(next.icon), findsOneWidget);
    }
  });

  testWidgets('switching tools retains the overlay during strokes', (
    tester,
  ) async {
    State? original;
    for (final tool in FunTool.values) {
      await tester.pumpWidget(MaterialApp(home: HammerOverlay(tool: tool)));
      final state = tester.state(find.byType(HammerOverlay));
      original ??= state;
      expect(state, same(original));
      await tester.dragFrom(const Offset(100, 150), const Offset(220, 40));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('hammer intercepts viewer taps until removed', (tester) async {
    var taps = 0;
    Widget viewer(bool active) => MaterialApp(
      home: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
          ),
          if (active) const HammerOverlay(),
        ],
      ),
    );
    await tester.pumpWidget(viewer(true));
    await tester.tapAt(const Offset(120, 100));
    await tester.pumpAndSettle();
    expect(taps, 0);
    await tester.pumpWidget(viewer(false));
    await tester.tapAt(const Offset(120, 100));
    expect(taps, 1);
  });
}
