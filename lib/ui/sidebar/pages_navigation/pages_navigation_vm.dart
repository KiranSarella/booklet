import 'navigation_node.dart';

import 'package:booklet/business/booklet_asset.dart';
import 'package:uuid/uuid.dart';

class PagesNavigationVM {
  final List<NavigationNode> groups = [];
  NavigationNode? selectedNode;
  String? selectedPageId;
  String? selectedAssetFolderId;

  Set<NavigationNode> get selectedPagePath {
    final page = selectedNode;
    if (page == null || !page.isPage) {
      return {};
    }

    final path = <NavigationNode>{};
    bool findPath(NavigationNode node) {
      if (node != page && !node.children.any(findPath)) {
        return false;
      }
      path.add(node);
      return true;
    }

    groups.any(findPath);
    return path;
  }

  void replaceGroups(
    List<NavigationNode> nodes, {
    String? selectedPageId,
    String? selectedAssetFolderId,
  }) {
    groups
      ..clear()
      ..addAll(nodes);
    this.selectedPageId = selectedPageId;
    selectedNode = selectedAssetFolderId == null
        ? (selectedPageId == null
              ? null
              : _findNode((node) => node.pageId == selectedPageId))
        : _findNode((node) => node.folderId == selectedAssetFolderId);
    this.selectedAssetFolderId = selectedNode?.folderId;
  }

  NavigationNode addGroup({String title = 'New group'}) {
    final group = NavigationNode.group(title: title);
    groups.add(group);
    return group;
  }

  void selectPage(String pageId) {
    final page = _findNode((node) => node.pageId == pageId);
    if (page != null) {
      selectNode(page);
    }
  }

  void selectNode(NavigationNode node) {
    if (_findNode((candidate) => candidate == node) == null) {
      return;
    }
    selectedNode = node;
    if (node.isPage) {
      selectedPageId = node.pageId;
    }
    selectedAssetFolderId = node.isAssetsFolder ? node.folderId : null;
  }

  NavigationNode addAssetsFolder({
    required String folderId,
    String title = 'Assets',
    PagePlacement placement = PagePlacement.below,
  }) {
    final folder = NavigationNode.assetsFolder(
      title: title,
      folderId: folderId,
    );
    final reference = selectedNode ?? _selectedNode();
    if (reference == null) {
      groups.add(folder);
    } else if (reference.isGroup) {
      reference.children.add(folder);
    } else if (reference.isPage && placement == .child) {
      reference.children.add(folder);
      reference.isExpanded = true;
    } else {
      final siblings = _siblingsOf(reference);
      final index = siblings.indexOf(reference);
      siblings.insert(index + 1, folder);
    }
    selectNode(folder);
    return folder;
  }

  NavigationNode? renamePage(String pageId, String title) {
    final page = _findNode((node) => node.pageId == pageId);
    return page == null || page.isGroup ? null : renameNode(page, title);
  }

  NavigationNode? renameNode(NavigationNode node, String title) {
    if (_findNode((candidate) => candidate == node) == null) {
      return null;
    }
    node.title = title;
    return node;
  }

  NavigationNode? deleteNode(NavigationNode node) {
    if (_findNode((candidate) => candidate == node) == null) {
      return null;
    }

    final siblings = _siblingsOf(node);
    final index = siblings.indexOf(node);
    final removedSelectionIds = <String>{};
    _collectSelectionIds(node, removedSelectionIds);
    siblings.removeAt(index);
    if (selectedNode == node ||
        removedSelectionIds.contains(selectedPageId) ||
        removedSelectionIds.contains(selectedAssetFolderId)) {
      final selectedExistingNode = selectedPageId == null
          ? null
          : _findNode((candidate) => candidate.pageId == selectedPageId);
      selectedNode =
          selectedExistingNode ??
          _selectableNear(siblings, index) ??
          _findNode(
            (candidate) => candidate.isPage || candidate.isAssetsFolder,
          );
      selectedPageId = selectedNode?.isPage == true
          ? selectedNode?.pageId
          : null;
      selectedAssetFolderId = selectedNode?.folderId;
    }
    return node;
  }

