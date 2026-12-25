import 'dart:convert';

import 'package:booklet/application/system_fonts.dart';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:booklet/application/appearance_mode.dart';
import 'package:booklet/application/document_settings_controller.dart';

const _defaultColorTransparency = 32;

enum PageTexture {
  dots('Dots'),
  grid('Grid'),
  lines('Lines'),
  blackboard('Blackboard', fixed: true),
  honeycomb('Honeycomb', fixed: true),
  parchment('Parchment', fixed: true),
  linen('Linen', fixed: true),
  cubes('Cubes', fixed: true),
  waves('Waves', fixed: true),
  contours('Contours', fixed: true),
  blueprint('Blueprint', fixed: true),
  watercolor('Watercolor', fixed: true),
  image('Image', fixed: true);

  const PageTexture(this.label, {this.fixed = false});
  final bool fixed;
  final String label;
  static PageTexture parse(Object? value) =>
      values.firstWhere((t) => t.name == value, orElse: () => dots);
  static bool wasEnabled(Object? value) => values.any((t) => t.name == value);
}

enum PageBorderStyle {
  floral('Floral'),
  mango('Mango vine'),
  vineyard('Vineyard'),
  rangoli('Kolam'),
  dottedKolam('Dotted kolam'),
  loopKolam('Loop kolam'),
  diwali('Hanging diyas'),
  peacock('Peacock'),
  gold('Golden diya'),
  spider('Spider-Man'),
  bat('Batman'),
  snow('Snowflakes'),
  oranges('Oranges'),
  bells('Holiday bells'),
  candles('Candlelight'),
  roses('Love'),
  donald('Donald Duck'),
  mechanical('Mechanical'),
  birds('Birds'),
  ocean('Sea animals'),
  sciFi('Sci-fi');

  const PageBorderStyle(this.label);
  final String label;
  static PageBorderStyle parse(Object? value) =>
      values.firstWhere((b) => b.name == value, orElse: () => floral);
}

enum PageWidth { normal, wide }

enum PageFontRole { body, headings }

class PageSettingsController extends ChangeNotifier {
  PageSettingsController(
    this.documentSettingsController, {
    this.baseFontSize = 16,
    this.isAndroidTablet = false,
  }) : _pageWidth = isAndroidTablet ? PageWidth.wide : PageWidth.normal,
       originalBaseFontSize = baseFontSize,
       _light = _Palette.light(),
       _dark = _Palette.dark();

  static const _appearanceModeKey = 'editor.appearanceMode';
  static const _baseFontSizeKey = 'editor.baseFontSize';
  static const _paletteKeyPrefix = 'editor.palette';
  static const _pageWidthKey = 'editor.pageWidth';
  static const _lightThemesKey = 'editor.themes.light';
  static const _darkThemesKey = 'editor.themes.dark';

  // Secondary appearance: scoped to the page view only. 'auto' follows the
  // primary document appearance instead of the system brightness directly.
  final DocumentSettingsController documentSettingsController;
  final double originalBaseFontSize;
  final bool isAndroidTablet;
  final _preferences = SharedPreferences.getInstance();
  final _Palette _light;
  final _Palette _dark;
  final List<PageColorTheme> _lightCustomThemes = [];
  final List<PageColorTheme> _darkCustomThemes = [];
  static const _favoriteFontsKey = 'editor.favoriteSystemFonts';
  final Map<PageFontRole, List<String>> _favoriteFonts = {
    for (final role in PageFontRole.values) role: [],
  };

  List<String> favoriteFonts(PageFontRole role) =>
      List.unmodifiable(_favoriteFonts[role]!);

  Future<void> toggleFavoriteFont(String font, PageFontRole role) async {
    if (!font.startsWith(SystemFonts.prefix)) return;
    final favorites = _favoriteFonts[role]!;
    if (!favorites.remove(font)) favorites.add(font);
    notifyListeners();
    final preferences = await _preferences;
    await preferences.setStringList(
      '$_favoriteFontsKey.${role.name}',
      favorites,
    );
  }

  double baseFontSize;
  double _letterSpacing = 0;
  double _wordSpacing = 0;
  double? _lineHeight;

