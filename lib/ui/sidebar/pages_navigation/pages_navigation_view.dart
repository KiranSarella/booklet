import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pages_navigation_vm.dart';
import 'navigation_menu.dart';
import 'navigation_node.dart';

typedef NavigationNodeMoveCallback = void Function(
  NavigationNode source,
  NavigationNode target,
  bool before,
  bool into,
);

enum _NavigationDropZone { before, after, into }

class PagesNavigationView extends StatefulWidget {
  const PagesNavigationView({
    super.key,
    required this.controller,
    required this.width,
    required this.isReadOnly,
    required this.onPageSelected,
    required this.onCreateGroup,
    required this.onAddPageBelow,
    required this.onAddChildPage,
    required this.onAddAssetsFolderInside,
    required this.onAddAssetsFolderBelow,
    required this.onRenameNode,
    required this.onDeleteNode,
    required this.onDuplicateNode,
    required this.onCopyNode,
    required this.onPasteNode,
    required this.canPasteNode,
    required this.canMoveNode,
    required this.onMoveNode,
    required this.onChanged,
    this.onCopyPages,
    this.onDeletePages,
    this.onPagesMoved,
    this.onSearch,
    this.searchPanel,
  });

  static const double minWidth = 200;
  static const double maxWidth = 420;
  static const double defaultWidth = 282;

  final Future<void> Function(Set<NavigationNode>)? onCopyPages;
  final Future<void> Function(Set<NavigationNode>)? onDeletePages;
  final VoidCallback? onPagesMoved;
  final VoidCallback? onSearch;
  final Widget? searchPanel;
  final PagesNavigationVM controller;
  final double width;
  final bool isReadOnly;
  final ValueChanged<NavigationNode> onPageSelected;
  final VoidCallback onCreateGroup;
  final VoidCallback onAddPageBelow;
  final VoidCallback onAddChildPage;
  final VoidCallback onAddAssetsFolderBelow;
  final VoidCallback onAddAssetsFolderInside;
  final ValueChanged<String> onRenameNode;
  final VoidCallback onDeleteNode;
  final VoidCallback onDuplicateNode;
  final VoidCallback onCopyNode;
  final VoidCallback onPasteNode;
  final bool canPasteNode;
  final bool Function(
    NavigationNode source,
    NavigationNode target, {
    required bool into,
  })
  canMoveNode;
  final NavigationNodeMoveCallback onMoveNode;
  final VoidCallback onChanged;

  @override
  State<PagesNavigationView> createState() => _PagesNavigationViewState();
}

class _PagesNavigationViewState extends State<PagesNavigationView> {
  NavigationNode? _editingNode;

  NavigationNode? _rangeAnchor;
  NavigationNode? _rangeEnd;
  Set<NavigationNode> _range = {};
  bool _batchBusy = false;

  Set<NavigationNode> get _selectedPages =>
      !widget.isReadOnly && _rangeAnchor == widget.controller.selectedNode
      ? _range
      : const {};

  Iterable<NavigationNode> _visiblePages(Iterable<NavigationNode> nodes) sync* {
    for (final node in nodes) {
      if (node.isPage) yield node;
      if (node.isGroup || node.isExpanded) {
        yield* _visiblePages(node.children);
      }
    }
  }

  void _selectRange(List<NavigationNode> pages, int anchor, int end) {
    setState(() {
      _rangeAnchor = pages[anchor];
      _rangeEnd = pages[end];
      _range = pages
          .sublist(
            anchor < end ? anchor : end,
            (anchor > end ? anchor : end) + 1,
          )
          .toSet();
    });
  }

  bool _extendRange(bool down) {
    if (widget.isReadOnly || _batchBusy || _editingNode != null) return false;
    final pages = _visiblePages(widget.controller.groups).toList();
    final anchor = pages.indexWhere(
      (page) => page == widget.controller.selectedNode,
    );
    if (anchor < 0) return false;
    final extent = _selectedPages.isEmpty
        ? anchor
        : pages.indexWhere((page) => page == _rangeEnd);
    final end = ((extent < 0 ? anchor : extent) + (down ? 1 : -1)).clamp(
      0,
      pages.length - 1,
    );
    _selectRange(pages, anchor, end);
    return true;
  }

