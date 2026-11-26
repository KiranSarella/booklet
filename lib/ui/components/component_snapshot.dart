import 'package:booklet/ui/components/inbuilt_components/component_defs/icon_component.dart';
import 'package:booklet/business/components_business/component_def.dart';
import 'package:booklet/ui/components/composed/composed_component.dart';
import 'package:booklet/ui/components/composed/composition.dart';
import 'package:booklet/ui/components/gantt_chart/gantt_chart_document.dart';
import 'package:booklet/ui/components/math_graph/math_graph_document.dart';
import 'package:booklet/ui/components/statistical_chart/statistical_chart_document.dart';
import 'package:booklet/ui/components/table/table_document.dart';
import 'package:booklet/ui/components/drawing/drawing_document.dart';

import 'dart:convert';

import 'package:booklet/ui/components/component_box.dart';
import 'package:booklet/ui/components/component_state.dart';
import 'package:booklet/ui/components/inbuilt_components/component_defs/code_block_component.dart';
import 'package:booklet/ui/components/inbuilt_components/component_defs/math_component.dart';
import 'package:booklet/ui/components/inbuilt_components/inbuilt_components.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:uuid/uuid.dart';

/// An immutable copy of component content for history and copy/paste.
/// Composed components retain a library reference rather than duplicating the
/// layout, so restored content always uses the current composition structure.
class ComponentSnapshot {
  ComponentSnapshot._({
    required this.typeKey,
    this.kind = ComponentKind.inbuilt,
    this.delta,
    this.extra = const {},
  });

  final String typeKey;
  final ComponentKind kind;
  final List<dynamic>? delta;
  final Map<String, dynamic> extra;

  factory ComponentSnapshot.capture(ComponentBox box) {
    final snapshot = _captureContent(box);
    if (!box.hasFocusBar) return snapshot;
    return ComponentSnapshot._(
      typeKey: snapshot.typeKey,
      kind: snapshot.kind,
      delta: snapshot.delta,
      extra: {...snapshot.extra, 'focusBar': true},
    );
  }