  NavigationNode? duplicateNode(NavigationNode node) {
    final siblings = _siblingsContaining(node);
    if (siblings == null) {
      return null;
    }

    final duplicate = _copyNode(node);
    siblings.insert(siblings.indexOf(node) + 1, duplicate);
    selectedNode = duplicate;
    if (duplicate.isPage) {
      selectedPageId = duplicate.pageId;
    }
    selectedAssetFolderId = duplicate.folderId;
    return duplicate;
  }

  List<NavigationNode> selectedRoots(Set<NavigationNode> selection) {
    final roots = <NavigationNode>[];
    void visit(NavigationNode node) {
      if (selection.contains(node)) {
        roots.add(node);
      } else {
        node.children.forEach(visit);
      }
    }

    groups.forEach(visit);
    return roots;
  }

  bool canMoveNode(
    NavigationNode source,
    NavigationNode target, {
    required bool into,
  }) {
    if (identical(source, target) ||
        _siblingsContaining(source) == null ||
        _siblingsContaining(target) == null) {
      return false;
    }
    if (source.isGroup) {
      return target.isGroup && !into && !_containsNode(source, target);
    }
    if (!source.isPage) {
      return false;
    }
    if (target.isGroup) {
      return true;
    }
    if (!target.isPage) {
      return false;
    }
    return !_containsNode(source, target);
  }

  bool moveNode(
    NavigationNode source,
    NavigationNode target, {
    bool before = false,
    bool into = false,
  }) {
    return moveNodes([source], target, before: before, into: into);
  }

  bool moveNodes(
    List<NavigationNode> sources,
    NavigationNode target, {
    bool before = false,
    bool into = false,
  }) {
    final roots = selectedRoots(sources.toSet());
    if (roots.isEmpty ||
        !roots.every((source) => canMoveNode(source, target, into: into))) {
      return false;
    }

    final destination = into ? target.children : _siblingsOf(target);
    if (into && roots.length == 1 && destination.contains(roots.single)) {
      return false;
    }
    for (final source in roots) {
      _siblingsOf(source).remove(source);
    }
    final index = into
        ? (target.isGroup && before ? 0 : destination.length)
        : destination.indexOf(target) + (before ? 0 : 1);
    destination.insertAll(index, roots);
    if (into) target.isExpanded = true;
    return true;
  }

  NavigationNode? pasteNode(NavigationNode node) {
    final duplicate = _copyNode(node);
    final selected = selectedNode;
    if (duplicate.isGroup) {
      if (selected == null) {
        groups.add(duplicate);
      } else {
        final siblings = _siblingsOf(selected);
        siblings.insert(siblings.indexOf(selected) + 1, duplicate);
      }
    } else if (selected?.isGroup == true) {
      selected!.children.add(duplicate);
      selected.isExpanded = true;
    } else if (selected == null) {
      groups.add(duplicate);
    } else {
      final siblings = _siblingsOf(selected);
      siblings.insert(siblings.indexOf(selected) + 1, duplicate);
    }
    selectedNode = duplicate;
    selectedPageId = duplicate.isPage ? duplicate.pageId : selectedPageId;
    selectedAssetFolderId = duplicate.folderId;
    return duplicate;
  }

  NavigationNode _copyNode(NavigationNode source) {
    final copy = source.isGroup
        ? NavigationNode.group(title: source.title)
        : source.isPage
        ? NavigationNode.page(title: source.title, pageId: const Uuid().v4())
        : NavigationNode.assetsFolder(
            title: source.title,
            folderId: const Uuid().v4(),
          );
    copy.isExpanded = source.isExpanded;
    copy.assetLayout = source.assetLayout;
    copy.assets.addAll(
      source.assets.map(
        (asset) => BookletAsset(
          id: const Uuid().v4(),
          name: asset.name,
          path: asset.path,
          embedCode: asset.embedCode,
        ),
      ),
    );
    copy.children.addAll(source.children.map(_copyNode));
    return copy;
  }

