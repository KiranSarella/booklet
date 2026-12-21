import 'package:booklet/ui/sidebar/pages_navigation/folder_icon.dart';
import 'package:flutter/material.dart';

class NavigationAddMenu extends StatelessWidget {
  const NavigationAddMenu({
    super.key,
    required this.onCreateFolder,
    required this.onAddPageBelow,
    required this.onChanged,
  });

  final VoidCallback onCreateFolder;
  final VoidCallback onAddPageBelow;
  final VoidCallback onChanged;

  void _runAction(NavigationAddAction action) {
    switch (action) {
      case NavigationAddAction.createFolder:
        onCreateFolder();
      case NavigationAddAction.addBelow:
        onAddPageBelow();
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<NavigationAddAction>(
      tooltip: 'Add to navigation',
      icon: const Icon(Icons.add, size: 20),
      onSelected: _runAction,
      itemBuilder: (context) => [
        PopupMenuItem(
          value: NavigationAddAction.addBelow,
          child: ListTile(
            leading: Icon(Icons.note_add_outlined),
            title: Text('New page'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: NavigationAddAction.createFolder,
          child: ListTile(
            leading: const FolderIcon(create: true),
            title: Text('New folder'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}

class NavigationMoreMenu extends StatelessWidget {
  const NavigationMoreMenu({
    super.key,
    required this.hasSelection,
    this.hasRange = false,
    required this.canPaste,
    required this.onDuplicate,
    required this.onCopy,
    required this.onPaste,
    required this.onRename,
    required this.onDelete,
    required this.onChanged,
  });

  final bool hasSelection;
  final bool hasRange;
  final bool canPaste;
  final VoidCallback onDuplicate;
  final VoidCallback onCopy;
  final VoidCallback onPaste;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onChanged;

  void _runAction(NavigationMoreAction action) {
    switch (action) {
      case NavigationMoreAction.duplicate:
        onDuplicate();
      case NavigationMoreAction.copy:
        onCopy();
      case NavigationMoreAction.paste:
        onPaste();
      case NavigationMoreAction.rename:
        onRename();
      case NavigationMoreAction.delete:
        onDelete();
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<NavigationMoreAction>(
      tooltip: 'More navigation options',
      icon: const Icon(Icons.more_vert, size: 20),
      onSelected: _runAction,
      itemBuilder: (context) => [
        PopupMenuItem(
          value: NavigationMoreAction.duplicate,
          enabled: hasSelection && canPaste && !hasRange,
          child: const ListTile(
            leading: Icon(Icons.content_copy_outlined),
            title: Text('Duplicate'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: NavigationMoreAction.copy,
          enabled: hasSelection,
          child: const ListTile(
            leading: Icon(Icons.copy_all_outlined),
            title: Text('Copy'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: NavigationMoreAction.paste,
          enabled: canPaste && !hasRange,
          child: const ListTile(
            leading: Icon(Icons.content_paste_outlined),
            title: Text('Paste'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: NavigationMoreAction.rename,
          enabled: hasSelection && !hasRange,
          child: const ListTile(
            leading: Icon(Icons.edit_outlined),
            title: Text('Rename'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: NavigationMoreAction.delete,
          enabled: hasSelection,
          child: const ListTile(
            leading: Icon(Icons.delete_outline),
            title: Text('Delete'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}

enum NavigationAddAction { createFolder, addBelow }

enum NavigationMoreAction { duplicate, copy, paste, rename, delete }
