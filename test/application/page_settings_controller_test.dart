import 'package:booklet/ui/detail/editor/page_settings/page_decoration_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:booklet/ui/detail/editor/page_settings/page_texture_painter.dart';
import 'package:booklet/application/appearance_mode.dart';
import 'package:booklet/application/document_settings_controller.dart';
import 'package:booklet/application/page_settings_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Page texture', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    test('legacy Floral migrates to a standalone border', () async {
      SharedPreferences.setMockInitialValues({
        'editor.palette.light.texture': 'floral',
      });
      final pages = PageSettingsController(DocumentSettingsController());
      await pages.load();
      expect(pages.textureEnabled, isFalse);
      expect(pages.borderEnabled, isTrue);
      expect(pages.borderStyle, PageBorderStyle.floral);
      pages.updateTexture(PageTexture.grid);
      pages.updateBorder(PageBorderStyle.diwali);
      pages.setBorderEnabled(false);
      await Future<void>.delayed(Duration.zero);
      final restored = PageSettingsController(DocumentSettingsController());
      await restored.load();
      expect(restored.textureEnabled, isTrue);
      expect(restored.texture, PageTexture.grid);
      expect(restored.borderEnabled, isFalse);
      restored.setBorderEnabled(true);
      expect(restored.borderStyle, PageBorderStyle.diwali);
    });
    testWidgets('texture and border galleries switch independently', (
      tester,
    ) async {
      final pages = PageSettingsController(DocumentSettingsController());
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: SingleChildScrollView(
                  child: ListenableBuilder(
                    listenable: pages,
                    builder: (_, _) => PageDecorationSettings(settings: pages),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(String label) async {
        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('Texture Pattern');
      expect(find.text('None'), findsNothing);
      await tap('Grid');
      await tap('Page Borders');
      for (final style in PageBorderStyle.values) {
        await tap(style.label);
        expect(pages.borderStyle, style);
      }
      await tap('Texture Pattern');
      expect(pages.borderEnabled, isTrue);
      expect(pages.textureEnabled, isFalse);
      await tap('Texture Pattern');
      expect(pages.texture, PageTexture.grid);
      expect(pages.borderStyle, PageBorderStyle.values.last);
    });
    test('custom themes restore their own image', () async {
      final pages = PageSettingsController(DocumentSettingsController());
      pages.setBackgroundImage('first.png');
      expect(pages.backgroundColorTransparency, 32);
      pages.updateBackgroundColorTransparency(75);
      await pages.addCurrentTheme('Card');
      pages.updateBackgroundColorTransparency(0);
      pages.setBackgroundImage('second.png');
      await Future<void>.delayed(Duration.zero);
      final restored = PageSettingsController(DocumentSettingsController());
      await restored.load();
      expect(restored.backgroundImage, 'second.png');
      expect(restored.backgroundColorTransparency, 0);
      restored.updateAppearanceMode(EditorAppearanceMode.dark);
      expect(restored.backgroundColorTransparency, 32);
      restored.updateAppearanceMode(EditorAppearanceMode.light);
      restored.applyTheme(restored.themes.last);
      expect(restored.backgroundColorTransparency, 75);
      expect(restored.texture, PageTexture.image);
      expect(restored.backgroundImage, 'first.png');
    });
    testWidgets(
      'dragging transparency updates the existing image layer before saving',
      (tester) async {
        final pages = PageSettingsController(DocumentSettingsController());
        pages.setBackgroundImage('card.png');
        pages.updateBorder(PageBorderStyle.gold);
        await tester.pumpWidget(
          MaterialApp(
            home: SingleChildScrollView(
              child: SizedBox(
                height: 1200,
                child: PageArtwork(
                  theme: pages,
                  viewportHeight: 600,
                  pageTop: 0,
                ),
              ),
            ),
          ),
        );
        final image = find.descendant(
          of: find.byType(PageArtwork),
          matching: find.byType(Image),
        );
        final border = find.descendant(
          of: find.byType(PageArtwork),
          matching: find.byType(CustomPaint),
        );
        expect(border, findsOneWidget);
        expect(
          find.ancestor(of: border, matching: find.byType(Opacity)),
          findsNothing,
        );
        final original = tester.element(image);
        final layer = tester.renderObject<RenderOpacity>(
          find.ancestor(of: image, matching: find.byType(Opacity)).first,
        );
        expect(layer.opacity, .32);
        for (final percent in [0, 64, 100]) {
          pages.updateBackgroundColorTransparency(percent, persist: false);
          await tester.pump();
          expect(layer.opacity, percent / 100);
          expect(tester.element(image), same(original));
        }
      },
    );
    testWidgets('rich artwork stays in the viewport while the page scrolls', (
      tester,
    ) async {
      final pages = PageSettingsController(DocumentSettingsController());
      pages.updateBorder(PageBorderStyle.floral);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      for (final pattern in PageTexture.values.where(
        (p) => p.fixed && p != PageTexture.image,
      )) {
        pages.updateTexture(pattern);
        await tester.pumpWidget(
          MaterialApp(
            home: SingleChildScrollView(
              controller: scroll,
              child: SizedBox(
                height: 3000,
                child: PageArtwork(
                  theme: pages,
                  viewportHeight: 600,
                  pageTop: 0,
                ),
              ),
            ),
          ),
        );
        final painted = find.descendant(
          of: find.byType(PageArtwork),
          matching: find.byType(CustomPaint),
        );
        expect(painted, findsNWidgets(2));
        expect(tester.getSize(painted.first).height, 600);
        scroll.jumpTo(1200);
        await tester.pump();
        expect(tester.getTopLeft(painted.first).dy, 0);
        expect(tester.getTopLeft(painted.last).dy, 0);
        scroll.jumpTo(0);
        await tester.pump();
      }
    });
    test('Auto restores separate light and dark patterns', () async {
      final app = DocumentSettingsController();
      final pages = PageSettingsController(app);
      await pages.load();
      expect(pages.textureEnabled, isFalse);
      pages.updateTexture(PageTexture.grid);
      pages.updateAppearanceMode(EditorAppearanceMode.dark);
      expect(pages.textureEnabled, isFalse);
      pages.updateTexture(PageTexture.dots);
      pages.updateAppearanceMode(EditorAppearanceMode.auto);
      await Future<void>.delayed(Duration.zero);
      final restored = PageSettingsController(app);
      await restored.load();
      expect(restored.texture, PageTexture.grid);
      app.updateAppearanceMode(DocumentAppearanceMode.dark);
      expect(restored.texture, PageTexture.dots);
    });
  });
}