  List<NavigationNode>? _siblingsContaining(NavigationNode target) {
    if (groups.contains(target)) {
      return groups;
    }
    for (final group in groups) {
      final siblings = _findParentChildren(group, target);
      if (siblings != null) {
        return siblings;
      }
    }
    return null;
  }

  void _collectSelectionIds(NavigationNode node, Set<String> selectionIds) {
    final pageId = node.pageId;
    if (pageId != null) {
      selectionIds.add(pageId);
    }
    final folderId = node.folderId;
    if (folderId != null) {
      selectionIds.add(folderId);
    }
    for (final child in node.children) {
      _collectSelectionIds(child, selectionIds);
    }
  }

  bool _containsNode(NavigationNode root, NavigationNode candidate) {
    if (identical(root, candidate)) {
      return true;
    }
    return root.children.any((child) => _containsNode(child, candidate));
  }

  NavigationNode? _selectableNear(List<NavigationNode> siblings, int index) {
    for (
      var siblingIndex = index;
      siblingIndex < siblings.length;
      siblingIndex++
    ) {
      final selectable = _firstSelectableIn(siblings[siblingIndex]);
      if (selectable != null) {
        return selectable;
      }
    }
    for (var siblingIndex = index - 1; siblingIndex >= 0; siblingIndex--) {
      final selectable = _firstSelectableIn(siblings[siblingIndex]);
      if (selectable != null) {
        return selectable;
      }
    }
    return null;
  }

  NavigationNode? _firstSelectableIn(NavigationNode node) {
    if (node.isPage || node.isAssetsFolder) {
      return node;
    }
    for (final child in node.children) {
      final selectable = _firstSelectableIn(child);
      if (selectable != null) {
        return selectable;
      }
    }
    return null;
  }

  NavigationNode addPage({
    required String pageId,
    required String title,
    PagePlacement placement = PagePlacement.below,
    String? referencePageId,
  }) {
    final page = NavigationNode.page(title: title, pageId: pageId);
    final reference = referencePageId == null
        ? selectedNode ?? _selectedNode()
        : _findNode((node) => node.pageId == referencePageId);

    if (reference == null) {
      groups.add(page);
    } else if (reference.isGroup) {
      reference.children.add(page);
    } else if (placement == PagePlacement.child && reference.isPage) {
      reference.children.add(page);
      reference.isExpanded = true;
    } else {
      final siblings = _siblingsOf(reference);
      final index = siblings.indexOf(reference);
      siblings.insert(
        placement == PagePlacement.above ? index : index + 1,
        page,
      );
    }

    selectedPageId = pageId;
    selectedNode = page;
    selectedAssetFolderId = null;
    return page;
  }

  NavigationNode? _selectedNode() {
    final pageId = selectedPageId;
    return pageId == null ? null : _findNode((node) => node.pageId == pageId);
  }

  NavigationNode? _findNode(bool Function(NavigationNode node) test) {
    for (final group in groups) {
      final result = _findIn(group, test);
      if (result != null) {
        return result;
      }
    }
    return null;
  }

  NavigationNode? _findIn(
    NavigationNode node,
    bool Function(NavigationNode node) test,
  ) {
    if (test(node)) {
      return node;
    }
    for (final child in node.children) {
      final result = _findIn(child, test);
      if (result != null) {
        return result;
      }
    }
    return null;
  }

  List<NavigationNode> _siblingsOf(NavigationNode target) {
    for (final group in groups) {
      final siblings = _findParentChildren(group, target);
      if (siblings != null) {
        return siblings;
      }
    }
    return groups;
  }

  List<NavigationNode>? _findParentChildren(
    NavigationNode parent,
    NavigationNode target,
  ) {
    if (parent.children.contains(target)) {
      return parent.children;
    }
    for (final child in parent.children) {
      final result = _findParentChildren(child, target);
      if (result != null) {
        return result;
      }
    }
    return null;
  }
}
