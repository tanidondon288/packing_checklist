import 'package:flutter/material.dart';

import '../models/app_design_id.dart';
import '../models/item_category.dart';
import 'app_design.dart';

/// カテゴリのラベルの色。背景 [background] と文字 [foreground] の組み合わせ。
typedef CategoryColors = ({Color background, Color foreground});

/// カテゴリに選べる色。キー（'coral' など）をカテゴリに保存する。
///
/// 並びは選択画面に表示する順で、似た色が近くなるようにしている。
/// 色を選んでいないカテゴリには、[_autoColorKeys] の色を自動で割り当てる。
const Map<String, CategoryColors> categoryPalette = {
  'red': (background: Color(0xFFFCEBEB), foreground: Color(0xFFA32D2D)),
  'coral': (background: Color(0xFFFAECE7), foreground: Color(0xFF993C1D)),
  'amber': (background: Color(0xFFFAEEDA), foreground: Color(0xFF854F0B)),
  'yellow': (background: Color(0xFFFFF6B8), foreground: Color(0xFF6B5900)),
  'brown': (background: Color(0xFFEADCD0), foreground: Color(0xFF5E3A1E)),
  'green': (background: Color(0xFFEAF3DE), foreground: Color(0xFF3B6D11)),
  'teal': (background: Color(0xFFE1F5EE), foreground: Color(0xFF0F6E56)),
  'cyan': (background: Color(0xFFD5F3FA), foreground: Color(0xFF0B6A80)),
  'blue': (background: Color(0xFFE6F1FB), foreground: Color(0xFF185FA5)),
  'navy': (background: Color(0xFFD6DEF2), foreground: Color(0xFF1F3266)),
  'purple': (background: Color(0xFFEEEDFE), foreground: Color(0xFF534AB7)),
  'violet': (background: Color(0xFFF7E0FA), foreground: Color(0xFF8E2A9E)),
  'pink': (background: Color(0xFFFBEAF0), foreground: Color(0xFF993556)),
  'gray': (background: Color(0xFFE9E9EE), foreground: Color(0xFF5F5E5A)),
  'black': (background: Color(0xFFD0D0D6), foreground: Color(0xFF2B2B30)),
  // ここから下は、背景をはっきりさせた濃いめの色。
  'deepRed': (background: Color(0xFFF5A3A3), foreground: Color(0xFF6E1414)),
  'deepOrange': (background: Color(0xFFFFB68A), foreground: Color(0xFF6B2A00)),
  'deepYellow': (background: Color(0xFFFFD95A), foreground: Color(0xFF5C4300)),
  'deepLime': (background: Color(0xFFC8E06A), foreground: Color(0xFF3F4F00)),
  'deepGreen': (background: Color(0xFF8FD19A), foreground: Color(0xFF0F4A1E)),
  'deepTeal': (background: Color(0xFF7FD3C6), foreground: Color(0xFF00463D)),
  'deepBlue': (background: Color(0xFF8FC1F5), foreground: Color(0xFF0B3A6B)),
  'deepIndigo': (background: Color(0xFFA9B0F5), foreground: Color(0xFF262B7A)),
  'deepPurple': (background: Color(0xFFD3A3EE), foreground: Color(0xFF4D1470)),
  'deepPink': (background: Color(0xFFF79CC4), foreground: Color(0xFF6E0F41)),
};

/// 暗いデザインで使う、カテゴリの色。ここにない濃いめの色は、明るいデザインと同じ色を使う。
const Map<String, CategoryColors> _darkCategoryPalette = {
  'red': (background: Color(0xFF54242A), foreground: Color(0xFFFFB3B3)),
  'coral': (background: Color(0xFF4A2A20), foreground: Color(0xFFFFB59C)),
  'amber': (background: Color(0xFF4A3413), foreground: Color(0xFFFFCB80)),
  'yellow': (background: Color(0xFF454010), foreground: Color(0xFFF5E663)),
  'brown': (background: Color(0xFF3D2E25), foreground: Color(0xFFD9B79C)),
  'green': (background: Color(0xFF2B4019), foreground: Color(0xFFB5DE8A)),
  'teal': (background: Color(0xFF14443A), foreground: Color(0xFF86E0C6)),
  'cyan': (background: Color(0xFF0F4552), foreground: Color(0xFF86E3F7)),
  'blue': (background: Color(0xFF1D3A56), foreground: Color(0xFF9CD0FF)),
  'navy': (background: Color(0xFF232E5C), foreground: Color(0xFFA9B8F5)),
  'purple': (background: Color(0xFF37306B), foreground: Color(0xFFC5BEFF)),
  'violet': (background: Color(0xFF4D2257), foreground: Color(0xFFF0A8FC)),
  'pink': (background: Color(0xFF52253A), foreground: Color(0xFFFFAFCB)),
  'gray': (background: Color(0xFF39414D), foreground: Color(0xFFC9D0DB)),
  'black': (background: Color(0xFF0A0C10), foreground: Color(0xFFA9B1BD)),
};

final Map<String, CategoryColors> _paletteForDark = {
  ...categoryPalette,
  ..._darkCategoryPalette,
};

/// 背景がクリーム色のデザインで使う、カテゴリの色。淡い色が背景に溶け込まないよう、少し濃くする。
final Map<String, CategoryColors> _paletteForCream = {
  for (final MapEntry(:key, value: colors) in categoryPalette.entries)
    key: _darkCategoryPalette.containsKey(key)
        ? (
            background: Color.lerp(colors.background, colors.foreground, 0.12)!,
            foreground: colors.foreground,
          )
        : colors,
};

