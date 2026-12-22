import 'dart:convert';

import 'package:flutter/material.dart';

import 'table_document.dart';

class TableEditor extends StatefulWidget {
  const TableEditor({super.key, required this.state});
  final TableComponentState state;
  @override
  State<TableEditor> createState() => _TableEditorState();
}

class _TableEditorState extends State<TableEditor> {
  late final TableComponentState draft = widget.state.clone();
  final controller = TextEditingController();
  final List<String> undo = [], redo = [];
  int row = 0, column = 0;
  bool closing = false;
  String get snapshot => jsonEncode(draft.toJson());
  TableCellData get cell => draft.rows[row][column];
  @override
  void initState() {
    super.initState();
    controller.text = cell.text;
  }

  void change(VoidCallback action) {
    undo.add(snapshot);
    redo.clear();
    setState(action);
  }

  void select(int r, int c) => setState(() {
    row = r;
    column = c;
    controller.text = cell.text;
  });
  void history(List<String> source, List<String> target) {
    if (source.isEmpty) return;
    target.add(snapshot);
    setState(() {
      draft.restore(
        Map<String, dynamic>.from(jsonDecode(source.removeLast()) as Map),
      );
      row = row.clamp(0, draft.rows.length - 1);
      column = column.clamp(0, draft.columnCount - 1);
      controller.text = cell.text;
    });
  }

  void moveRow(int destination) {
    draft.moveRow(row, destination);
    row = destination;
  }

  void moveColumn(int destination) {
    draft.moveColumn(column, destination);
    column = destination;
  }

  PopupMenuItem<VoidCallback> action(
    String label,
    VoidCallback callback, {
    bool enabled = true,
    bool destructive = false,
  }) => PopupMenuItem(
    enabled: enabled,
    value: callback,
    child: Text(
      label,
      style: destructive && enabled ? const TextStyle(color: Colors.red) : null,
    ),
  );

  static const alignments = [TextAlign.left, TextAlign.center, TextAlign.right];
  static const double actionMenuWidth = 148;

