import 'dart:ui' show PointerDeviceKind;

import 'package:booklet/ui/sidebar/pages_navigation/folder_icon.dart';
import 'package:booklet/ui/sidebar/pages_navigation/navigation_node.dart';
import 'package:booklet/ui/sidebar/pages_navigation/pages_navigation_vm.dart';
import 'package:booklet/ui/sidebar/pages_navigation/pages_navigation_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('folder arrow rotates a quarter turn and back', (tester) async {
    Future<void> show(bool expanded) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: FolderDisclosureArrow(expanded: expanded),
      ),
    );
    double turns() => tester
        .widget<RotationTransition>(find.byType(RotationTransition))
        .turns
        .value;
    await show(false);
    expect(turns(), 0);
    await show(true);
    await tester.pump(const Duration(milliseconds: 90));
    expect(turns(), inExclusiveRange(0, 0.25));
    await tester.pumpAndSettle();
    expect(turns(), 0.25);
    await show(false);
    await tester.pumpAndSettle();
    expect(turns(), 0);
  });

  testWidgets(
    'gold folder animates in both directions and respects reduced motion',
    (tester) async {
      Future<void> show(bool expanded, {bool reduced = false}) =>
          tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Center(child: FolderIcon(size: 16, expanded: expanded)),
            ),
          );
      CustomPainter painter() =>
          tester.widget<CustomPaint>(find.byType(CustomPaint)).painter!;
      await show(false);
      final closed = painter();
      await show(true);
      await tester.pump(const Duration(milliseconds: 90));
      final halfway = painter();
      expect(halfway.shouldRepaint(closed), isTrue);
      await tester.pumpAndSettle();
      final open = painter();
      expect(open.shouldRepaint(halfway), isTrue);
      await show(false);
      await tester.pumpAndSettle();
      expect(painter().shouldRepaint(closed), isFalse);
      await show(true, reduced: true);
      expect(painter().shouldRepaint(open), isFalse);
    },
  );

  group('PagesNavigationVM selected-node actions', () {
    testWidgets('moves a page by drag and selects a range with Shift', (
      tester,
    ) async {
      final navigation = PagesNavigationVM();
      Set<NavigationNode>? copiedPages;
      final sourceGroup = navigation.addFolder(title: 'Source group');
      final sourcePage = NavigationNode.page(
        title: 'Source page',
        pageId: 'source-page',
      );
      sourceGroup.children.add(sourcePage);
      final targetGroup = navigation.addFolder(
        title: 'Target group',
        atRoot: true,
      );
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
                onSearch: () {},
                onPageSelected: navigation.selectNode,
                onCreateFolder: () => navigation.addFolder(),
                onAddPageBelow: () => navigation.addPage(
                  pageId: 'new',
                  title: 'New sibling page',
                ),

                isReadOnly: false,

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

      expect(find.byIcon(Icons.notes), findsNothing);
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
      expect(navigation.groups.every((node) => node.isFolder), isTrue);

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
      await tester.tap(find.text('Target group'));
      await tester.pumpAndSettle();
      expect(find.text('Existing page'), findsNothing);
      await tester.tap(find.text('Target group'));
      await tester.pumpAndSettle();
      expect(find.text('Existing page'), findsOneWidget);
      expect(find.byTooltip('Select document root'), findsNothing);
      final collapse = find.byTooltip('Collapse all folders');
      expect(
        tester.getCenter(collapse).dx,
        lessThan(tester.getCenter(find.byIcon(Icons.search)).dx),
      );
      await tester.tap(collapse);
      await tester.pumpAndSettle();
      expect(find.text('Existing page'), findsNothing);
      await tester.tap(find.byTooltip('Expand all folders'));
      await tester.pumpAndSettle();
      expect(navigation.selectedPageId, targetPage.pageId);
      await tester.tap(find.byTooltip('Add to navigation'));
      await tester.pumpAndSettle();
      expect(find.text('New folder'), findsOneWidget);
      expect(find.text('Add child page'), findsNothing);
      await tester.tap(find.text('New page'));
      await tester.pumpAndSettle();
      expect(targetGroup.children.last.pageId, 'new');
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    test('expand and collapse reach hidden nested folders without changing selection', () {
      final vm = PagesNavigationVM();
      final root = vm.addFolder();
      final nested = vm.addFolder();
      final page = vm.addPage(pageId: 'leaf', title: 'Leaf');
      root.isExpanded = false;
      expect(vm.hasOpenFolders, isFalse);
      for (final expanded in [true, false, true]) {
        vm.setFoldersExpanded(expanded);
        expect(root.isExpanded, expanded);
        expect(nested.isExpanded, expanded);
        expect(vm.selectedNode, same(page));
      }
    });

    test('tracks the selected page path through collapsed ancestors', () {
      final navigation = PagesNavigationVM();
      final group = navigation.addFolder();
      final parent = NavigationNode.folder(title: 'Parent')..isExpanded = false;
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
      final group = navigation.addFolder(title: 'Old group');
      navigation.selectNode(group);

      final renamed = navigation.renameNode(group, 'New group');

      expect(renamed, same(group));
      expect(group.title, 'New group');
    });

    test('deletes a selected group and selects a surviving page', () {
      final navigation = PagesNavigationVM();
      final removedGroup = navigation.addFolder(title: 'Group to delete');
      final removedPage = NavigationNode.page(
        title: 'Page to delete',
        pageId: 'removed-page',
      );
      removedGroup.children.add(removedPage);
      final remainingGroup = navigation.addFolder(
        title: 'Remaining group',
        atRoot: true,
      );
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

    test('duplicates a folder subtree with fresh page IDs', () {
      final vm = PagesNavigationVM();
      final folder = vm.addFolder();
      final nested = vm.addFolder();
      final page = vm.addPage(pageId: 'id', title: 'Title');
      final copy = vm.duplicateNode(folder)!;
      expect(copy.children.single, isNot(same(nested)));
      expect(copy.children.single.children.single.pageId, isNot(page.pageId));
    });

    test('pastes a page at the end of the selected group', () {
      final navigation = PagesNavigationVM();
      final group = navigation.addFolder(title: 'Research');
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
      expect(navigation.groups.every((node) => node.isFolder), isTrue);
      expect(group.children, [existingPage, pasted]);
      expect(pasted.isPage, isTrue);
      expect(pasted.pageId, isNot(copiedPage.pageId));
      expect(navigation.selectedNode, same(pasted));
    });

    test('preserves loose root pages when loading navigation', () {
      final loosePage = NavigationNode.page(
        title: 'Legacy page',
        pageId: 'legacy-page',
      );
      final existingGroup = NavigationNode.folder(title: 'Existing group');
      final navigation = PagesNavigationVM();

      navigation.replaceGroups([
        loosePage,
        existingGroup,
      ], selectedPageId: loosePage.pageId);

      expect(navigation.groups, hasLength(2));
      expect(navigation.groups, [loosePage, existingGroup]);
      expect(navigation.selectedNode, same(loosePage));
    });

    test('reorders groups and moves pages between groups', () {
      final navigation = PagesNavigationVM();
      final firstGroup = navigation.addFolder(title: 'First');
      final secondGroup = navigation.addFolder(title: 'Second', atRoot: true);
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
      expect(navigation.groups.every((node) => node.isFolder), isTrue);
    });

    test('moves pages to a new level and rejects descendant cycles', () {
      final navigation = PagesNavigationVM();
      final group = navigation.addFolder(title: 'Group');
      final parent = NavigationNode.folder(title: 'Parent');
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
      final source = navigation.addFolder(title: 'Source');
      final target = navigation.addFolder(title: 'Target', atRoot: true);
      final parent = NavigationNode.folder(title: 'Parent');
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

    test('pages are leaves and new items beside a page stay siblings', () {
      final vm = PagesNavigationVM();
      final folder = vm.addFolder();
      final page = vm.addPage(pageId: 'a', title: 'A');
      final nested = vm.addFolder();
      expect(folder.children, [page, nested]);
      expect(vm.moveNode(nested, page, into: true), isFalse);
      expect(() => page.children.add(nested), throwsUnsupportedError);
      expect(vm.moveNode(folder, nested, into: true), isFalse);
    });
  });
}
