import 'dart:ui' show PointerDeviceKind;

import 'package:booklet/business/booklet_asset.dart';
import 'package:booklet/ui/sidebar/pages_navigation/navigation_node.dart';
import 'package:booklet/ui/sidebar/pages_navigation/pages_navigation_vm.dart';
import 'package:booklet/ui/sidebar/pages_navigation/pages_navigation_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PagesNavigationVM selected-node actions', () {
    testWidgets('moves a page by drag and selects a range with Shift', (
      tester,
    ) async {
      final navigation = PagesNavigationVM();
      Set<NavigationNode>? copiedPages;
      final sourceGroup = navigation.addGroup(title: 'Source group');
      final sourcePage = NavigationNode.page(
        title: 'Source page',
        pageId: 'source-page',
      );
      sourceGroup.children.add(sourcePage);
      final targetGroup = navigation.addGroup(title: 'Target group');
      final targetPage = NavigationNode.page(
        title: 'Existing page',
        pageId: 'existing-page',
      );
      targetGroup.children.add(targetPage);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 360,
              height: 600,
              child: PagesNavigationView(
                controller: navigation,
                width: 300,
                onPageSelected: navigation.selectNode,
                onCreateGroup: () {},
                onAddPageBelow: () {},
                onAddChildPage: () {},
                isReadOnly: false,
                onAddAssetsFolderInside: () {},
                onAddAssetsFolderBelow: () {},
                onRenameNode: (_) {},
                onDeleteNode: () {},
                onDuplicateNode: () {},
                onCopyNode: () {},
                onCopyPages: (pages) async => copiedPages = pages,
                onPasteNode: () {},
                canPasteNode: true,
                canMoveNode: navigation.canMoveNode,
                onMoveNode: (source, target, before, into) => navigation
                    .moveNode(source, target, before: before, into: into),
                onChanged: () {},
              ),
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Source page')),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveTo(tester.getCenter(find.text('Target group')));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(sourceGroup.children, isEmpty);
      expect(targetGroup.children, [targetPage, sourcePage]);
      expect(navigation.groups.every((node) => node.isGroup), isTrue);

      final sourceRow = find.ancestor(
        of: find.text('Source page'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration! as BoxDecoration).color ==
                  Theme.of(tester.element(find.text('Source page')))
                      .colorScheme
                      .primaryContainer,
        ),
      );
      await tester.tap(find.text('Existing page'));
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tap(find.text('Source page'));
      await tester.pump();
      expect(sourceRow, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(sourceRow, findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();

      expect(navigation.selectedNode, targetPage);
      await tester.tap(find.byTooltip('More navigation options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      expect(copiedPages, {targetPage, sourcePage});
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    test('tracks the selected page path through collapsed ancestors', () {
      final navigation = PagesNavigationVM();
      final group = navigation.addGroup();
      final parent = NavigationNode.page(title: 'Parent', pageId: 'parent')
        ..isExpanded = false;
      final child = NavigationNode.page(title: 'Child', pageId: 'child');
      final sibling = NavigationNode.page(title: 'Sibling', pageId: 'sibling');
      group.children.addAll([parent, sibling]);
      parent.children.add(child);

      navigation.selectPage('child');
      expect(
        navigation.selectedPagePath,
        unorderedEquals([group, parent, child]),
      );

      navigation.selectPage('sibling');
      expect(navigation.selectedPagePath, unorderedEquals([group, sibling]));

      navigation.selectNode(group);
      expect(navigation.selectedPagePath, isEmpty);
    });

    test('renames a selected group', () {
      final navigation = PagesNavigationVM();
      final group = navigation.addGroup(title: 'Old group');
      navigation.selectNode(group);

      final renamed = navigation.renameNode(group, 'New group');

      expect(renamed, same(group));
      expect(group.title, 'New group');
    });

    test('deletes a selected group and selects a surviving page', () {
      final navigation = PagesNavigationVM();
      final removedGroup = navigation.addGroup(title: 'Group to delete');
      final removedPage = NavigationNode.page(
        title: 'Page to delete',
        pageId: 'removed-page',
      );
      removedGroup.children.add(removedPage);
      final remainingGroup = navigation.addGroup(title: 'Remaining group');
      final remainingPage = NavigationNode.page(
        title: 'Remaining page',
        pageId: 'remaining-page',
      );
      remainingGroup.children.add(remainingPage);
      navigation.selectPage(removedPage.pageId!);
      navigation.selectNode(removedGroup);

      final deleted = navigation.deleteNode(removedGroup);

      expect(deleted, same(removedGroup));
      expect(navigation.groups, [remainingGroup]);
      expect(navigation.selectedNode, same(remainingPage));
      expect(navigation.selectedPageId, remainingPage.pageId);
    });

    test('duplicates a subtree with fresh page, folder, and asset IDs', () {
      final navigation = PagesNavigationVM();
      final group = navigation.addGroup(title: 'Research');
      final page = NavigationNode.page(title: 'Notes', pageId: 'page-original');
      final folder = NavigationNode.assetsFolder(
        title: 'Sources',
        folderId: 'folder-original',
      );
      folder.assets.add(
        const BookletAsset(
          id: 'asset-original',
          name: 'paper.pdf',
          path: 'assets/folder-original/asset-original.pdf',
        ),
      );
      page.children.add(folder);
      group.children.add(page);
      navigation.selectNode(group);

      final duplicate = navigation.duplicateNode(group)!;
      final copiedPage = duplicate.children.single;
      final copiedFolder = copiedPage.children.single;

      expect(duplicate.title, group.title);
      expect(copiedPage.title, page.title);
      expect(copiedPage.pageId, isNot(page.pageId));
      expect(copiedFolder.folderId, isNot(folder.folderId));
      expect(copiedFolder.assets.single.id, isNot(folder.assets.single.id));
      expect(copiedFolder.assets.single.name, 'paper.pdf');
      expect(navigation.groups, [group, duplicate]);
      expect(navigation.selectedNode, same(duplicate));
    });

    test('pastes a page at the end of the selected group', () {
      final navigation = PagesNavigationVM();
      final group = navigation.addGroup(title: 'Research');
      final existingPage = NavigationNode.page(
        title: 'Existing page',
        pageId: 'existing-page',
      );
      group.children.add(existingPage);
      navigation.selectNode(group);
      final copiedPage = NavigationNode.page(
        title: 'Copied page',
        pageId: 'copied-page',
      );

      final pasted = navigation.pasteNode(copiedPage)!;

      expect(navigation.groups, [group]);
      expect(navigation.groups.every((node) => node.isGroup), isTrue);
      expect(group.children, [existingPage, pasted]);
      expect(pasted.isPage, isTrue);
      expect(pasted.pageId, isNot(copiedPage.pageId));
      expect(navigation.selectedNode, same(pasted));
    });

    test('wraps legacy root pages in a group when loading navigation', () {
      final loosePage = NavigationNode.page(
        title: 'Legacy page',
        pageId: 'legacy-page',
      );
      final existingGroup = NavigationNode.group(title: 'Existing group');
      final navigation = PagesNavigationVM();

      navigation.replaceGroups([
        loosePage,
        existingGroup,
      ], selectedPageId: loosePage.pageId);

      expect(navigation.groups, hasLength(2));
      expect(navigation.groups.every((node) => node.isGroup), isTrue);
      expect(navigation.groups.first.children, [loosePage]);
      expect(navigation.selectedNode, same(loosePage));
    });

    test('reorders groups and moves pages between groups', () {
      final navigation = PagesNavigationVM();
      final firstGroup = navigation.addGroup(title: 'First');
      final secondGroup = navigation.addGroup(title: 'Second');
      final page = NavigationNode.page(title: 'Page', pageId: 'page');
      firstGroup.children.add(page);

      expect(
        navigation.moveNode(firstGroup, secondGroup, before: false),
        isTrue,
      );
      expect(navigation.groups, [secondGroup, firstGroup]);
      expect(navigation.moveNode(page, secondGroup, into: true), isTrue);
      expect(firstGroup.children, isEmpty);
      expect(secondGroup.children, [page]);
      expect(navigation.groups.every((node) => node.isGroup), isTrue);
    });

    test('moves pages to a new level and rejects descendant cycles', () {
      final navigation = PagesNavigationVM();
      final group = navigation.addGroup(title: 'Group');
      final parent = NavigationNode.page(title: 'Parent', pageId: 'parent');
      final child = NavigationNode.page(title: 'Child', pageId: 'child');
      final sibling = NavigationNode.page(title: 'Sibling', pageId: 'sibling');
      parent.children.add(child);
      group.children.addAll([parent, sibling]);

      expect(navigation.moveNode(parent, child, into: true), isFalse);
      expect(navigation.moveNode(child, group, into: true), isTrue);
      expect(parent.children, isEmpty);
      expect(group.children, [parent, sibling, child]);
    });

    test('moves selected subtrees in sidebar order without splitting them', () {
      final navigation = PagesNavigationVM();
      final source = navigation.addGroup(title: 'Source');
      final target = navigation.addGroup(title: 'Target');
      final parent = NavigationNode.page(title: 'Parent', pageId: 'parent');
      final child = NavigationNode.page(title: 'Child', pageId: 'child');
      final sibling = NavigationNode.page(title: 'Sibling', pageId: 'sibling');
      final anchor = NavigationNode.page(title: 'Anchor', pageId: 'anchor');
      source.children.addAll([parent, sibling]);
      parent.children.add(child);
      target.children.add(anchor);
      final selection = [sibling, child, parent];

      expect(navigation.selectedRoots(selection.toSet()), [parent, sibling]);
      expect(navigation.moveNodes(selection, child, before: true), isFalse);
      expect(source.children, [parent, sibling]);
      expect(navigation.moveNodes(selection, anchor), isTrue);
      expect(source.children, isEmpty);
      expect(target.children, [anchor, parent, sibling]);
      expect(parent.children, [child]);
    });

    test('adds an asset folder under a selected page and keeps it a leaf', () {
      final navigation = PagesNavigationVM();
      final group = navigation.addGroup(title: 'Group');
      final page = navigation.addPage(
        pageId: 'parent-page',
        title: 'Parent page',
      );
      navigation.selectNode(page);

      final folder = navigation.addAssetsFolder(folderId: 'folder-1');
      final siblingPage = navigation.addPage(
        pageId: 'sibling-page',
        title: 'Sibling page',
        placement: PagePlacement.child,
      );

      expect(group.children, [page]);
      expect(page.children, [folder, siblingPage]);
      expect(folder.children, isEmpty);
      expect(navigation.selectedNode, same(siblingPage));
      expect(navigation.selectedAssetFolderId, isNull);
    });

    test('round-trips asset folders and ignores serialized child nodes', () {
      final folder =
          NavigationNode.assetsFolder(
              title: 'Reference files',
              folderId: 'folder-1',
            )
            ..assets.add(
              const BookletAsset(
                id: 'asset-1',
                name: 'diagram.png',
                path: 'assets/folder-1/asset-1.png',
              ),
            );
      final json = folder.toJson()
        ..['children'] = [
          NavigationNode.page(
            title: 'Invalid child',
            pageId: 'child-page',
          ).toJson(),
        ];

      final restored = NavigationNode.fromJson(json);

      expect(restored.isAssetsFolder, isTrue);
      expect(restored.folderId, 'folder-1');
      expect(restored.assets.single.name, 'diagram.png');
      expect(restored.children, isEmpty);
    });
  });
}
