import 'package:booklet/ui/components/component_state.dart';
import 'package:booklet/ui/components/composed/composed_component.dart';
import 'package:booklet/ui/components/inbuilt_components/component_defs/code_block_component.dart';
import 'package:booklet/ui/components/inbuilt_components/component_defs/embed_component.dart';
import 'package:booklet/ui/components/inbuilt_components/component_defs/math_component.dart';
import 'package:booklet/ui/components/media/media_url_dialog.dart';
import 'package:booklet/ui/components/table/table_document.dart';

String componentsAsPlainText(Iterable<ComponentState> states) =>
    _joinText(states.map(_componentText));

String _componentText(ComponentState state) => switch (state) {
  BulletedListComponentState() => _listItem(state, state.symbol),
  NumberedListComponentState() => _listItem(
    state,
    state.formatNumber(state.sequenceNumber),
  ),
  ChecklistComponentState() => _listItem(
    state,
    state.isChecked ? '[x]' : '[ ]',
  ),
  TextComponentState() => _richText(state),
  QuoteComponentState() => _joinText([
    _richText(state.quote),
    _richText(state.author),
  ]),
  LinkComponentState() => _joinText([state.title, state.url]),
  CaptionedMediaComponentState() => _joinText([
    _mediaUrl(switch (state) {
      ImageComponentState() => state.mediaPath,
      FileMediaComponentState() => state.mediaPath,
      _ => null,
    }),
    state.caption,
  ]),
  AudioComponentState() => _mediaUrl(state.mediaPath),
  AssetsComponentState() => _joinText(
    state.folder.assets
        .where((asset) => asset.isRemote)
        .map((asset) => asset.path),
  ),
  EmbedComponentState() => _embedUrl(state.content),
  CodeBlockComponentState() => state.output,
  MathComponentState() => state.output,
  LocationComponentState() => state.nameController.text,
  TableComponentState() => _joinText(
    state.rows.map((row) => row.map((cell) => cell.text).join('\t')),
  ),
  ComposedState() => componentsAsPlainText(
    state.leaves.values.map((box) => box.component.state),
  ),
  _ => '',
};

String _joinText(Iterable<String> parts) =>
    parts.where((part) => part.trim().isNotEmpty).join('\n');

String _richText(TextComponentState state) {
  final text = state.output;
  return text.endsWith('\n') ? text.substring(0, text.length - 1) : text;
}

String _listItem(ListItemComponentState state, String marker) {
  final text = _richText(state);
  if (text.trim().isEmpty || marker.trim().isEmpty) return text;
  return '${'  ' * state.nestingLevel}$marker $text';
}

String _mediaUrl(String? value) {
  final url = value?.trim() ?? '';
  return isMediaUrl(url) ? url : '';
}

String _embedUrl(String content) {
  final url = _mediaUrl(content);
  if (url.isNotEmpty) return url;
  return EmbedContentParser.parse(content)?.sourceUri?.toString() ?? '';
}