/// [design] で使うカテゴリの色。キーと並び順は [categoryPalette] と同じ。
Map<String, CategoryColors> categoryPaletteOf(AppDesign design) {
  if (design.isDark) return _paletteForDark;
  return design.strongLabels ? _paletteForCream : categoryPalette;
}

/// 色を選んでいないカテゴリに、並び順で割り当てる色。
const List<String> _autoColorKeys = [
  'coral',
  'blue',
  'teal',
  'purple',
  'amber',
  'pink',
  'green',
];

/// [category] のラベルの色のキーを返す。
///
/// 色を選んであればその色。選んでいなければ、初期カテゴリ（[defaultCategoryId]）は
/// グレー、それ以外は並び順に [_autoColorKeys] の色にする。
String categoryColorKeyOf(
  ItemCategory category, {
  required List<ItemCategory> categories,
  required String defaultCategoryId,
}) {
  final chosen = category.colorKey;
  if (chosen != null && categoryPalette.containsKey(chosen)) return chosen;
  if (category.id == defaultCategoryId) return 'gray';
  final index = categories
      .where((c) => c.id != defaultCategoryId)
      .toList()
      .indexOf(category);
  if (index < 0) return 'gray';
  return _autoColorKeys[index % _autoColorKeys.length];
}

/// [design] での [category] のラベルの色を返す。決め方は [categoryColorKeyOf] を参照。
CategoryColors categoryColorsOf(
  ItemCategory category, {
  required AppDesign design,
  required List<ItemCategory> categories,
  required String defaultCategoryId,
}) {
  return categoryPaletteOf(design)[categoryColorKeyOf(
    category,
    categories: categories,
    defaultCategoryId: defaultCategoryId,
  )]!;
}

/// 新しいカテゴリに最初に選んでおく色。まだ使われていない色を優先する。
///
/// [_autoColorKeys] を使い切ったら、グレー以外の残りの色から選ぶ。
String suggestedColorKey({
  required List<ItemCategory> categories,
  required String defaultCategoryId,
}) {
  final used = {
    for (final category in categories)
      categoryColorKeyOf(
        category,
        categories: categories,
        defaultCategoryId: defaultCategoryId,
      ),
  };
  final candidates = [
    ..._autoColorKeys,
    ...categoryPalette.keys.where((key) => key != 'gray'),
  ];
  return candidates.firstWhere(
    (key) => !used.contains(key),
    orElse: () => _autoColorKeys.first,
  );
}

final Map<AppDesignId, ThemeData> _themes = {};

/// [id] のデザインの、アプリ全体の見た目の設定。一度作ったものは使い回す。
ThemeData appThemeOf(AppDesignId id) =>
    _themes.putIfAbsent(id, () => _buildTheme(AppDesign.byId(id)));

ThemeData _buildTheme(AppDesign design) {
  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: design.primary,
        brightness: design.isDark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: design.primary,
        onPrimary: design.onPrimary,
        surface: design.background,
        onSurface: design.ink,
        outline: design.secondary,
        outlineVariant: design.separator,
      );

  final base = ThemeData(colorScheme: colorScheme, useMaterial3: true);
  final marginLine = design.marginLine;
  final frame = design.frame;
  final frameSide = frame == null
      ? BorderSide.none
      : BorderSide(color: frame, width: AppDesign.frameWidth);
  final buttonRadius = design.buttonRadius;
  final buttonShape = buttonRadius == null
      ? null
      : RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
        );

  return base.copyWith(
    extensions: [design],
    scaffoldBackgroundColor: design.background,
    // 上のバーは背景と同じ色にして、境目を見せない。スクロールしても色を変えない。
    appBarTheme: AppBarTheme(
      backgroundColor: design.background,
      foregroundColor: design.ink,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      shape: marginLine == null ? null : MarginLineBorder(marginLine),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: design.checkboxShape,
      side: WidgetStateBorderSide.resolveWith((states) {
        if (!states.contains(WidgetState.selected)) {
          return BorderSide(color: design.outline, width: 1.5);
        }
        final color = design.checkedOutline;
        // null を返すと、チェックしたときは枠線なし（標準の見た目）になる。
        return color == null ? null : BorderSide(color: color, width: 1.5);
      }),
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? design.checkFill
            : Colors.transparent,
      ),
      checkColor: WidgetStatePropertyAll(design.checkMark),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: design.fab,
      foregroundColor: design.onFab,
      elevation: 2,
      shape: design.fabShape,
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(shape: buttonShape),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: buttonShape),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: buttonShape),
    ),
    dividerTheme: DividerThemeData(
      color: design.separator,
      thickness: 0.5,
      space: 0.5,
    ),
    // 行の高さを少し詰めて、1画面に多く表示する。
    listTileTheme: ListTileThemeData(
      visualDensity: const VisualDensity(vertical: -2),
      textColor: design.ink,
      iconColor: design.ink,
    ),
    drawerTheme: DrawerThemeData(backgroundColor: design.background),
    dialogTheme: DialogThemeData(
      backgroundColor: design.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(design.dialogRadius),
        side: frameSide,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: design.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(design.menuRadius),
        side: frameSide,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