  double get letterSpacing => _letterSpacing;
  double get wordSpacing => _wordSpacing;
  double? get lineHeight => _lineHeight;

  void updateLetterSpacing(double value) {
    if (value.isFinite) _update(() => _letterSpacing = value.clamp(-1, 5));
  }

  void updateWordSpacing(double value) {
    if (value.isFinite) _update(() => _wordSpacing = value.clamp(0, 12));
  }

  void updateLineHeight(double value) {
    if (value.isFinite) _update(() => _lineHeight = value.clamp(1, 2.5));
  }

  void resetAdvancedTypography() => _update(() {
    _letterSpacing = 0;
    _wordSpacing = 0;
    _lineHeight = null;
  });
  EditorAppearanceMode _appearanceMode = EditorAppearanceMode.auto;
  bool _showRuler = true;
  bool get showRuler => _showRuler;
  void updateRuler(bool value) => _update(() => _showRuler = value);
  PageWidth _pageWidth;

  EditorAppearanceMode get appearanceMode => _appearanceMode;
  PageWidth get pageWidth => _pageWidth;
  Brightness get effectiveBrightness =>
      _appearanceMode == EditorAppearanceMode.auto
      ? documentSettingsController.effectiveBrightness
      : _appearanceMode == EditorAppearanceMode.dark
      ? Brightness.dark
      : Brightness.light;

  bool get fillsViewport => _pageWidth == PageWidth.wide;

  double? get maxContentWidth => switch (_pageWidth) {
    PageWidth.normal => normalContentWidth,
    PageWidth.wide => wideContentWidth,
  };

  // Typical desktop document widths (roughly US-Letter proportions at 96dpi).
  static const double normalContentWidth = 840;
  static const double wideContentWidth = 1200;
  static const double _chromeWidth = 500; // navigation panel + page padding
  static const double recommendedWindowHeight = 960;

  double get recommendedWindowWidth =>
      (maxContentWidth ?? wideContentWidth) + _chromeWidth;

  _Palette get _activePalette =>
      effectiveBrightness == Brightness.dark ? _dark : _light;

  Color get titleColor => _activePalette.titleColor;
  Color get headingColor => _activePalette.headingColor;
  Color get subheadingColor => _activePalette.subheadingColor;
  Color get textColor => _activePalette.textColor;
  Color get styleColor => _activePalette.styleColor;
  bool get textureEnabled => _activePalette.textureEnabled;
  bool get borderEnabled => _activePalette.borderEnabled;
  PageBorderStyle get borderStyle => _activePalette.borderStyle;
  void setTextureEnabled(bool enabled) =>
      _update(() => _activePalette.textureEnabled = enabled);
  void setBorderEnabled(bool enabled) =>
      _update(() => _activePalette.borderEnabled = enabled);
  void updateBorder(PageBorderStyle value) => _update(() {
    _activePalette.borderStyle = value;
    _activePalette.borderEnabled = true;
  });
  PageTexture get texture => _activePalette.texture;
  String? get backgroundImage => _activePalette.backgroundImage;
  int get backgroundColorTransparency =>
      _activePalette.backgroundColorTransparency;
  void updateBackgroundColorTransparency(int percent, {bool persist = true}) {
    _activePalette.backgroundColorTransparency = percent.clamp(0, 100);
    notifyListeners();
    if (persist) _persist();
  }

  void setBackgroundImage(String path) => _update(() {
    _activePalette.backgroundImage = path;
    _activePalette.textureEnabled = true;
    _activePalette.texture = PageTexture.image;
  });
  void updateTexture(PageTexture value) => _update(() {
    _activePalette.textureEnabled = true;
    _activePalette.texture = value;
  });

  Color get pageBackgroundColor => _activePalette.pageBackgroundColor;
  String get bodyFont => _activePalette.bodyFont;
  String get headingsFont => _activePalette.headingsFont;
  String? get bodyFontFamily => _resolveFontFamily(bodyFont);
  String? get headingsFontFamily => _resolveFontFamily(headingsFont);
  List<PageColorTheme> get themes => [
    ...PageColorTheme.defaults(effectiveBrightness),
    ..._customThemes,
  ];
  List<PageColorTheme> get _customThemes =>
      effectiveBrightness == Brightness.dark
      ? _darkCustomThemes
      : _lightCustomThemes;

