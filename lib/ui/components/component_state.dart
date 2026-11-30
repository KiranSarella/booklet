import 'package:booklet/application/asset_manager_controller.dart';
import 'package:booklet/business/booklet_asset.dart';
import 'package:booklet/ui/sidebar/pages_navigation/navigation_node.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';

abstract class ComponentState extends ChangeNotifier {
  bool isSelected = false;
  bool isFocused = false;

  Object? get output;

  List<dynamic>? get textDelta => null;
}

mixin TextComponentStateOwner {
  Attribute<dynamic> get alignment;

  List<dynamic>? _delta;
  TextComponentState? _state;

  TextComponentState get state =>
      _state ??= createTextComponentState(delta: _delta);

  TextComponentState createTextComponentState({List<dynamic>? delta}) =>
      TextComponentState(alignment, delta: delta);

  // void initialize({List<dynamic>? delta}) {
  //   _delta = delta;
  //   if (delta != null && _state != null) {
  //     _state!.controller.document = Document.fromJson(delta);
  //   }
  // }

  void initialize({List<dynamic>? delta}) {
    _delta = delta;
    if (delta == null) return;

    final textState = _state ??= createTextComponentState(delta: delta);
    textState.replaceDocument(Document.fromJson(delta));
  }

  Object get output => state.output;

  List<dynamic> get textDelta => state.textDelta;

  void dispose() => state.dispose();
}

// mixin TextComponentStateOwner {
//   List<dynamic>? _delta;
//   TextComponentState? _state;

//   TextComponentState get state =>
//       _state ??= TextComponentState(Attribute.leftAlignment, delta: _delta);

//   void initialize({List<dynamic>? delta}) {
//     _delta = delta;
//     if (delta != null && _state != null) {
//       _state!.controller.document = Document.fromJson(delta);
//     }
//   }

//   Object get output => state.output;

//   List<dynamic> get textDelta => state.textDelta;

//   void dispose() => state.dispose();
// }

class TextComponentState extends ComponentState {
  /// Runtime presentation for text fields hosted inside a composition.
  bool showPlaceholderWhenIdle = false;

  TextComponentState(this.alignment, {List<dynamic>? delta})
    : _initialDelta = delta {
    controller.addListener(notifyListeners);
    // controller.formatSelection(alignment);
    controller.formatText(0, controller.document.length, alignment);
  }

  final Attribute<dynamic> alignment;
  final List<dynamic>? _initialDelta;

  /// Restores component alignment when edits replace the document terminator.
  void replaceDocument(Document document) {
    readingHighlights.value = {};
    controller.document = document;
    controller.formatText(0, document.length, alignment);
  }

  late final QuillController controller = QuillController(
    config: QuillControllerConfig(
      clipboardConfig: QuillClipboardConfig(
        enableExternalRichPaste: false,
        onClipboardPaste: _handleClipboardPaste,
      ),
    ),
    document: _initialDelta == null
        ? Document()
        : Document.fromJson(_initialDelta),
    selection: const TextSelection.collapsed(offset: 0),
  );

  // Reading annotations are deliberately separate from the document delta.
  VoidCallback? onReadingHighlightsChanged;
  final readingHighlights = ValueNotifier<Map<int, Color>>({});

  void highlightReadingSelection(Color? color) {
    final selection = controller.selection;
    if (!controller.readOnly || !selection.isValid || selection.isCollapsed) {
      return;
    }
    final colors = Map<int, Color>.from(readingHighlights.value);
    final end = selection.end.clamp(0, controller.document.length - 1);
    for (var i = selection.start.clamp(0, end); i < end; i++) {
      if (color == null) {
        colors.remove(i);
      } else {
        colors[i] = color;
      }
    }
    readingHighlights.value = colors;
    onReadingHighlightsChanged?.call();
  }

  /// Returns true when the text was consumed (split across components).
  Future<bool> Function(String text)? onPasteText;

  Future<bool> _handleClipboardPaste() async {
    final handler = onPasteText;
    if (handler == null) return false;
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (text == null || text.isEmpty) return false;
    return handler(text);
  }

  /// Pastes plain text into this component, removing one break per newline run.
  Future<void> pasteWithFewerLineBreaks() async {
    if (controller.readOnly) return;
    // Menu clicks and asynchronous clipboard reads can move editor focus.
    // Keep the insertion range from when the command was invoked.
    final selection = controller.selection;
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (text == null || text.isEmpty || controller.readOnly) return;
    final normalized = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final cleaned = normalized.replaceAllMapped(
      RegExp(r'\n+'),
      (match) => match[0]!.length == 1 ? ' ' : match[0]!.substring(1),
    );
    final end = controller.document.length - 1;
    final start = selection.isValid ? selection.start.clamp(0, end) : end;
    final length = selection.isValid
        ? selection.end.clamp(start, end) - start
        : 0;
    controller.replaceText(
      start,
      length,
      cleaned,
      TextSelection.collapsed(offset: start + cleaned.length),
    );
    focusNode.requestFocus();
  }