  Future<void> _applyToSelectedPages(
    Future<void> Function(Set<NavigationNode>) action,
  ) async {
    setState(() => _batchBusy = true);
    try {
      await action(Set.of(_selectedPages));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not complete the page action.')),
        );
      }
    } finally {
      if (mounted) setState(() => _batchBusy = false);
    }
  }

  void _selectRow(NavigationNode node) {
    if (_batchBusy) return;
    if (!widget.isReadOnly &&
        node.isPage &&
        HardwareKeyboard.instance.isShiftPressed) {
      final pages = _visiblePages(widget.controller.groups).toList();
      final anchor = pages.indexWhere(
        (page) => page == widget.controller.selectedNode,
      );
      final end = pages.indexOf(node);
      if (anchor >= 0 && end >= 0) {
        _selectRange(pages, anchor, end);
        return;
      }
    }
    setState(() {
      _rangeAnchor = null;
      _rangeEnd = null;
      _range = {};
      _editingNode = null;
    });
    widget.onPageSelected(node);
  }

  bool _canMove(
    NavigationNode source,
    NavigationNode target, {
    required bool into,
  }) {
    if (widget.isReadOnly || _batchBusy) return false;
    final selectedPages = _selectedPages;
    if (!selectedPages.contains(source) || selectedPages.length < 2) {
      return widget.canMoveNode(source, target, into: into);
    }
    return widget.controller
        .selectedRoots(selectedPages)
        .every((page) => widget.canMoveNode(page, target, into: into));
  }

  void _move(
    NavigationNode source,
    NavigationNode target,
    bool before,
    bool into,
  ) {
    if (!_canMove(source, target, into: into)) return;
    final selectedPages = _selectedPages;
    if (!selectedPages.contains(source) || selectedPages.length < 2) {
      widget.onMoveNode(source, target, before, into);
      return;
    }
    if (widget.controller.moveNodes(
      selectedPages.toList(),
      target,
      before: before,
      into: into,
    )) {
      widget.onPagesMoved?.call();
      setState(() {});
    }
  }

  void _startEditing() {
    final selectedNode = widget.controller.selectedNode;
    if (selectedNode != null) {
      setState(() => _editingNode = selectedNode);
    }
  }

  void _finishEditing(String title) {
    widget.onRenameNode(title);
    setState(() => _editingNode = null);
  }

  @override
  Widget build(BuildContext context) {
    final selectedPagePath = widget.controller.selectedPagePath;
    final selectedPages = _selectedPages;
    final hasRange = selectedPages.length > 1;
    return Container(
      width: widget.width,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
            child: Row(
              mainAxisAlignment: .end,
              children: [
                if (!widget.isReadOnly) ...[
                  NavigationAddMenu(
                    onCreateGroup: widget.onCreateGroup,
                    onAddPageBelow: widget.onAddPageBelow,
                    onAddChildPage: widget.onAddChildPage,
                    onAddAssetsFolderBelow: widget.onAddAssetsFolderBelow,
                    onAddAssetsFolderInside: widget.onAddAssetsFolderInside,
                    canAddChildPage:
                        widget.controller.selectedNode?.isAssetsFolder != true,
                    onChanged: widget.onChanged,
                  ),
                  NavigationMoreMenu(
                    hasSelection:
                        widget.controller.selectedNode != null && !_batchBusy,
                    hasRange: hasRange,
                    canPaste: widget.canPasteNode && !_batchBusy,
                    onDuplicate: widget.onDuplicateNode,
                    onCopy: hasRange && widget.onCopyPages != null
                        ? () => _applyToSelectedPages(widget.onCopyPages!)
                        : widget.onCopyNode,
                    onPaste: widget.onPasteNode,
                    onRename: _startEditing,
                    onDelete: () {
                      _editingNode = null;
                      if (hasRange && widget.onDeletePages != null) {
                        _applyToSelectedPages(widget.onDeletePages!);
                      } else {
                        widget.onDeleteNode();
                      }
                    },
                    onChanged: widget.onChanged,
                  ),
                ],
                if (widget.onSearch != null)
                  IconButton(
                    tooltip: 'Search booklet (Ctrl/Cmd+Shift+F)',
                    icon: const Icon(Icons.search, size: 20),
                    onPressed: widget.onSearch,
                  ),
              ],
            ),
          ),

          Expanded(
            child:
                widget.searchPanel ??
                ListView(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  children: [
                    for (final group in widget.controller.groups)
                      _NavigationBranch(
                        key: ValueKey<NavigationNode>(group),
                        node: group,
                        depth: 0,
                        isReadOnly: widget.isReadOnly,
                        selectedPagePath: selectedPagePath,
                        selectedNode: widget.controller.selectedNode,
                        onSelected: _selectRow,
                        selectedPages: selectedPages,
                        rangeEnd: selectedPages.isEmpty ? null : _rangeEnd,
                        onExtendRange: _extendRange,
                        editingNode: _editingNode,
                        onStartEditing: _startEditing,
                        onRename: _finishEditing,
                        canMoveNode: _canMove,
                        onMoveNode: _move,
                        onChanged: () => setState(() {}),
                      ),
                  ],
                ),
          ),
        ],
      ),
    );
  }
}

