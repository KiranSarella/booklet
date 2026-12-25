import 'dart:io';

import 'package:flutter/material.dart';
import 'package:booklet/application/page_settings_controller.dart';

import 'background_image.dart';
import 'page_texture_painter.dart';
import 'page_border_painter.dart';

class PageDecorationSettings extends StatelessWidget {
  const PageDecorationSettings({super.key, required this.settings});
  final PageSettingsController settings;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Divider(),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Texture Pattern'),
          value: settings.textureEnabled,
          onChanged: settings.setTextureEnabled,
        ),
        if (settings.textureEnabled) ...[
          _gallery([
            for (final texture in PageTexture.values.where(
              (t) => t != PageTexture.image,
            ))
              _tile(
                context,
                texture.label,
                settings.texture == texture,
                PageTexturePainter(
                  texture,
                  settings.pageBackgroundColor,
                  preview: true,
                ),
                () => settings.updateTexture(texture),
              ),
          ]),
          const SizedBox(height: 12),
          _BackgroundPicker(settings: settings),
        ],
        const Divider(),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Page Borders'),
          value: settings.borderEnabled,
          onChanged: settings.setBorderEnabled,
        ),
        if (settings.borderEnabled)
          _gallery([
            for (final border in PageBorderStyle.values)
              _tile(
                context,
                border.label,
                settings.borderStyle == border,
                PageBorderPainter(
                  border,
                  preview: true,
                  dark: settings.pageBackgroundColor.computeLuminance() < .35,
                ),
                () => settings.updateBorder(border),
              ),
          ]),
        const Divider(),
      ],
    );
  }

  Widget _gallery(List<Widget> children) => LayoutBuilder(
    builder: (context, box) {
      final columns = (box.maxWidth / 108).floor().clamp(1, 3);
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final child in children)
            SizedBox(
              width: (box.maxWidth - 8 * (columns - 1)) / columns,
              child: child,
            ),
        ],
      );
    },
  );
  Widget _tile(
    BuildContext context,
    String label,
    bool selected,
    CustomPainter painter,
    VoidCallback choose,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: choose,
        borderRadius: BorderRadius.circular(8),
        child: Column(
          children: [
            Container(
              height: 62,
              width: double.infinity,
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                color: settings.pageBackgroundColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: selected ? colors.primary : colors.outlineVariant,
                  width: selected ? 2 : 1,
                ),
              ),
              child: CustomPaint(painter: painter),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected ? colors.primary : colors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackgroundPicker extends StatefulWidget {
  const _BackgroundPicker({required this.settings});
  final PageSettingsController settings;
  @override
  State<_BackgroundPicker> createState() => _BackgroundPickerState();
}

class _BackgroundPickerState extends State<_BackgroundPicker> {
  bool busy = false;
  String? error;
  Future<void> choose() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final path = await pickBackgroundImage();
      if (mounted && path != null) widget.settings.setBackgroundImage(path);
    } catch (e) {
      if (mounted) {
        error = e is FormatException
            ? e.message
            : 'Could not load image. Try a PNG, JPEG or WebP file.';
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.settings.backgroundImage;
    final transparency = widget.settings.backgroundColorTransparency;
    final active = path != null && widget.settings.texture == PageTexture.image;
    final colors = Theme.of(context).colorScheme;
    final thumbnail = Semantics(
      button: true,
      selected: active,
      label: 'Use background image',
      child: InkWell(
        onTap: busy
            ? null
            : path == null
            ? choose
            : () => widget.settings.updateTexture(PageTexture.image),
        child: Container(
          width: 96,
          height: 80,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active ? colors.primary : colors.outlineVariant,
              width: active ? 2 : 1,
            ),
          ),
          child: path == null
              ? const Icon(Icons.add_photo_alternate_outlined)
              : Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  cacheWidth: 256,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.broken_image_outlined),
                ),
        ),
      ),
    );
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton(
          onPressed: busy ? null : choose,
          child: Text(
            busy
                ? 'Importing…'
                : path == null
                ? 'Set image'
                : 'Replace image',
          ),
        ),
        if (path != null) ...[
          Text(
            'Color transparency · $transparency%',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          Slider(
            value: transparency.toDouble(),
            max: 100,
            divisions: 100,
            label: '$transparency%',
            semanticFormatterCallback: (value) =>
                '${value.round()}% transparent',
            onChanged: active
                ? (value) => widget.settings.updateBackgroundColorTransparency(
                    value.round(),
                    persist: false,
                  )
                : null,
            onChangeEnd: active
                ? (value) => widget.settings.updateBackgroundColorTransparency(
                    value.round(),
                  )
                : null,
          ),
        ],
      ],
    );
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, box) => box.maxWidth < 220
              ? Column(children: [thumbnail, controls])
              : Row(
                  children: [
                    thumbnail,
                    const SizedBox(width: 12),
                    Expanded(child: controls),
                  ],
                ),
        ),
        if (error != null) Text(error!, style: TextStyle(color: colors.error)),
      ],
    );
  }
}
