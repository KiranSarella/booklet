import 'dart:convert';
import 'dart:io';

import 'package:uuid/uuid.dart';

/// Page entries keep their identity and layout. Each data file is also
/// identifiable on its own if the page index is lost.
class ComponentData {
  static const types = {
    'table',
    'drawing',
    'math_graph',
    'statistical_chart',
    'gantt_chart',
  };

  static Iterable<(String, String, Map)> _entries(Map component) sync* {
    final type = component['type'];
    if (type is! String) return;
    final id = component['id'];
    if (types.contains(type)) {
      yield (type, id as String? ?? '', component);
    } else if (type.startsWith('composed:')) {
      final children = (component['extra'] ?? component)['children'];
      if (children is! Map) return;
      for (final entry in children.entries) {
        final child = entry.value;
        if (child is! Map || !types.contains(child['type'])) continue;
        final extra = child['extra'];
        if (extra is! Map) continue;
        // Layout node IDs repeat across instances. Runtime child IDs are
        // regenerated on open, so derive a stable ID from instance and node.
        final childId = const Uuid().v5(
          Namespace.url.value,
          jsonEncode([id, entry.key]),
        );
        yield (child['type'] as String, childId, extra);
      }
    }
  }

  static String _path(String type, String id) {
    if (id.isEmpty || id.contains(RegExp(r'[/\\:\x00]'))) {
      throw const FormatException('Invalid component ID');
    }
    return 'components_data/$type/$id.json';
  }

  static Future<void> save(String package, Map component) async {
    for (final (type, id, data) in _entries(component)) {
      final path = _path(type, id);
      final payload = <String, dynamic>{'id': id, 'type': type};
      for (final key in data.keys.toList()) {
        if (!const {'id', 'type', 'kind', 'focusBar'}.contains(key)) {
          payload[key] = data.remove(key);
        }
      }
      final file = File('$package/$path');
      await file.parent.create(recursive: true);
      final temp = File('${file.path}.${const Uuid().v4()}.tmp');
      try {
        await temp.writeAsString(
          const JsonEncoder.withIndent('  ').convert(payload),
        );
        await temp.rename(file.path);
      } finally {
        if (await temp.exists()) await temp.delete();
      }
      data['dataPath'] = path;
    }
  }

  static Iterable<String> paths(Map component) =>
      _references(component).map((entry) => entry.$3);

  static Iterable<(String, String, String, Map)> _references(
    Map component,
  ) sync* {
    for (final (type, id, data) in _entries(component)) {
      if (!data.containsKey('dataPath')) continue;
      final path = _path(type, id);
      if (data['dataPath'] != path) throw FormatException('Expected $path');
      yield (type, id, path, data);
    }
  }

  static Future<void> restore(
    Map component,
    Future<String> Function(String) read,
  ) async {
    for (final (type, id, path, data) in _references(component)) {
      final payload = jsonDecode(await read(path));
      if (payload is! Map || payload['id'] != id || payload['type'] != type) {
        throw FormatException('Invalid component data in $path');
      }
      data.remove('dataPath');
      for (final key in ['id', 'type', 'kind', 'focusBar', 'dataPath']) {
        payload.remove(key);
      }
      data.addAll(payload.cast<String, dynamic>());
    }
  }
}
