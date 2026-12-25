import 'package:booklet/ui/presentation_overlay.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Only laser drags leave trails that fade after release', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PresentationOverlay(
          tool: PresentationTool.laser,
          onNextTool: () {},
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(20, 20));
    await mouse.moveTo(const Offset(50, 50));
    await tester.pump();
    final trails = find.descendant(
      of: find.byType(PresentationOverlay),
      matching: find.byType(TweenAnimationBuilder<double>),
    );
    expect(trails, findsNothing);
    await mouse.down(const Offset(50, 50));
    await mouse.moveTo(const Offset(100, 80));
    await mouse.moveTo(const Offset(150, 50));
    await mouse.up();
    await tester.pump();
    expect(trails, findsOneWidget);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2500));
    expect(trails, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 516));
    await tester.pump();
    expect(trails, findsNothing);
    await mouse.removePointer();
  });

  testWidgets(
    'Presentation tools follow the mouse and intercept editor clicks',
    (tester) async {
      var tool = PresentationTool.laser;
      var clicks = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (_, update) => Stack(
              fit: StackFit.expand,
              children: [
                Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (_) => clicks++,
                ),
                PresentationOverlay(
                  tool: tool,
                  onNextTool: () => update(() => tool = tool.next),
                ),
              ],
            ),
          ),
        ),
      );
      final mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      const center = Offset(250, 200);
      await mouse.addPointer(location: center);
      await tester.pump();
      await tester.tapAt(center);
      await mouse.down(center);
      await mouse.up();
      await tester.pump();
      expect(tool, PresentationTool.magnifier);
      final lens = find.byType(RawMagnifier);
      expect(tester.getCenter(lens), center);
      const target = Offset(400, 300);
      await mouse.moveTo(target);
      await tester.pump();
      expect(tester.getCenter(lens), target);
      await mouse.down(target);
      await mouse.up();
      await tester.pump();
      expect(tool, PresentationTool.spotlight);
      expect(lens, findsNothing);
      expect(clicks, 0);
      await mouse.removePointer();
    },
  );
}