  late final FocusNode focusNode = FocusNode();
  VoidCallback? onBackspaceAtStart;
  ValueChanged<bool>? onMoveToAdjacentTextComponent;

  @override
  String get output => controller.document.toPlainText();

  @override
  List<dynamic> get textDelta => controller.document.toDelta().toJson();

  @override
  void dispose() {
    readingHighlights.dispose();
    controller.removeListener(notifyListeners);
    controller.dispose();
    focusNode.dispose();
    super.dispose();
  }
}

abstract class ListItemComponentState extends TextComponentState {
  ListItemComponentState(super.alignment, {super.delta});

  int _nestingLevel = 0;

  int get nestingLevel => _nestingLevel;
  set nestingLevel(int value) {
    final nextValue = value < 0 ? 0 : value;
    if (_nestingLevel == nextValue) return;
    _nestingLevel = nextValue;
    notifyListeners();
  }
}

class BulletedListComponentState extends ListItemComponentState {
  BulletedListComponentState(
    super.alignment, {
    super.delta,
    String symbol = '•',
  }) {
    this.symbol = symbol;
  }

  static const symbols = ['•', '-', '–', '→', '✓', '★', '◆'];

  String _symbol = '•';
  String get symbol => _symbol;
  set symbol(String value) {
    if (_symbol == value ||
        value.trim().isEmpty ||
        value.characters.length != 1) {
      return;
    }
    _symbol = value;
    notifyListeners();
  }
}

class NumberedListComponentState extends ListItemComponentState {
  NumberedListComponentState(
    super.alignment, {
    super.delta,
    String numberStyle = '1.',
  }) {
    this.numberStyle = numberStyle;
  }

  static const numberStyles = ['1.', 'a.', 'i.', '1)', 'Custom'];

  String? _customMarker;
  String? get customMarker => _customMarker;
  set customMarker(String? value) {
    if (_customMarker == value) return;
    _customMarker = value;
    notifyListeners();
  }

  int _sequenceNumber = 1;
  int? _customSequenceNumber;
  int? get customSequenceNumber => _customSequenceNumber;
  int get sequenceNumber => _customSequenceNumber ?? _sequenceNumber;
  set sequenceNumber(int value) {
    if (_sequenceNumber == value) return;
    _sequenceNumber = value;
  }

  void setCustomSequenceNumber(int? value) {
    if (_customSequenceNumber == value) return;
    _customSequenceNumber = value;
    notifyListeners();
  }

  String _numberStyle = '1.';
  String get numberStyle => _numberStyle;
  set numberStyle(String value) {
    if (!numberStyles.contains(value) || _numberStyle == value) return;
    if (value == 'Custom' && _customMarker == null) {
      _customMarker = formatNumber(sequenceNumber);
    }
    _numberStyle = value;
    notifyListeners();
  }

  String formatNumber(int number) => switch (numberStyle) {
    'Custom' => customMarker ?? '$number.',
    'a.' => '${_alphabeticNumber(number)}.',
    'i.' => '${_romanNumber(number)}.',
    '1)' => '$number)',
    _ => '$number.',
  };

  String _alphabeticNumber(int number) {
    var value = number;
    final result = StringBuffer();
    while (value > 0) {
      value--;
      result.writeCharCode(97 + value % 26);
      value ~/= 26;
    }
    return result.toString().split('').reversed.join();
  }

  String _romanNumber(int number) {
    const numerals = [
      (1000, 'm'),
      (900, 'cm'),
      (500, 'd'),
      (400, 'cd'),
      (100, 'c'),
      (90, 'xc'),
      (50, 'l'),
      (40, 'xl'),
      (10, 'x'),
      (9, 'ix'),
      (5, 'v'),
      (4, 'iv'),
      (1, 'i'),
    ];
    var value = number;
    final result = StringBuffer();
    for (final (unit, numeral) in numerals) {
      while (value >= unit) {
        result.write(numeral);
        value -= unit;
      }
    }
    return result.toString();
  }
}

class ChecklistComponentState extends ListItemComponentState {
  ChecklistComponentState(super.alignment, {super.delta});

  bool _isChecked = false;
  bool get isChecked => _isChecked;
  set isChecked(bool value) {
    if (_isChecked == value) return;
    _isChecked = value;
    notifyListeners();
  }
}