  void updateTitleColor(Color color) =>
      _update(() => _activePalette.titleColor = color);
  void updateHeadingColor(Color color) =>
      _update(() => _activePalette.headingColor = color);
  void updateSubheadingColor(Color color) =>
      _update(() => _activePalette.subheadingColor = color);
  void updateTextColor(Color color) =>
      _update(() => _activePalette.textColor = color);
  void updateStyleColor(Color color) =>
      _update(() => _activePalette.styleColor = color);
  void updatePageBackgroundColor(Color color) =>
      _update(() => _activePalette.pageBackgroundColor = color);
  void updateBodyFont(String font) =>
      _update(() => _activePalette.bodyFont = font);
  void updateHeadingsFont(String font) =>
      _update(() => _activePalette.headingsFont = font);
  void updateAppearanceMode(EditorAppearanceMode mode) =>
      _update(() => _appearanceMode = mode);
  void updatePageWidth(PageWidth width) => _update(() => _pageWidth = width);

  void applyTheme(PageColorTheme theme) => _update(() {
    _activePalette.textureEnabled = theme.textureEnabled;
    _activePalette.borderEnabled = theme.borderEnabled;
    _activePalette.borderStyle = theme.borderStyle;
    _activePalette.texture = theme.texture;
    if (theme.texture == PageTexture.image) {
      _activePalette.backgroundImage = theme.backgroundImage;
      _activePalette.backgroundColorTransparency =
          theme.backgroundColorTransparency;
    }
    _activePalette.pageBackgroundColor = theme.pageBackgroundColor;
    _activePalette.textColor = theme.textColor;
    _activePalette.headingColor = theme.headingColor;
    _activePalette.styleColor = theme.styleColor;
    _activePalette.bodyFont = theme.bodyFont;
    _activePalette.headingsFont = theme.headingsFont;
  });

  Future<void> addCurrentTheme(String name) async {
    final theme = PageColorTheme(
      name: name,
      textureEnabled: textureEnabled,
      borderEnabled: borderEnabled,
      borderStyle: borderStyle,
      texture: texture,
      backgroundColorTransparency: backgroundColorTransparency,
      backgroundImage: texture == PageTexture.image ? backgroundImage : null,
      pageBackgroundColor: pageBackgroundColor,
      textColor: textColor,
      headingColor: headingColor,
      styleColor: styleColor,
      bodyFont: bodyFont,
      headingsFont: headingsFont,
      isDefault: false,
    );
    _customThemes.add(theme);
    notifyListeners();
    await _persistThemes();
  }

  Future<void> deleteTheme(PageColorTheme theme) async {
    if (theme.isDefault || !_customThemes.remove(theme)) return;
    notifyListeners();
    await _persistThemes();
  }

  void increaseFontSize() => _update(() => baseFontSize += 2);
  void resetFontSize() => _update(() => baseFontSize = originalBaseFontSize);
  void decreaseFontSize() => _update(
    () => baseFontSize = baseFontSize > 2 ? baseFontSize - 2 : baseFontSize,
  );

