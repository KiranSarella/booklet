import 'package:uuid/uuid.dart';

enum NavigationNodeType { folder, page }

enum PagePlacement { above, below }

class NavigationNode {
  NavigationNode.folder({required this.title})
    : type = NavigationNodeType.folder,
      pageId = null,
      children = [];

  NavigationNode.page({required this.title, required String this.pageId})
    : type = NavigationNodeType.page,
      children = const [];

  final NavigationNodeType type;
  String title;
  final String? pageId;
  final List<NavigationNode> children;
  bool isExpanded = true;
  bool get isFolder => type == NavigationNodeType.folder;
  bool get isPage => type == NavigationNodeType.page;

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'title': title,
    if (isPage) 'pageId': pageId,
    if (isFolder) 'isExpanded': isExpanded,
    'children': children.map((child) => child.toJson()).toList(),
  };

  // Use the same page ID on every open until the migrated manifest is saved.
  static String legacyAssetPageId(Map json) => const Uuid().v5(
    Namespace.url.value,
    'booklet:assets:${json["folderId"]}',
  );

  static NavigationNode fromJson(Map<String, dynamic> json) {
    final title = json['title'] as String? ?? 'New folder';
    final children = json['children'] as List? ?? const [];
    if (json['type'] == 'assetsFolder') {
      return NavigationNode.page(title: title, pageId: legacyAssetPageId(json));
    }
    final folder = NavigationNode.folder(title: title)
      ..isExpanded = json['isExpanded'] as bool? ?? true;
    if (json['type'] == 'page') {
      final page = NavigationNode.page(
        title: title,
        pageId: json['pageId'] as String? ?? '',
      );
      if (children.isEmpty) return page;
      // Retain the original page and its links before its former descendants.
      folder.children.add(page);
    }
    for (final child in children.whereType<Map>()) {
      folder.children.add(fromJson(Map<String, dynamic>.from(child)));
    }
    return folder;
  }
}