/// Shared caption content for media, including notifications for autosave.
abstract class CaptionedMediaComponentState extends ComponentState {
  CaptionedMediaComponentState() {
    captionController.addListener(notifyListeners);
  }

  final TextEditingController captionController = TextEditingController();

  String get caption => captionController.text;
  set caption(String value) {
    if (caption != value) captionController.text = value;
  }

  @override
  void dispose() {
    captionController.dispose();
    super.dispose();
  }
}

class ImageComponentState extends CaptionedMediaComponentState {
  ImageComponentState({
    this._mediaPath,
    this._imageSize,
    this._width,
    this._height,
  });

  String? _mediaPath;
  String? _imageSize;
  int? _width;
  int? _height;

  String? get mediaPath => _mediaPath;
  set mediaPath(String? value) {
    if (_mediaPath != value) {
      _mediaPath = value;
      notifyListeners();
    }
  }

  String? get imageSize => _imageSize;
  set imageSize(String? value) {
    if (_imageSize != value) {
      _imageSize = value;
      notifyListeners();
    }
  }

  int? get width => _width;
  set width(int? value) {
    if (_width != value) {
      _width = value;
      notifyListeners();
    }
  }

  int? get height => _height;
  set height(int? value) {
    if (_height != value) {
      _height = value;
      notifyListeners();
    }
  }

  @override
  String? get output => mediaPath;
}

class VideoComponentState extends FileMediaComponentState {
  VideoComponentState({super.mediaPath});
}

class Model3dComponentState extends FileMediaComponentState {
  Model3dComponentState({super.mediaPath});
}

/// A portable file attachment with an optional caption.
class FileMediaComponentState extends CaptionedMediaComponentState {
  // ignore: prefer_initializing_formals
  FileMediaComponentState({String? mediaPath}) : _mediaPath = mediaPath;

  String? _mediaPath;
  String? get mediaPath => _mediaPath;
  set mediaPath(String? value) {
    if (_mediaPath != value) {
      _mediaPath = value;
      notifyListeners();
    }
  }

  @override
  String? get output => mediaPath;
}

class AudioComponentState extends ComponentState {
  AudioComponentState({this._mediaPath});

  String? _mediaPath;
  String? get mediaPath => _mediaPath;
  set mediaPath(String? value) {
    if (_mediaPath != value) {
      _mediaPath = value;
      notifyListeners();
    }
  }

  @override
  String? get output => mediaPath;
}

class EmbedComponentState extends ComponentState {
  EmbedComponentState({String? content})
    : contentController = TextEditingController(text: content ?? ''),
      content = content ?? '' {
    contentController.addListener(_onContentChanged);
  }

  final TextEditingController contentController;
  final FocusNode focusNode = FocusNode();
  String content;

  void _onContentChanged() {
    content = contentController.text;
    notifyListeners();
  }

  void setContent(String value) {
    content = value;
    contentController.value = TextEditingValue(
      text: content,
      selection: TextSelection.collapsed(offset: content.length),
    );
  }

  @override
  String get output => content;

  @override
  void dispose() {
    contentController.removeListener(_onContentChanged);
    contentController.dispose();
    focusNode.dispose();
    super.dispose();
  }
}

class LinkComponentState extends ComponentState {
  LinkComponentState({String? url, String? title})
    : urlController = TextEditingController(text: url ?? ''),
      titleController = TextEditingController(text: title ?? ''),
      url = url ?? '',
      title = title ?? '' {
    urlController.addListener(_onUrlChanged);
    titleController.addListener(_onTitleChanged);
  }

  final TextEditingController urlController;
  final TextEditingController titleController;
  final FocusNode urlFocusNode = FocusNode();
  final FocusNode titleFocusNode = FocusNode();
  String url;
  String title;

  void _onUrlChanged() {
    url = urlController.text;
    notifyListeners();
  }

  void _onTitleChanged() {
    title = titleController.text;
    notifyListeners();
  }

  void updateUrl(String value) {
    url = value;
    notifyListeners();
  }

  void updateTitle(String value) {
    title = value;
    notifyListeners();
  }

  void setValues({required String url, String? title}) {
    this.url = url;
    this.title = title ?? '';
    urlController.text = this.url;
    titleController.text = this.title;
  }

  static Uri? parseWebUri(String value) {
    final input = value.trim();
    if (input.isEmpty) {
      return null;
    }
    final candidate = input.contains('://') ? input : 'https://$input';
    final uri = Uri.tryParse(candidate);
    if (uri == null ||
        !const ['http', 'https'].contains(uri.scheme.toLowerCase()) ||
        uri.host.isEmpty) {
      return null;
    }
    return uri;
  }