  Future<void> load() async {
    final preferences = await _preferences;
    for (final role in PageFontRole.values) {
      final key = '$_favoriteFontsKey.${role.name}';
      final saved =
          preferences.getStringList(key) ??
          preferences.getStringList(_favoriteFontsKey) ??
          [];
      final favorites = _favoriteFonts[role]!
        ..clear()
        ..addAll(
          saved.where((font) => font.startsWith(SystemFonts.prefix)).toSet(),
        );
      // Persist migrated lists even when empty so legacy favorites cannot return.
      await preferences.setStringList(key, favorites);
    }
    final savedMode = preferences.getString(_appearanceModeKey);
    _appearanceMode = EditorAppearanceMode.values.firstWhere(
      (mode) => mode.name == savedMode,
      orElse: () => EditorAppearanceMode.auto,
    );
    _showRuler = preferences.getBool('editor.showRuler') ?? true;
    final savedWidth = preferences.getString(_pageWidthKey);
    _pageWidth = PageWidth.values.firstWhere(
      (width) => width.name == savedWidth,
      orElse: () => savedWidth == 'twoColumns' || isAndroidTablet
          ? PageWidth.wide
          : PageWidth.normal,
    );
    baseFontSize = preferences.getDouble(_baseFontSizeKey) ?? baseFontSize;
    final savedLetterSpacing = preferences.getDouble('editor.letterSpacing');
    final savedWordSpacing = preferences.getDouble('editor.wordSpacing');
    final savedLineHeight = preferences.getDouble('editor.lineHeight');
    _letterSpacing = savedLetterSpacing != null && savedLetterSpacing.isFinite
        ? savedLetterSpacing.clamp(-1, 5)
        : 0;
    _wordSpacing = savedWordSpacing != null && savedWordSpacing.isFinite
        ? savedWordSpacing.clamp(0, 12)
        : 0;
    _lineHeight = savedLineHeight != null && savedLineHeight.isFinite
        ? savedLineHeight.clamp(1, 2.5)
        : null;
    _light.load(preferences, '$_paletteKeyPrefix.light');
    _dark.load(preferences, '$_paletteKeyPrefix.dark');
    _loadThemes(preferences.getString(_lightThemesKey), _lightCustomThemes);
    _loadThemes(preferences.getString(_darkThemesKey), _darkCustomThemes);
    notifyListeners();
  }

  void _update(VoidCallback update) {
    update();
    notifyListeners();
    _persist();
  }

  Future<void> _persist() async {
    final preferences = await _preferences;
    await preferences.setString(_appearanceModeKey, _appearanceMode.name);
    await preferences.setBool('editor.showRuler', _showRuler);
    await preferences.setString(_pageWidthKey, _pageWidth.name);
    await preferences.setDouble(_baseFontSizeKey, baseFontSize);
    await preferences.setDouble('editor.letterSpacing', _letterSpacing);
    await preferences.setDouble('editor.wordSpacing', _wordSpacing);
    if (_lineHeight == null) {
      await preferences.remove('editor.lineHeight');
    } else {
      await preferences.setDouble('editor.lineHeight', _lineHeight!);
    }
    _light.save(preferences, '$_paletteKeyPrefix.light');
    _dark.save(preferences, '$_paletteKeyPrefix.dark');
  }

  void _loadThemes(String? stored, List<PageColorTheme> destination) {
    if (stored == null) return;
    try {
      final decoded = jsonDecode(stored) as List<dynamic>;
      destination
        ..clear()
        ..addAll(
          decoded.whereType<Map<String, dynamic>>().map(
            PageColorTheme.fromJson,
          ),
        );
    } on FormatException {
      destination.clear();
    } on TypeError {
      destination.clear();
    }
  }

  Future<void> _persistThemes() async {
    final preferences = await _preferences;
    await preferences.setString(
      _lightThemesKey,
      jsonEncode(_lightCustomThemes.map((theme) => theme.toJson()).toList()),
    );
    await preferences.setString(
      _darkThemesKey,
      jsonEncode(_darkCustomThemes.map((theme) => theme.toJson()).toList()),
    );
  }

  String? _resolveFontFamily(String font) => font == PageColorTheme.systemFont
      ? null
      : font.startsWith(SystemFonts.prefix)
      ? SystemFonts.label(font)
      : GoogleFonts.getFont(font).fontFamily;
}

class PageColorTheme {
  const PageColorTheme({
    required this.name,
    this.backgroundImage,
    this.backgroundColorTransparency = _defaultColorTransparency,
    this.textureEnabled = false,
    this.borderEnabled = false,
    this.borderStyle = PageBorderStyle.floral,
    this.texture = PageTexture.dots,
    required this.pageBackgroundColor,
    required this.textColor,
    required this.headingColor,
    required this.styleColor,
    required this.bodyFont,
    required this.headingsFont,
    required this.isDefault,
  });

  final String name;
  final int backgroundColorTransparency;
  final String? backgroundImage;
  final bool textureEnabled, borderEnabled;
  final PageBorderStyle borderStyle;
  final PageTexture texture;
  final Color pageBackgroundColor;
  final Color textColor;
  final Color headingColor;
  final Color styleColor;
  final String bodyFont;
  final String headingsFont;
  final bool isDefault;