  Widget actionMenu(
    String label,
    IconData icon,
    List<PopupMenuItem<VoidCallback>> items,
  ) => PopupMenuButton<VoidCallback>(
    tooltip: '$label actions',
    constraints: const BoxConstraints.tightFor(width: actionMenuWidth),
    position: PopupMenuPosition.under,
    onSelected: change,
    itemBuilder: (_) => items,
    child: SizedBox(
      width: actionMenuWidth,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(label)),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    ),
  );

  Future<void> close() async {
    if (snapshot != jsonEncode(widget.state.toJson())) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Discard table changes?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep editing'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      if (discard != true) return;
    }
    if (mounted) {
      setState(() => closing = true);
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: closing,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) close();
    },
    child: Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close table',
          icon: const Icon(Icons.close),
          onPressed: close,
        ),
        title: const Text('Edit table'),
        actions: [
          IconButton(
            tooltip: 'Undo',
            onPressed: undo.isEmpty ? null : () => history(undo, redo),
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: 'Redo',
            onPressed: redo.isEmpty ? null : () => history(redo, undo),
            icon: const Icon(Icons.redo),
          ),
          TextButton(
            onPressed: () {
              widget.state.restore(draft.toJson());
              setState(() => closing = true);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 108,
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Wrap(
                  spacing: 8,
                  children: [
                    actionMenu('Row', Icons.table_rows_outlined, [
                      action('Row above', () {
                        draft.insertRow(row);
                        row++;
                      }),
                      action('Row below', () => draft.insertRow(row + 1)),
                      action(
                        'Move up',
                        () => moveRow(row - 1),
                        enabled: row > 0,
                      ),
                      action(
                        'Move down',
                        () => moveRow(row + 1),
                        enabled: row < draft.rows.length - 1,
                      ),
                      action(
                        'Delete row',
                        () {
                          draft.removeRow(row);
                          row = row.clamp(0, draft.rows.length - 1);
                          controller.text = cell.text;
                        },
                        enabled: draft.rows.length > 1,
                        destructive: true,
                      ),
                    ]),
                    actionMenu('Column', Icons.view_column_outlined, [
                      action('Column left', () {
                        draft.insertColumn(column);
                        column++;
                      }),
                      action(
                        'Column right',
                        () => draft.insertColumn(column + 1),
                      ),
                      action(
                        'Move left',
                        () => moveColumn(column - 1),
                        enabled: column > 0,
                      ),
                      action(
                        'Move right',
                        () => moveColumn(column + 1),
                        enabled: column < draft.columnCount - 1,
                      ),
                      action(
                        'Delete column',
                        () {
                          draft.removeColumn(column);
                          column = column.clamp(0, draft.columnCount - 1);
                          controller.text = cell.text;
                        },
                        enabled: draft.columnCount > 1,
                        destructive: true,
                      ),
                    ]),
                    FilterChip(
                      label: const Text('Header row'),
                      selected: draft.header,
                      onSelected: (v) => change(() => draft.header = v),
                    ),
                    FilterChip(
                      label: const Text('Borders'),
                      selected: draft.borders,
                      onSelected: (v) => change(() => draft.borders = v),
                    ),
                    FilterChip(
                      label: const Text('Striped rows'),
                      selected: draft.striped,
                      onSelected: (v) => change(() => draft.striped = v),
                    ),
                    DropdownButton<double>(
                      value: draft.columnWidth,
                      items:
                          {
                                80.0,
                                120.0,
                                160.0,
                                240.0,
                                320.0,
                                400.0,
                                draft.columnWidth,
                              }
                              .map(
                                (v) => DropdownMenuItem(
                                  value: v,
                                  child: Text('Table width ${v.toInt()}'),
                                ),
                              )
                              .toList(),
                      onChanged: (v) {
                        if (v != null) change(() => draft.columnWidth = v);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TableScrollView(
                width: draft.tableWidth,
                scrollVertically: true,
                child: TablePreview(
                  state: draft,
                  onCell: select,
                  selectedRow: row,
                  selectedColumn: column,
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Wrap(
                          spacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text('R${row + 1}, C${column + 1}'),
                            DropdownButton<double>(
                              key: const ValueKey('column-width-percentage'),
                              value: draft.columnWidthPercentage(column),
                              items:
                                  {
                                        10.0,
                                        25.0,
                                        50.0,
                                        60.0,
                                        75.0,
                                        100.0,
                                        120.0,
                                        150.0,
                                        200.0,
                                        300.0,
                                        draft.columnWidthPercentage(column),
                                      }
                                      .map(
                                        (value) => DropdownMenuItem(
                                          value: value,
                                          child: Text(
                                            'Column width ${value.toStringAsFixed(0)}%',
                                          ),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  change(
                                    () => draft.setColumnWidthPercentage(
                                      column,
                                      value,
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Wrap(
                            spacing: 12,
                            children: [
                              ToggleButtons(
                                constraints: const BoxConstraints.tightFor(
                                  width: 48,
                                  height: 36,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                isSelected: [cell.bold, cell.italic],
                                onPressed: (index) => change(() {
                                  if (index == 0) {
                                    cell.bold = !cell.bold;
                                  } else {
                                    cell.italic = !cell.italic;
                                  }
                                }),
                                children: const [
                                  Tooltip(
                                    message: 'Bold',
                                    child: Icon(Icons.format_bold),
                                  ),
                                  Tooltip(
                                    message: 'Italic',
                                    child: Icon(Icons.format_italic),
                                  ),
                                ],
                              ),
                              ToggleButtons(
                                constraints: const BoxConstraints.tightFor(
                                  width: 48,
                                  height: 36,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                isSelected: [
                                  for (final alignment in alignments)
                                    cell.alignment == alignment,
                                ],
                                onPressed: (index) => change(
                                  () => cell.alignment = alignments[index],
                                ),
                                children: const [
                                  Tooltip(
                                    message: 'Align left',
                                    child: Icon(Icons.format_align_left),
                                  ),
                                  Tooltip(
                                    message: 'Align center',
                                    child: Icon(Icons.format_align_center),
                                  ),
                                  Tooltip(
                                    message: 'Align right',
                                    child: Icon(Icons.format_align_right),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            DropdownButton<int>(
                              value: cell.color ?? 0,
                              items: [
                                const DropdownMenuItem(
                                  value: 0,
                                  child: Text('No fill'),
                                ),
                                for (final entry in <String, Color>{
                                  'Yellow': Colors.yellow.shade100,
                                  'Blue': Colors.blue.shade100,
                                  'Green': Colors.green.shade100,
                                  'Pink': Colors.pink.shade100,
                                }.entries)
                                  DropdownMenuItem(
                                    value: entry.value.toARGB32(),
                                    child: Text(entry.key),
                                  ),
                                if (cell.color != null &&
                                    ![
                                      Colors.yellow.shade100,
                                      Colors.blue.shade100,
                                      Colors.green.shade100,
                                      Colors.pink.shade100,
                                    ].any((v) => v.toARGB32() == cell.color))
                                  DropdownMenuItem(
                                    value: cell.color,
                                    child: const Text('Custom'),
                                  ),
                              ],
                              onChanged: (v) =>
                                  change(() => cell.color = v == 0 ? null : v),
                            ),
                            TextButton(
                              onPressed: () => change(() {
                                cell.text = '';
                                controller.clear();
                              }),
                              child: const Text('Clear cell'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Cell text',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) => change(() => cell.text = v),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