  static ComponentSnapshot _captureContent(ComponentBox box) {
    final component = box.component;
    final state = component.state;

    if (state is ComposedState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        kind: component.def.kind,
        extra: state.toJson(),
      );
    }
    if (state is QuoteComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        delta: state.quote.textDelta,
        extra: {'authorDelta': state.author.textDelta},
      );
    }
    if (state is AssetsComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: {'assets': state.output},
      );
    }
    if (state is GanttChartState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: state.toJson(),
      );
    }
    if (state is MathGraphState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: state.toJson(),
      );
    }
    if (state is StatisticalChartState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: state.toJson(),
      );
    }
    if (state is TableComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: state.toJson(),
      );
    }
    if (state is DrawingComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: state.toJson(),
      );
    }
    if (state is IconComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: state.toJson(),
      );
    }
    if (state is ImageComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: {
          'mediaPath': state.mediaPath,
          'caption': state.caption,
          'imageSize': state.imageSize,
          'width': state.width,
          'height': state.height,
        },
      );
    }
    if (state is FileMediaComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: {'mediaPath': state.mediaPath, 'caption': state.caption},
      );
    }
    if (state is AudioComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: {'mediaPath': state.mediaPath},
      );
    }
    if (state is CodeBlockComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: {'code': state.controller.text, 'language': state.languageId},
      );
    }
    if (state is MathComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: {'formula': state.controller.text},
      );
    }
    if (state is EmbedComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: {'content': state.content},
      );
    }
    if (state is LocationComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: state.output,
      );
    }
    if (state is LinkComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        extra: {'url': state.url, 'title': state.title},
      );
    }
    if (state is ListItemComponentState) {
      return ComponentSnapshot._(
        typeKey: component.def.key,
        delta: component.textDelta,
        extra: {
          'nestingLevel': state.nestingLevel,
          if (state is BulletedListComponentState) 'symbol': state.symbol,
          if (state is NumberedListComponentState)
            'numberStyle': state.numberStyle,
          if (state is NumberedListComponentState && state.customMarker != null)
            'customMarker': state.customMarker,
          if (state is NumberedListComponentState &&
              state.customSequenceNumber != null)
            'customSequenceNumber': state.customSequenceNumber,
          if (state is ChecklistComponentState) 'checked': state.isChecked,
        },
      );
    }
    // Plain text-based components (title, heading, text, lists, etc.).
    return ComponentSnapshot._(
      typeKey: component.def.key,
      delta: component.textDelta,
    );
  }

  /// Builds a brand-new [ComponentBox] (with a fresh id) from this snapshot.
  ComponentBox instantiate({String? id}) {
    final component = kind == ComponentKind.composed
        ? ComposedComponent(
            id ?? const Uuid().v4(),
            CompositionLibrary.resolve(
              typeKey.substring('composed:'.length),
              legacy: extra['template'] is Map
                  ? Map<String, dynamic>.from(extra['template'] as Map)
                  : null,
            ),
          )
        : InbuiltComponents.prepareCompoent(id ?? const Uuid().v4(), typeKey);
    final state = component.state;

    if (state is ComposedState) {
      state.restore(extra);
    } else if (state is AssetsComponentState) {
      state.restoreAssets(extra['assets'] as List? ?? const []);
    } else if (state is QuoteComponentState) {
      final authorDelta = extra['authorDelta'] as List<dynamic>?;
      if (authorDelta != null) {
        state.author.controller.document = Document.fromJson(authorDelta);
      }
    } else if (state is GanttChartState) {
      state.restore(extra);
    } else if (state is MathGraphState) {
      state.restore(extra);
    } else if (state is StatisticalChartState) {
      state.restore(extra);
    } else if (state is TableComponentState) {
      state.restore(extra);
    } else if (state is DrawingComponentState) {
      state.restore(extra);
    } else if (state is IconComponentState) {
      state.restore(extra);
    } else if (state is ImageComponentState) {
      state.caption = extra['caption'] as String? ?? '';
      state.mediaPath = extra['mediaPath'] as String?;
      state.imageSize = extra['imageSize'] as String?;
      state.width = extra['width'] as int?;
      state.height = extra['height'] as int?;
    } else if (state is FileMediaComponentState) {
      state.caption = extra['caption'] as String? ?? '';
      state.mediaPath = extra['mediaPath'] as String?;
    } else if (state is AudioComponentState) {
      state.mediaPath = extra['mediaPath'] as String?;
    } else if (state is CodeBlockComponentState) {
      state.controller.text = extra['code'] as String? ?? '';
      state.setLanguage(extra['language'] as String? ?? 'plaintext');
    } else if (state is MathComponentState) {
      state.controller.text = extra['formula'] as String? ?? '';
    } else if (state is EmbedComponentState) {
      state.setContent(extra['content'] as String? ?? '');
    } else if (state is LocationComponentState) {
      state.restore(extra);
    } else if (state is LinkComponentState) {
      state.setValues(
        url: extra['url'] as String? ?? '',
        title: extra['title'] as String?,
      );
    }
    if (state is ListItemComponentState) {
      final nestingLevel = extra['nestingLevel'];
      if (nestingLevel is num) {
        state.nestingLevel = nestingLevel.toInt();
      }
      if (state is BulletedListComponentState) {
        state.symbol = extra['symbol'] as String? ?? '•';
      } else if (state is NumberedListComponentState) {
        state.numberStyle = extra['numberStyle'] as String? ?? '1.';
        state.customMarker = extra['customMarker'] as String?;
        final customNumber = extra['customSequenceNumber'];
        if (customNumber is num) {
          state.setCustomSequenceNumber(customNumber.toInt());
        }
      } else if (state is ChecklistComponentState) {
        state.isChecked = extra['checked'] as bool? ?? false;
      }
    }

    final box = ComponentBox(component: component, delta: delta);
    box.hasFocusBar = extra['focusBar'] == true;
    return box;
  }

  Map<String, dynamic> toJson() => {
    'type': typeKey,
    'kind': kind.name,
    if (delta != null) 'delta': delta,
    if (extra.isNotEmpty) 'extra': extra,
  };

  factory ComponentSnapshot.fromJson(Map<String, dynamic> json) {
    json = Map<String, dynamic>.from(jsonDecode(jsonEncode(json)) as Map);
    final rawExtra = json['extra'];
    return ComponentSnapshot._(
      typeKey: json['type'] as String,
      kind:
          json['kind'] == 'composed' ||
              (json['type'] as String).startsWith('composed:')
          ? ComponentKind.composed
          : ComponentKind.inbuilt,
      delta: (json['delta'] as List?)?.cast<dynamic>(),
      extra: rawExtra is Map ? Map<String, dynamic>.from(rawExtra) : const {},
    );
  }
}