  static const systemFont = 'System';
  static const bodyFontOptions = [
    systemFont,
    'Roboto',
    'Open Sans',
    'Lato',
    'Nunito',
    'Source Sans 3',
    'Lora',
  ];
  static const headingsFontOptions = [
    systemFont,
    'Montserrat',
    'Poppins',
    'Playfair Display',
    'Merriweather',
    'Oswald',
    'Raleway',
  ];

  factory PageColorTheme.fromJson(Map<String, dynamic> json) => PageColorTheme(
    backgroundColorTransparency:
        (json['colorTransparency'] as int? ?? _defaultColorTransparency).clamp(
          0,
          100,
        ),
    backgroundImage: json['backgroundImage'] as String?,
    textureEnabled:
        json['textureEnabled'] as bool? ??
        PageTexture.wasEnabled(json['texture']),
    borderEnabled:
        json['borderEnabled'] as bool? ?? (json['texture'] == 'floral'),
    borderStyle: PageBorderStyle.parse(json['borderStyle']),
    texture: PageTexture.parse(json['texture']),
    name: json['name'] as String,
    pageBackgroundColor: Color(json['pageBackground'] as int),
    textColor: Color(json['text'] as int),
    headingColor: Color(json['headings'] as int),
    styleColor: Color(json['style'] as int),
    bodyFont: json['bodyFont'] as String? ?? systemFont,
    headingsFont: json['headingsFont'] as String? ?? systemFont,
    isDefault: false,
  );

  Map<String, Object> toJson() => {
    'name': name,
    'colorTransparency': backgroundColorTransparency,
    'backgroundImage': ?backgroundImage,
    'textureEnabled': textureEnabled,
    'borderEnabled': borderEnabled,
    'borderStyle': borderStyle.name,
    'texture': texture.name,
    'pageBackground': pageBackgroundColor.toARGB32(),
    'text': textColor.toARGB32(),
    'headings': headingColor.toARGB32(),
    'style': styleColor.toARGB32(),
    'bodyFont': bodyFont,
    'headingsFont': headingsFont,
  };

  static List<PageColorTheme> defaults(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final background = dark ? const Color(0xFF121212) : Colors.white;
    final text = dark ? const Color(0xFFF5F5F5) : const Color(0xFF202124);
    return [
      PageColorTheme(
        name: 'Classic',
        pageBackgroundColor: background,
        textColor: text,
        headingColor: dark ? const Color(0xFF90CAF9) : const Color(0xFF174EA6),
        styleColor: dark ? const Color(0xFF80CBC4) : const Color(0xFF00897B),
        bodyFont: systemFont,
        headingsFont: systemFont,
        isDefault: true,
      ),
      PageColorTheme(
        name: 'Ocean',
        pageBackgroundColor: dark
            ? const Color(0xFF10212B)
            : const Color(0xFFEAF6FA),
        textColor: dark ? const Color(0xFFE3F2FD) : const Color(0xFF183642),
        headingColor: dark ? const Color(0xFF80DEEA) : const Color(0xFF007C91),
        styleColor: dark ? const Color(0xFF4DD0E1) : const Color(0xFF0097A7),
        bodyFont: systemFont,
        headingsFont: systemFont,
        isDefault: true,
      ),
      PageColorTheme(
        name: 'Forest',
        pageBackgroundColor: dark
            ? const Color(0xFF17231B)
            : const Color(0xFFF0F5EC),
        textColor: dark ? const Color(0xFFE8F5E9) : const Color(0xFF26352A),
        headingColor: dark ? const Color(0xFFA5D6A7) : const Color(0xFF2E6B3F),
        styleColor: dark ? const Color(0xFF81C784) : const Color(0xFF558B2F),
        bodyFont: systemFont,
        headingsFont: systemFont,
        isDefault: true,
      ),
    ];
  }
}

class _Palette {
  _Palette({
    required this.titleColor,
    required this.headingColor,
    required this.subheadingColor,
    required this.textColor,
    required this.styleColor,
    required this.pageBackgroundColor,
    required this.bodyFont,
    required this.headingsFont,
  });

