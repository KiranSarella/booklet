import 'dart:async';
import 'dart:io';

import 'asset_embed_dialog.dart';

import 'package:booklet/ui/components/media/asset_embed.dart';

import 'package:booklet/ui/components/media/online_video.dart';

import 'package:booklet/ui/components/media/media_url_dialog.dart';

import 'package:booklet/application/asset_manager_controller.dart';
import 'package:booklet/business/booklet_asset.dart';
import 'package:booklet/ui/detail/assets_viewer/media_slideshow_dialog.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _AssetAction { rename, delete, preview }

class AssetsViewer extends StatefulWidget {
  const AssetsViewer({
    super.key,
    required this.controller,
    required this.isReadOnly,
    this.onExpand,
    this.shrinkWrap = false,
    this.showToolbar = true,
    this.focusNode,
    this.onFocusChange,
  });

  final AssetManagerController controller;
  final bool isReadOnly;
  final VoidCallback? onExpand;

  /// Sizes the viewer to its assets and delegates scrolling to its parent.
  final bool shrinkWrap;
  final bool showToolbar;
  final FocusNode? focusNode;
  final ValueChanged<bool>? onFocusChange;

  @override
  State<AssetsViewer> createState() => _AssetsViewerState();
}

class _AssetsViewerState extends State<AssetsViewer> {
  static const _thumbnailSizePreferenceKey = 'assets.thumbnailSizePercent';
  static const _thumbnailSizeOptions = [25, 50, 75, 100, 125, 150, 175];
  static final _thumbnailSizePercent = ValueNotifier<int?>(null);
  static final _loadThumbnailSize = _restoreThumbnailSize();

  bool _isDragging = false;

  final FocusNode _focusNode = FocusNode(debugLabel: 'assets-viewer');
  final FocusNode _sizeDropdownFocusNode = FocusNode();
  FocusNode get _effectiveFocusNode => widget.focusNode ?? _focusNode;