class _NavigationBranch extends StatefulWidget {
  const _NavigationBranch({
    super.key,
    required this.node,
    required this.depth,
    required this.isReadOnly,
    required this.selectedPagePath,
    required this.selectedPages,
    required this.rangeEnd,
    required this.onExtendRange,
    required this.selectedNode,
    required this.onSelected,
    required this.editingNode,
    required this.onStartEditing,
    required this.onRename,
    required this.canMoveNode,
    required this.onMoveNode,
    required this.onChanged,
  });

  final NavigationNode node;
  final int depth;
  final bool isReadOnly;
  final Set<NavigationNode> selectedPagePath;
  final Set<NavigationNode> selectedPages;
  final NavigationNode? rangeEnd;
  final bool Function(bool down) onExtendRange;
  final NavigationNode? selectedNode;
  final ValueChanged<NavigationNode> onSelected;
  final NavigationNode? editingNode;
  final VoidCallback onStartEditing;
  final ValueChanged<String> onRename;
  final bool Function(
    NavigationNode source,
    NavigationNode target, {
    required bool into,
  })
  canMoveNode;
  final NavigationNodeMoveCallback onMoveNode;
  final VoidCallback onChanged;

  @override
  State<_NavigationBranch> createState() => _NavigationBranchState();
}

class _NavigationBranchState extends State<_NavigationBranch> {
  late final TextEditingController _titleController = TextEditingController(
    text: widget.node.title,
  );
  final FocusNode _rowFocusNode = FocusNode();
  final FocusNode _titleFocusNode = FocusNode();
  final GlobalKey _rowKey = GlobalKey();
  _NavigationDropZone? _activeDropZone;
  bool _isDragging = false;

  bool get _isEditing => widget.editingNode == widget.node;

