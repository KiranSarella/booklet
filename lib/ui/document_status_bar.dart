import 'presentation_overlay.dart';
import 'hammer_overlay.dart';
import 'detail/editor/reading_metrics.dart';

import 'package:flutter/material.dart';
import 'package:booklet/application/appearance_mode.dart';
import 'package:booklet/ui/detail/editor/page_settings/page_settings_view.dart';
import 'package:booklet/ui/detail/editor/page_settings/page_settings_vm.dart';
import 'package:booklet/application/document_settings_controller.dart';
import 'package:booklet/application/page_settings_controller.dart';

class DocumentStatusBar extends StatelessWidget {
  const DocumentStatusBar({
    super.key,
    required this.documentPath,
    required this.reading,
    required this.onJump,
    required this.pageSettingsController,
    required this.documentSettingsController,
    this.presentation,
    this.onPresentationChanged,
    this.tool,
    this.onToolChanged,
    this.onUndo,
    this.onRedo,
    this.onScrollToTop,
    this.onScrollToBottom,
  });

  final String? documentPath;
  final ValueNotifier<ReadingMetrics> reading;
  final ValueChanged<int> onJump;

  Future<void> _jump(BuildContext context) async {
    final form = GlobalKey<FormState>();
    String input = '';
    final page = await showDialog<int>(
      context: context,
      builder: (context) {
        void submit() {
          if (form.currentState!.validate()) {
            Navigator.pop(context, int.parse(input.trim()));
          }
        }

        return AlertDialog(
          title: const Text('Go to page'),
          content: Form(
            key: form,
            child: TextFormField(
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Page number (1–${reading.value.total})',
              ),
              onChanged: (value) => input = value,
              onFieldSubmitted: (_) => submit(),
              validator: (value) {
                final number = int.tryParse(value?.trim() ?? '');
                if (number == null ||
                    number < 1 ||
                    number > reading.value.total) {
                  return 'Enter a page from 1 to ${reading.value.total}';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: submit, child: const Text('Go')),
          ],
        );
      },
    );
    if (page != null && context.mounted) onJump(page);
  }

  final PresentationTool? presentation;
  final ValueChanged<PresentationTool?>? onPresentationChanged;
  final FunTool? tool;
  final ValueChanged<FunTool?>? onToolChanged;
  final VoidCallback? onUndo;
  final VoidCallback? onRedo;
  final VoidCallback? onScrollToTop;
  final VoidCallback? onScrollToBottom;
  final PageSettingsController pageSettingsController;
  final DocumentSettingsController documentSettingsController;

  @override
  Widget build(BuildContext context) {
    final fileName = documentPath?.split(RegExp(r'[/\\]')).last;
    final colors = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: Listenable.merge([
        pageSettingsController,
        documentSettingsController,
      ]),
      builder: (context, _) => Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, size) => ValueListenableBuilder(
                  valueListenable: reading,
                  builder: (context, value, _) {
                    final words =
                        '${MaterialLocalizations.of(context).formatDecimal(value.words)} ${value.words == 1 ? "word" : "words"}';
                    final details =
                        '$words  ·  ${value.minutes} min read  ·  ${value.progress}%';
                    final page = 'Page ${value.current} of ${value.total}';
                    final name = fileName == null || fileName.isEmpty
                        ? 'Untitled booklet'
                        : fileName;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (size.maxWidth > 420)
                          Expanded(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ),
                        if (onPresentationChanged case final select?)
                          PopupMenuButton<PresentationTool>(
                            tooltip: presentation == null
                                ? 'Presentation Tools'
                                : '${presentation!.label} · Right-click to switch · Esc to exit',
                            initialValue: presentation,
                            onSelected: select,
                            itemBuilder: (_) => [
                              for (final option in PresentationTool.values)
                                PopupMenuItem(
                                  value: option,
                                  child: Row(
                                    children: [
                                      Icon(option.icon, size: 18),
                                      const SizedBox(width: 10),
                                      Text(option.label),
                                    ],
                                  ),
                                ),
                              if (presentation != null) ...[
                                const PopupMenuDivider(),
                                PopupMenuItem(
                                  onTap: () => select(null),
                                  child: const Text('Exit presentation tools'),
                                ),
                              ],
                            ],
                            child: SizedBox(
                              width: 36,
                              height: 26,
                              child: Icon(
                                presentation?.icon ?? Icons.co_present,
                                size: 18,
                                color: presentation == null
                                    ? colors.onSurfaceVariant
                                    : colors.primary,
                              ),
                            ),
                          ),
                        if (onToolChanged case final change?)
                          Tooltip(
                            message: tool == null
                                ? 'Fun mode · Right-click to switch tools'
                                : '${tool!.label} · Right-click to switch tools · Click or press Esc to exit',
                            child: GestureDetector(
                              onSecondaryTap: () =>
                                  change((tool ?? FunTool.hammer).next),
                              child: OutlinedButton(
                                onPressed: () => change(
                                  tool == null ? FunTool.hammer : null,
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(38, 20),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                  ),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  shape: const StadiumBorder(),
                                  side: BorderSide(
                                    color: tool == null
                                        ? colors.outline
                                        : colors.primary,
                                    width: .8,
                                  ),
                                  backgroundColor: tool == null
                                      ? null
                                      : colors.primaryContainer,
                                  foregroundColor: tool == null
                                      ? colors.onSurfaceVariant
                                      : colors.onPrimaryContainer,
                                ),
                                child: const Text(
                                  'fun',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w300,
                                    letterSpacing: .6,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Flexible(
                          flex: 3,
                          child: Tooltip(
                            message:
                                'Go to page  ·  $page\n$details\nEstimated at 225 words/min plus 10 seconds per visual or media item',
                            child: InkWell(
                              onTap: () => _jump(context),
                              child: Align(
                                alignment: Alignment.centerRight,
                                widthFactor: 1,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      size.maxWidth > 310
                                          ? '$page  ·  $details'
                                          : size.maxWidth > 120
                                          ? page
                                          : '${value.current}/${value.total}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(color: colors.primary),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            _StatusAction(
              tooltip: 'Scroll to top (Alt+↑)',
              icon: Icons.vertical_align_top,
              onPressed: onScrollToTop,
            ),
            _StatusAction(
              tooltip: 'Scroll to bottom (Alt+↓)',
              icon: Icons.vertical_align_bottom,
              onPressed: onScrollToBottom,
            ),
            const SizedBox(width: 18),
            _StatusAction(tooltip: 'Undo', icon: Icons.undo, onPressed: onUndo),
            _StatusAction(tooltip: 'Redo', icon: Icons.redo, onPressed: onRedo),
            const SizedBox(width: 18),
            _StatusAction(
              tooltip: 'Decrease page font size',
              icon: Icons.remove,
              onPressed: pageSettingsController.decreaseFontSize,
            ),
            _StatusAction(
              tooltip: 'Reset page font size',
              icon: Icons.format_size,
              onPressed: () => pageSettingsController.resetFontSize(),
            ),
            _StatusAction(
              tooltip: 'Increase page font size',
              icon: Icons.add,
              onPressed: pageSettingsController.increaseFontSize,
            ),
            const SizedBox(width: 18),
            _StatusAction(
              tooltip: 'Appearance',
              icon: Icons.palette_outlined,
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => PageSettingsDialog(
                  viewModel: PageSettingsVM(
                    pageSettingsController: pageSettingsController,
                    documentSettingsController: documentSettingsController,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            _AppearancePicker<EditorAppearanceMode>(
              tooltip: 'Page appearance',
              modes: EditorAppearanceMode.values,
              selected: pageSettingsController.appearanceMode,
              onSelected: pageSettingsController.updateAppearanceMode,
            ),
            const SizedBox(width: 4),
            _AppearancePicker<DocumentAppearanceMode>(
              tooltip: 'App appearance',
              modes: DocumentAppearanceMode.values,
              selected: documentSettingsController.appearanceMode,
              onSelected: documentSettingsController.updateAppearanceMode,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusAction extends StatelessWidget {
  const _StatusAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
    ),
  );
}

class _AppearancePicker<T extends Enum> extends StatelessWidget {
  const _AppearancePicker({
    required this.tooltip,
    required this.modes,
    required this.selected,
    required this.onSelected,
  });

  final String tooltip;
  final List<T> modes;
  final T selected;
  final ValueChanged<T> onSelected;

  static const _icons = [
    Icons.light_mode_outlined,
    Icons.dark_mode_outlined,
    Icons.brightness_auto_outlined,
  ];
  static const _labels = ['Light', 'Dark', 'Auto'];

  @override
  Widget build(BuildContext context) => MenuAnchor(
    style: const MenuStyle(alignment: Alignment.topCenter),
    menuChildren: [
      for (final mode in modes)
        MenuItemButton(
          leadingIcon: Icon(_icons[mode.index], size: 18),
          trailingIcon: mode == selected
              ? const Icon(Icons.check, size: 16)
              : null,
          onPressed: () => onSelected(mode),
          child: Text(_labels[mode.index]),
        ),
    ],
    builder: (context, controller, child) => _StatusAction(
      tooltip: '$tooltip: ${_labels[selected.index]}',
      icon: _icons[selected.index],
      onPressed: () {
        if (controller.isOpen) {
          controller.close();
        } else {
          controller.open();
        }
      },
    ),
  );
}