  static Future<void> _restoreThumbnailSize() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.get(_thumbnailSizePreferenceKey);
    if (saved is int && _thumbnailSizeOptions.contains(saved)) {
      _thumbnailSizePercent.value ??= saved;
    }
  }

  static Future<void> _setThumbnailSize(int? value) async {
    if (value == null) return;
    _thumbnailSizePercent.value = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_thumbnailSizePreferenceKey, value);
  }

  void _selectAsset(BookletAsset asset) {
    widget.controller.selectAsset(asset);
    _effectiveFocusNode.requestFocus();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _sizeDropdownFocusNode.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loadThumbnailSize);
    widget.controller.generateMissingThumbnails();
  }

  @override
  void didUpdateWidget(covariant AssetsViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      widget.controller.generateMissingThumbnails();
    }
  }

  Future<void> _addAssets({List<XFile>? files}) async {
    if (widget.isReadOnly || widget.controller.isAddingAssets) return;
    try {
      await widget.controller.addAssets(files: files);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not add assets: $error')));
    }
  }

  Future<void> _addUrl(BookletAssetKind kind) async {
    final url = await showMediaUrlDialog(context, kind.name);
    if (url == null || !mounted || widget.isReadOnly) return;
    try {
      await widget.controller.addUrl(url, kind);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not add URL: $error')));
    }
  }

  Future<void> _addEmbed() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _EmbedInputDialog(),
    );
    if (code == null || !mounted || widget.isReadOnly) return;
    try {
      await widget.controller.addEmbed(code);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not add embed: $error')));
      }
    }
  }

  Future<void> _openAsset(BookletAsset asset) async {
    if (asset.embedCode != null) {
      await showDialog<void>(
        context: context,
        builder: (_) => AssetEmbedDialog(asset: asset),
      );
      return;
    }
    if (OnlineVideo.parse(asset.path)?.provider ==
        OnlineVideoProvider.instagram) {
      final opened = await widget.controller.openWithSystemApp(asset);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Instagram.')),
        );
      }
      return;
    }
    if (asset.kind == BookletAssetKind.image ||
        asset.kind == BookletAssetKind.video) {
      final media =
          widget.controller.assets
              .where(
                (item) =>
                    item.kind == BookletAssetKind.image ||
                    item.kind == BookletAssetKind.video,
              )
              .toList()
            ..sort((left, right) {
              final byLowercaseName = left.name.toLowerCase().compareTo(
                right.name.toLowerCase(),
              );
              return byLowercaseName != 0
                  ? byLowercaseName
                  : left.name.compareTo(right.name);
            });
      await showDialog<void>(
        context: context,
        builder: (_) => MediaSlideshowDialog(
          assets: media,
          initialIndex: media.indexWhere((item) => item.id == asset.id),
          resolvePath: widget.controller.resolvePath,
          resolveThumbnailPath: widget.controller.resolveThumbnailPath,
        ),
      );
      return;
    }
    switch (asset.kind) {
      case BookletAssetKind.image:
      case BookletAssetKind.video:
        return;
      case BookletAssetKind.pdf:
      case BookletAssetKind.document:
      case BookletAssetKind.file:
        final opened = await widget.controller.openWithSystemApp(asset);
        if (!opened && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No app could open ${asset.name}.')),
          );
        }
    }
  }

  Future<void> _renameSelectedAsset() async {
    final asset = widget.controller.selectedAsset;
    if (asset == null) return;
    final extension = asset.extension;
    final baseName = extension.isEmpty
        ? asset.name
        : asset.name.substring(0, asset.name.length - extension.length - 1);
    final newBaseName = await showDialog<String>(
      context: context,
      builder: (context) =>
          _RenameAssetDialog(baseName: baseName, extension: extension),
    );
    if (newBaseName == null || newBaseName.trim().isEmpty) return;
    try {
      widget.controller.renameSelectedAsset(newBaseName);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not rename asset: $error')));
    }
  }

  Future<void> _deleteSelectedAsset() async {
    try {
      await widget.controller.deleteSelectedAsset();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not delete asset: $error')));
    }
  }

  void _runAssetAction(_AssetAction action) {
    final asset = widget.controller.selectedAsset;
    if (asset == null) return;
    switch (action) {
      case _AssetAction.rename:
        _renameSelectedAsset();
      case _AssetAction.delete:
        _deleteSelectedAsset();
      case _AssetAction.preview:
        _openAsset(asset);
    }
  }

  Widget _layoutContent(Widget child, {required bool scrollWithParent}) {
    if (scrollWithParent) return child;
    return widget.shrinkWrap ? Flexible(child: child) : Expanded(child: child);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _buildViewer(
      scrollWithParent: widget.shrinkWrap && !constraints.hasBoundedHeight,
    ),
  );

  Widget _buildViewer({required bool scrollWithParent}) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, _thumbnailSizePercent]),
      builder: (context, _) {
        final sizePercent = _thumbnailSizePercent.value ?? 100;
        final listThumbnailSize = 112 * sizePercent / 100;
        final gridThumbnailSize = 192 * sizePercent / 100;
        final selectedAsset = widget.controller.selectedAsset;
        final assets = widget.controller.assets.toList()
          ..sort((left, right) {
            final byLowercaseName = left.name.toLowerCase().compareTo(
              right.name.toLowerCase(),
            );
            return byLowercaseName != 0
                ? byLowercaseName
                : left.name.compareTo(right.name);
          });
        final colors = Theme.of(context).colorScheme;
        return Focus(
          focusNode: _effectiveFocusNode,
          onFocusChange: widget.onFocusChange,
          onKeyEvent: (_, event) {
            if ((event is! KeyDownEvent && event is! KeyRepeatEvent) ||
                _sizeDropdownFocusNode.hasFocus ||
                selectedAsset == null ||
                (event.logicalKey != LogicalKeyboardKey.arrowUp &&
                    event.logicalKey != LogicalKeyboardKey.arrowDown)) {
              return KeyEventResult.ignored;
            }
            final index = assets.indexWhere(
              (asset) => asset.id == selectedAsset.id,
            );
            final next =
                index +
                (event.logicalKey == LogicalKeyboardKey.arrowDown ? 1 : -1);
            if (index >= 0 && next >= 0 && next < assets.length) {
              widget.controller.selectAsset(assets[next]);
            }
            return KeyEventResult.handled;
          },
          child: DropTarget(
            enable: !widget.isReadOnly && !widget.controller.isAddingAssets,
            onDragEntered: (_) => setState(() => _isDragging = true),
            onDragExited: (_) => setState(() => _isDragging = false),
            onDragDone: (detail) async {
              setState(() => _isDragging = false);
              final files = <XFile>[];
              try {
                for (final file in detail.files) {
                  if (await FileSystemEntity.isFile(file.path)) files.add(file);
                }
                if (!mounted || files.isEmpty) return;
                await _addAssets(files: files);
              } catch (error) {
                if (!mounted) return;
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text('Could not add assets: $error')),
                );
              }
            },
            child: Stack(
              children: [
                Column(
                  mainAxisSize: widget.shrinkWrap
                      ? MainAxisSize.min
                      : MainAxisSize.max,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.showToolbar)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 16, 20, 12),
                        child: _AssetsToolbar(
                          trailing: widget.onExpand == null
                              ? null
                              : IconButton(
                                  tooltip: 'Expand assets',
                                  onPressed: widget.onExpand,
                                  icon: const Icon(Icons.open_in_full),
                                ),
                          children: [
                            // Icon(Icons.folder_open_outlined, color: colors.primary),
                            // const SizedBox(width: 10),
                            // Flexible(
                            //   child: Text(
                            //     folder?.title ?? 'Assets',
                            //     overflow: TextOverflow.ellipsis,
                            //     style: Theme.of(context).textTheme.titleMedium,
                            //   ),
                            // ),
                            SegmentedButton<AssetLayout>(
                              segments: const [
                                ButtonSegment(
                                  value: AssetLayout.list,
                                  icon: Icon(Icons.view_list_outlined),
                                  label: Text('List'),
                                ),
                                ButtonSegment(
                                  value: AssetLayout.icons,
                                  icon: Icon(Icons.grid_view_outlined),
                                  label: Text('Icons'),
                                ),
                              ],
                              selected: {widget.controller.layout},
                              onSelectionChanged: (selection) =>
                                  widget.controller.setLayout(selection.first),
                            ),

                            SizedBox(
                              width: 110,
                              child: Tooltip(
                                message: 'Thumbnail size',
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<int>(
                                    focusNode: _sizeDropdownFocusNode,
                                    isExpanded: true,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    value: sizePercent,
                                    items: [
                                      for (final percent
                                          in _thumbnailSizeOptions)
                                        DropdownMenuItem(
                                          value: percent,
                                          child: Text('$percent%'),
                                        ),
                                    ],
                                    onChanged: _setThumbnailSize,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (!widget.isReadOnly) ...[
                              FilledButton.icon(
                                onPressed: widget.controller.isAddingAssets
                                    ? null
                                    : () => _addAssets(),
                                icon: widget.controller.isAddingAssets
                                    ? const SizedBox.square(
                                        dimension: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.add),
                                label: const Text('Add asset'),
                              ),
                              PopupMenuButton<BookletAssetKind>(
                                tooltip: 'Add URL',
                                enabled: !widget.controller.isAddingAssets,
                                icon: const Icon(Icons.add_link),
                                onSelected: _addUrl,
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: BookletAssetKind.image,
                                    child: Text('Image URL'),
                                  ),
                                  PopupMenuItem(
                                    value: BookletAssetKind.video,
                                    child: Text('Video URL'),
                                  ),
                                ],
                              ),
                              IconButton(
                                tooltip: 'Add embed',
                                onPressed: widget.controller.isAddingAssets
                                    ? null
                                    : _addEmbed,
                                icon: const Icon(Icons.code),
                              ),
                              PopupMenuButton<_AssetAction>(
                                enabled: selectedAsset != null,
                                tooltip: 'More asset options',
                                onSelected: _runAssetAction,
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: _AssetAction.rename,
                                    child: ListTile(
                                      leading: Icon(Icons.edit_outlined),
                                      title: Text('Rename'),
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: _AssetAction.delete,
                                    child: ListTile(
                                      leading: Icon(Icons.delete_outline),
                                      title: Text('Delete'),
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: _AssetAction.preview,
                                    child: ListTile(
                                      leading: Icon(Icons.open_in_full),
                                      title: Text('Preview'),
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    if (widget.showToolbar) const Divider(height: 1),
                    _layoutContent(
                      assets.isEmpty
                          ? SizedBox(
                              height: widget.shrinkWrap ? 280 : null,
                              child: Center(
                                child: Text(
                                  'No assets in this folder',
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            )
                          : widget.controller.layout == AssetLayout.list
                          ? ListView.separated(
                              shrinkWrap: widget.shrinkWrap,
                              primary: widget.shrinkWrap ? false : null,
                              physics: scrollWithParent
                                  ? const NeverScrollableScrollPhysics()
                                  : null,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              itemCount: assets.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) => _AssetListTile(
                                asset: assets[index],
                                thumbnailSize: listThumbnailSize,
                                thumbnailPath: widget.controller
                                    .resolveThumbnailPath(assets[index]),
                                isSelected:
                                    selectedAsset?.id == assets[index].id,
                                onTap: () => _selectAsset(assets[index]),
                                onDoubleTap: () => _openAsset(assets[index]),
                              ),
                            )
                          : GridView.builder(
                              shrinkWrap: widget.shrinkWrap,
                              primary: widget.shrinkWrap ? false : null,
                              physics: scrollWithParent
                                  ? const NeverScrollableScrollPhysics()
                                  : null,
                              padding: const EdgeInsets.all(20),
                              gridDelegate:
                                  SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: gridThumbnailSize + 84,
                                    mainAxisExtent: gridThumbnailSize + 68,
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 10,
                                  ),
                              itemCount: assets.length,
                              itemBuilder: (context, index) => _AssetIconTile(
                                asset: assets[index],
                                thumbnailSize: gridThumbnailSize,
                                thumbnailPath: widget.controller
                                    .resolveThumbnailPath(assets[index]),
                                isSelected:
                                    selectedAsset?.id == assets[index].id,
                                onTap: () => _selectAsset(assets[index]),
                                onDoubleTap: () => _openAsset(assets[index]),
                              ),
                            ),
                      scrollWithParent: scrollWithParent,
                    ),
                  ],
                ),
                if (_isDragging &&
                    !widget.isReadOnly &&
                    !widget.controller.isAddingAssets)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          color: colors.primaryContainer.withValues(alpha: 0.9),
                          border: Border.all(color: colors.primary, width: 2),
                        ),
                        alignment: Alignment.center,
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.file_download_outlined, size: 40),
                            SizedBox(height: 12),
                            Text('Drop files to add assets'),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RenameAssetDialog extends StatefulWidget {
  const _RenameAssetDialog({required this.baseName, required this.extension});

  final String baseName;
  final String extension;

  @override
  State<_RenameAssetDialog> createState() => _RenameAssetDialogState();
}

class _RenameAssetDialogState extends State<_RenameAssetDialog> {
  late final TextEditingController _textController = TextEditingController(
    text: widget.baseName,
  );

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename asset'),
      content: TextField(
        autofocus: true,
        controller: _textController,
        decoration: InputDecoration(
          labelText: 'File name',
          suffixText: widget.extension.isEmpty ? null : '.${widget.extension}',
        ),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_textController.text),
          child: const Text('Rename'),
        ),
      ],
    );
  }
}

class _AssetListTile extends StatelessWidget {
  const _AssetListTile({
    required this.asset,
    required this.thumbnailSize,
    required this.thumbnailPath,
    required this.isSelected,
    required this.onTap,
    required this.onDoubleTap,
  });

  final BookletAsset asset;
  final double thumbnailSize;
  final String? thumbnailPath;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: isSelected ? colors.secondaryContainer : null,
      child: InkWell(
        onTap: onTap,
        onDoubleTap: onDoubleTap,
        child: SizedBox(
          height: thumbnailSize + 20,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _AssetIcon(
                  asset: asset,
                  size: thumbnailSize,
                  thumbnailPath: thumbnailPath,
                  onPlay: onDoubleTap,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        asset.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        asset.embedCode != null
                            ? 'Embed'
                            : asset.kind == BookletAssetKind.video
                            ? 'Video'
                            : asset.extension.isEmpty
                            ? 'File'
                            : asset.extension,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AssetIconTile extends StatelessWidget {
  const _AssetIconTile({
    required this.asset,
    required this.thumbnailSize,
    required this.thumbnailPath,
    required this.isSelected,
    required this.onTap,
    required this.onDoubleTap,
  });

  final BookletAsset asset;
  final double thumbnailSize;
  final String? thumbnailPath;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      onDoubleTap: onDoubleTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? colors.secondaryContainer : null,
          border: Border.all(
            color: isSelected ? colors.primary : Colors.transparent,
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: _AssetIcon(
                asset: asset,
                size: thumbnailSize,
                thumbnailPath: thumbnailPath,
                onPlay: onDoubleTap,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              asset.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurface, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssetIcon extends StatelessWidget {
  const _AssetIcon({
    required this.asset,
    required this.size,
    this.thumbnailPath,
    this.onPlay,
  });

  final VoidCallback? onPlay;
  final BookletAsset asset;
  final double size;
  final String? thumbnailPath;

  @override
  Widget build(BuildContext context) {
    if (asset.embedCode != null &&
        asset.kind != BookletAssetKind.video &&
        asset.thumbnailPath == null) {
      return Icon(
        Icons.code,
        size: size,
        color: Theme.of(context).colorScheme.primary,
      );
    }
    final (icon, color) = switch (asset.kind) {
      BookletAssetKind.image => (Icons.image_outlined, Colors.teal),
      BookletAssetKind.video => (Icons.movie_outlined, Colors.deepOrange),
      BookletAssetKind.pdf => (Icons.picture_as_pdf_outlined, Colors.red),
      BookletAssetKind.document => (Icons.description_outlined, Colors.blue),
      BookletAssetKind.file => (Icons.insert_drive_file_outlined, Colors.grey),
    };
    final preview = thumbnailPath == null
        ? Icon(icon, size: size, color: color)
        : ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: Image.file(
              File(thumbnailPath!),
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Icon(icon, size: size, color: color),
            ),
          );
    if (asset.kind != BookletAssetKind.video) return preview;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          preview,
          Tooltip(
            message: 'Play video',
            child: GestureDetector(
              onTap: onPlay,
              child: Icon(
                Icons.play_circle_fill,
                size: size * 0.5,
                color: Colors.white,
                shadows: const [Shadow(blurRadius: 4, color: Colors.black87)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssetsToolbar extends StatelessWidget {
  const _AssetsToolbar({required this.children, this.trailing});

  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final controls = Wrap(
      spacing: 4,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: controls),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

class _EmbedInputDialog extends StatefulWidget {
  const _EmbedInputDialog();
  @override
  State<_EmbedInputDialog> createState() => _EmbedInputDialogState();
}

class _EmbedInputDialogState extends State<_EmbedInputDialog> {
  final _controller = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add embed'),
    content: SizedBox(
      width: 520,
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paste code from a provider’s Share → Embed option to display its player, post, map, or interactive widget inside Booklet.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controller,
              autofocus: true,
              minLines: 5,
              maxLines: 9,
              decoration: const InputDecoration(
                labelText: 'Embed code',
                hintText: '<iframe src="https://…"></iframe>',
                helperText:
                    'Supports iframe embeds and Instagram or X post embeds.',
              ),
              validator: (value) => AssetEmbed.parse(value ?? '') == null
                  ? 'Enter supported embed code with a valid web address.'
                  : null,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Add')),
    ],
  );
}