  factory _Palette.light() => _Palette(
    titleColor: const Color(0xFF0E0000),
    headingColor: const Color(0xFF081CFE),
    subheadingColor: const Color(0xFF05E0B1),
    textColor: const Color(0xFF000800),
    styleColor: const Color(0xFF00897B),
    pageBackgroundColor: Colors.white,
    bodyFont: PageColorTheme.systemFont,
    headingsFont: PageColorTheme.systemFont,
  );

  factory _Palette.dark() => _Palette(
    titleColor: const Color(0xFFF5F5F5),
    headingColor: const Color(0xFF90CAF9),
    subheadingColor: const Color(0xFF80CBC4),
    textColor: const Color(0xFFF5F5F5),
    styleColor: const Color(0xFF80CBC4),
    pageBackgroundColor: const Color(0xFF121212),
    bodyFont: PageColorTheme.systemFont,
    headingsFont: PageColorTheme.systemFont,
  );

  Color titleColor;
  Color headingColor;
  Color subheadingColor;
  Color textColor;
  Color styleColor;
  int backgroundColorTransparency = _defaultColorTransparency;
  String? backgroundImage;
  bool textureEnabled = false, borderEnabled = false;
  PageBorderStyle borderStyle = PageBorderStyle.floral;
  PageTexture texture = PageTexture.dots;
  Color pageBackgroundColor;
  String bodyFont;
  String headingsFont;

  void load(SharedPreferences preferences, String prefix) {
    backgroundColorTransparency =
        (preferences.getInt('$prefix.colorTransparency') ??
                _defaultColorTransparency)
            .clamp(0, 100);
    backgroundImage = preferences.getString('$prefix.image');
    final savedTexture = preferences.getString('$prefix.texture');
    texture = PageTexture.parse(savedTexture);
    textureEnabled =
        preferences.getBool('$prefix.textureEnabled') ??
        PageTexture.wasEnabled(savedTexture);
    borderEnabled =
        preferences.getBool('$prefix.borderEnabled') ??
        (savedTexture == 'floral');
    borderStyle = PageBorderStyle.parse(
      preferences.getString('$prefix.borderStyle'),
    );
    titleColor = _readColor(preferences, '$prefix.title', titleColor);
    headingColor = _readColor(preferences, '$prefix.heading', headingColor);
    subheadingColor = _readColor(
      preferences,
      '$prefix.subheading',
      subheadingColor,
    );
    textColor = _readColor(preferences, '$prefix.text', textColor);
    styleColor = _readColor(preferences, '$prefix.style', styleColor);
    bodyFont = preferences.getString('$prefix.bodyFont') ?? bodyFont;
    headingsFont =
        preferences.getString('$prefix.headingsFont') ?? headingsFont;
    pageBackgroundColor = _readColor(
      preferences,
      '$prefix.pageBackground',
      pageBackgroundColor,
    );
  }

  void save(SharedPreferences preferences, String prefix) {
    if (backgroundImage != null) {
      preferences.setString('$prefix.image', backgroundImage!);
    }
    preferences.setInt(
      '$prefix.colorTransparency',
      backgroundColorTransparency,
    );
    preferences.setBool('$prefix.textureEnabled', textureEnabled);
    preferences.setBool('$prefix.borderEnabled', borderEnabled);
    preferences.setString('$prefix.borderStyle', borderStyle.name);
    preferences.setString('$prefix.texture', texture.name);
    preferences.setInt('$prefix.title', titleColor.toARGB32());
    preferences.setInt('$prefix.heading', headingColor.toARGB32());
    preferences.setInt('$prefix.subheading', subheadingColor.toARGB32());
    preferences.setInt('$prefix.text', textColor.toARGB32());
    preferences.setInt('$prefix.style', styleColor.toARGB32());
    preferences.setString('$prefix.bodyFont', bodyFont);
    preferences.setString('$prefix.headingsFont', headingsFont);
    preferences.setInt(
      '$prefix.pageBackground',
      pageBackgroundColor.toARGB32(),
    );
  }

  Color _readColor(SharedPreferences preferences, String key, Color fallback) {
    final value = preferences.getInt(key);
    return value == null ? fallback : Color(value);
  }
}
