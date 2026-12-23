class AiBlock {
  const AiBlock._(this.type, this.text, this.rows);
  final String type;
  final String text;
  final List<List<String>> rows;

  static const types = [
    'title',
    'heading',
    'subheading',
    'text',
    'bulleted_list',
    'numbered_list',
    'checklist',
    'code_block',
    'table',
  ];

  static List<AiBlock> parse(Object? data) {
    if (data case {'blocks': List blocks}
        when blocks.isNotEmpty && blocks.length <= 80) {
      return List.unmodifiable(
        blocks.map((block) {
          if (block
              case {'type': String type, 'text': String text, 'rows': List rows}
              when types.contains(type)) {
            if (type != 'table' && text.trim().isNotEmpty && rows.isEmpty) {
              return AiBlock._(type, text.trimRight(), const []);
            }
            if (type == 'table' &&
                text.isEmpty &&
                rows.isNotEmpty &&
                rows.length <= 50) {
              final cells = <List<String>>[];
              for (final row in rows) {
                if (row is! List ||
                    row.isEmpty ||
                    row.length > 12 ||
                    (cells.isNotEmpty && cells.first.length != row.length) ||
                    row.any((cell) => cell is! String)) {
                  throw const FormatException('Invalid table');
                }
                cells.add(List<String>.unmodifiable(row));
              }
              return AiBlock._(type, '', List.unmodifiable(cells));
            }
          }
          throw const FormatException('Invalid block');
        }),
      );
    }
    throw const FormatException('Invalid draft');
  }

  Map<String, dynamic> toJson() => {'type': type, 'text': text, 'rows': rows};
}