  @override
  Map<String, String> get output => {'url': url, 'title': title};

  @override
  void dispose() {
    urlController.removeListener(_onUrlChanged);
    titleController.removeListener(_onTitleChanged);
    urlController.dispose();
    titleController.dispose();
    urlFocusNode.dispose();
    titleFocusNode.dispose();
    super.dispose();
  }
}

class QuoteComponentState extends ComponentState {
  QuoteComponentState({List<dynamic>? delta})
    : quote = TextComponentState(Attribute.centerAlignment, delta: delta),
      author = TextComponentState(Attribute.centerAlignment) {
    quote.addListener(notifyListeners);
    author.addListener(notifyListeners);
  }

  final TextComponentState quote;
  final TextComponentState author;

  // Relay focus to/from the quote and author fields so the component-level
  // focus state (used for the select-then-edit flow) reflects either field.
  @override
  bool get isFocused => quote.isFocused || author.isFocused;

  @override
  set isFocused(bool value) {
    quote.isFocused = value;
    author.isFocused = value;
  }

  @override
  Map<String, String> get output => {
    'quote': quote.output,
    'author': author.output,
  };

  @override
  List<dynamic> get textDelta => [
    ..._withoutDocumentTerminator(quote.textDelta),
    {'insert': '\n'},
    ...author.textDelta,
  ];

  static List<dynamic> _withoutDocumentTerminator(List<dynamic> delta) {
    final result = delta.map((operation) {
      if (operation is Map) {
        return Map<String, dynamic>.from(operation);
      }
      return operation;
    }).toList();

    if (result.isNotEmpty && result.last is Map) {
      final last = result.last as Map<String, dynamic>;
      if (last['insert'] == '\n') {
        result.removeLast();
      }
    }
    return result;
  }

  @override
  void dispose() {
    quote.removeListener(notifyListeners);
    author.removeListener(notifyListeners);
    quote.dispose();
    author.dispose();
    super.dispose();
  }
}

class AssetsComponentState extends ComponentState {
  final FocusNode focusNode = FocusNode(debugLabel: 'assets-component');

  AssetsComponentState() {
    controller.selectFolder(folder, null);
    controller.onDocumentChanged = notifyListeners;
  }

  final folder = NavigationNode.assetsFolder(
    title: 'Assets',
    folderId: const Uuid().v4(),
  );
  final controller = AssetManagerController();

  Map<String, dynamic> toJson() => {
    'assets': output,
    'assetLayout': folder.assetLayout.name,
  };

  void restore(Map<String, dynamic> data) {
    folder.assetLayout = AssetLayout.fromJson(data['assetLayout']);
    restoreAssets(data['assets'] as List? ?? const []);
  }

  void restoreAssets(List<dynamic> assets) {
    folder.assets
      ..clear()
      ..addAll(
        assets.whereType<Map>().map(
          (asset) => BookletAsset.fromJson(Map<String, dynamic>.from(asset)),
        ),
      );
    controller.selectFolder(folder, null);
  }

  @override
  List<Map<String, dynamic>> get output =>
      folder.assets.map((asset) => asset.toJson()).toList();

  @override
  void dispose() {
    focusNode.dispose();
    controller.dispose();
    super.dispose();
  }
}

/// A geographic point, independent of address text or map providers.
class LocationComponentState extends ComponentState {
  LocationComponentState() {
    nameController.addListener(notifyListeners);
    latitudeController.addListener(notifyListeners);
    longitudeController.addListener(notifyListeners);
  }

  final nameController = TextEditingController();
  final latitudeController = TextEditingController();
  final longitudeController = TextEditingController();
  final focusNode = FocusNode();

  static double? parseCoordinate(String text, double limit) {
    final value = double.tryParse(text.trim());
    return value != null && value.isFinite && value.abs() <= limit
        ? value
        : null;
  }

  double? get latitude => parseCoordinate(latitudeController.text, 90);
  double? get longitude => parseCoordinate(longitudeController.text, 180);
  bool get hasCoordinates => latitude != null && longitude != null;
  String get coordinates => '$latitude, $longitude';

  void restore(Map<String, dynamic> data) {
    nameController.text = data['name']?.toString() ?? '';
    latitudeController.text = data['latitude']?.toString() ?? '';
    longitudeController.text = data['longitude']?.toString() ?? '';
  }

  @override
  Map<String, dynamic> get output => {
    'name': nameController.text,
    'latitude': latitude ?? latitudeController.text,
    'longitude': longitude ?? longitudeController.text,
  };

  @override
  void dispose() {
    nameController.dispose();
    latitudeController.dispose();
    longitudeController.dispose();
    focusNode.dispose();
    super.dispose();
  }
}