  @override
  void didUpdateWidget(covariant _NavigationBranch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rangeEnd == widget.node &&
        oldWidget.rangeEnd != widget.rangeEnd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Scrollable.ensureVisible(context);
      });
    }
    if (!_isEditing && oldWidget.node.title != widget.node.title) {
      _titleController.text = widget.node.title;
    }
    if (_isEditing && oldWidget.editingNode != widget.editingNode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _titleFocusNode.requestFocus();
          _titleController.selection = TextSelection(
            baseOffset: 0,
            extentOffset: _titleController.text.length,
          );
        }
      });
    }
    if (widget.selectedNode == widget.node &&
        oldWidget.selectedNode != widget.selectedNode &&
        !_isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _rowFocusNode.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _rowFocusNode.dispose();
    _titleFocusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (!_isEditing &&
        _rowFocusNode.hasPrimaryFocus &&
        (event is KeyDownEvent || event is KeyRepeatEvent) &&
        HardwareKeyboard.instance.isShiftPressed &&
        (key == LogicalKeyboardKey.arrowUp ||
            key == LogicalKeyboardKey.arrowDown) &&
        widget.onExtendRange(key == LogicalKeyboardKey.arrowDown)) {
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.enter &&
        !_isEditing &&
        !widget.isReadOnly &&
        widget.selectedPages.length < 2) {
      widget.onStartEditing();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _submitTitle() {
    final title = _titleController.text.trim();
    widget.onRename(title.isEmpty ? widget.node.title : title);
  }

  double _dropPosition(DragTargetDetails<NavigationNode> details) {
    final box = _rowKey.currentContext!.findRenderObject()! as RenderBox;
    final localY = box.globalToLocal(details.offset).dy;
    return (localY / box.size.height).clamp(0.0, 1.0);
  }

  _NavigationDropZone? _dropZoneFor(DragTargetDetails<NavigationNode> details) {
    final position = _dropPosition(details);
    if (widget.node.isGroup && details.data.isGroup) {
      return position < 0.5
          ? _NavigationDropZone.before
          : _NavigationDropZone.after;
    }
    if (widget.node.isGroup && details.data.isPage) {
      if (position < 0.25) return _NavigationDropZone.before;
      if (position > 0.75) return _NavigationDropZone.after;
      return _NavigationDropZone.into;
    }
    if (widget.node.isPage && details.data.isPage) {
      if (position < 0.3) return _NavigationDropZone.before;
      if (position > 0.7) return _NavigationDropZone.after;
      return _NavigationDropZone.into;
    }
    return null;
  }

  bool _isDropInto(NavigationNode source, _NavigationDropZone zone) =>
      zone == _NavigationDropZone.into;

  bool _canAcceptDrop(DragTargetDetails<NavigationNode> details) {
    final zone = _dropZoneFor(details);
    return zone != null &&
        widget.canMoveNode(
          details.data,
          widget.node,
          into: _isDropInto(details.data, zone),
        );
  }

  void _updateDropZone(DragTargetDetails<NavigationNode> details) {
    final zone = _dropZoneFor(details);
    if (zone != _activeDropZone) {
      setState(() => _activeDropZone = zone);
    }
  }

  void _acceptDrop(DragTargetDetails<NavigationNode> details) {
    final zone = _dropZoneFor(details);
    if (zone == null || !_canAcceptDrop(details)) {
      setState(() => _activeDropZone = null);
      return;
    }
    widget.onMoveNode(
      details.data,
      widget.node,
      zone == _NavigationDropZone.before,
      _isDropInto(details.data, zone),
    );
    setState(() => _activeDropZone = null);
  }

  void _setDragging(bool dragging) {
    if (mounted && _isDragging != dragging) {
      setState(() => _isDragging = dragging);
    }
  }

  Widget _draggableFor(BuildContext context, Widget child) {
    if (widget.isReadOnly) return child;
    final platform = Theme.of(context).platform;
    final isDesktop =
        platform == TargetPlatform.macOS ||
        platform == TargetPlatform.windows ||
        platform == TargetPlatform.linux;
    final node = widget.node;
    if (isDesktop) {
      return Draggable<NavigationNode>(
        data: node,
        maxSimultaneousDrags: node.isGroup || node.isPage ? 1 : 0,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        onDragStarted: () => _setDragging(true),
        onDragEnd: (_) => _setDragging(false),
        feedback: const SizedBox.shrink(),
        child: child,
      );
    }
    return LongPressDraggable<NavigationNode>(
      data: node,
      delay: const Duration(milliseconds: 250),
      maxSimultaneousDrags: node.isGroup || node.isPage ? 1 : 0,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: () => _setDragging(true),
      onDragEnd: (_) => _setDragging(false),
      feedback: const SizedBox.shrink(),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final node = widget.node;
    final hasChildren = node.children.isNotEmpty;
    final canExpand = !node.isGroup && hasChildren;
    final isSelected =
        widget.selectedPages.contains(node) || widget.selectedNode == node;
    final isInSelectedPagePath = widget.selectedPagePath.contains(node);
    final colorScheme = Theme.of(context).colorScheme;
    final selectedPathColor = colorScheme.brightness == Brightness.dark
        ? const Color.fromARGB(255, 31, 216, 245)
        : const Color.fromARGB(255, 22, 119, 230);
    final pathTint = isInSelectedPagePath ? selectedPathColor : null;

    return Padding(
      padding: EdgeInsets.only(
        top: node.isGroup ? 8 : 0,
        bottom: node.isGroup ? 10 : 0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Focus(
            focusNode: _rowFocusNode,
            autofocus: isSelected,
            onKeyEvent: _handleKey,
            child: DragTarget<NavigationNode>(
              onWillAcceptWithDetails: _canAcceptDrop,
              onMove: _updateDropZone,
              onLeave: (_) => setState(() => _activeDropZone = null),
              onAcceptWithDetails: _acceptDrop,
              builder: (context, candidates, _) => _draggableFor(
                context,
                InkWell(
                  onTap: () {
                    _rowFocusNode.requestFocus();
                    widget.onSelected(node);
                  },
                  child: Container(
                    key: _rowKey,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 1,
                    ),
                    padding: EdgeInsets.only(
                      left: 8.0 + widget.depth * 18,
                      right: 8,
                      top: 7,
                      bottom: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? colorScheme.primaryContainer : null,
                      border:
                          _isDragging ||
                              (candidates.isNotEmpty &&
                                  _activeDropZone == _NavigationDropZone.into)
                          ? Border.all(
                              color: colorScheme.primary,
                              width: _isDragging ? 1.5 : 2,
                            )
                          : null,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Row(
                          children: [
                            SizedBox(
                              width: node.isGroup ? 0 : 20,
                              child: canExpand
                                  ? IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      splashRadius: 16,
                                      tooltip: node.isExpanded
                                          ? 'Collapse'
                                          : 'Expand',
                                      icon: Icon(
                                        node.isExpanded
                                            ? Icons.expand_more
                                            : Icons.chevron_right,
                                        size: 18,
                                        color: pathTint,
                                      ),
                                      onPressed: () {
                                        node.isExpanded = !node.isExpanded;
                                        widget.onChanged();
                                      },
                                    )
                                  : null,
                            ),

                            SizedBox(
                              width: node.isGroup ? 0 : 15,
                              child: node.isGroup
                                  ? null
                                  : Icon(
                                      node.icon,
                                      size: 16,
                                      color: pathTint ?? Colors.grey,
                                    ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _isEditing
                                  ? TextField(
                                      controller: _titleController,
                                      focusNode: _titleFocusNode,
                                      autofocus: true,
                                      onSubmitted: (_) => _submitTitle(),
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: pathTint,
                                      ),
                                    )
                                  : Text(
                                      node.title,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: isInSelectedPagePath
                                            ? (node.isGroup
                                                  ? FontWeight.w800
                                                  : FontWeight.w700)
                                            : node.isGroup
                                            ? FontWeight.w700
                                            : node.isAssetsFolder
                                            ? FontWeight.w400
                                            : FontWeight.w500,
                                        color:
                                            pathTint ?? colorScheme.onSurface,
                                      ),
                                    ),
                            ),
                          ],
                        ),
                        if (candidates.isNotEmpty &&
                            _activeDropZone == _NavigationDropZone.before)
                          Positioned(
                            top: -2,
                            left: 0,
                            right: 0,
                            child: _dropIndicator(context),
                          ),
                        if (candidates.isNotEmpty &&
                            _activeDropZone == _NavigationDropZone.after)
                          Positioned(
                            bottom: -2,
                            left: 0,
                            right: 0,
                            child: _dropIndicator(context),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (node.isGroup || node.isExpanded)
            for (final child in node.children)
              _NavigationBranch(
                key: ValueKey<NavigationNode>(child),
                node: child,
                depth: widget.depth + 1,
                isReadOnly: widget.isReadOnly,
                selectedPagePath: widget.selectedPagePath,
                selectedPages: widget.selectedPages,
                rangeEnd: widget.rangeEnd,
                onExtendRange: widget.onExtendRange,
                selectedNode: widget.selectedNode,
                onSelected: widget.onSelected,
                editingNode: widget.editingNode,
                onStartEditing: widget.onStartEditing,
                onRename: widget.onRename,
                canMoveNode: widget.canMoveNode,
                onMoveNode: widget.onMoveNode,
                onChanged: widget.onChanged,
              ),
        ],
      ),
    );
  }

  Widget _dropIndicator(BuildContext context) => Container(
    height: 3,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}
