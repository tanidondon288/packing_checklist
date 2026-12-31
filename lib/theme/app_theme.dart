import 'package:flutter/material.dart';

import '../models/item_category.dart';

/// アプリ全体で使う色。iPhone の純正アプリのような、白黒を基調にした配色。
abstract final class AppColors {
  /// 画面の背景（薄いグレー）。白いカードを引き立てる。
  static const background = Color(0xFFF2F2F7);

  /// カードの背景。
  static const card = Colors.white;

  /// 文字とチェックの色（ほぼ黒）。
  static const ink = Color(0xFF111111);

  /// 補足の文字や、チェック済みの持ち物の色。
  static const secondary = Color(0xFF8E8E93);

  /// 行の区切り線や、進み具合の円の下地。
  static const separator = Color(0xFFE5E5EA);

  /// 未チェックの丸の枠線。
  static const outline = Color(0xFFC7C7CC);

  /// すべてチェックしたときの色（緑）。
  static const complete = Color(0xFF1E9E4A);
}

/// 進み具合の円グラフの色の移り変わり。完了した割合（0〜1）と、その時点の色。
///
/// 始めは落ち着いた青で、進むにつれて青緑、緑へと変わり、ゴールに近づく感じを出す。
const List<(double, Color)> _progressColorStops = [
  (0.0, Color(0xFF4A78D9)), // 青
  (0.5, Color(0xFF1D9E8C)), // 青緑
  (1.0, Color(0xFF4CAF2E)), // 黄緑
];

/// 完了した割合 [ratio]（0〜1）に応じた、円グラフの色を返す。
Color progressColor(double ratio) {
  final value = ratio.clamp(0.0, 1.0);
  for (var i = 1; i < _progressColorStops.length; i++) {
    final (endAt, endColor) = _progressColorStops[i];
    if (value <= endAt) {
      final (startAt, startColor) = _progressColorStops[i - 1];
      final t = (value - startAt) / (endAt - startAt);
      return Color.lerp(startColor, endColor, t)!;
    }
  }
  return _progressColorStops.last.$2;
}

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

/// [category] のラベルの色を返す。決め方は [categoryColorKeyOf] を参照。
CategoryColors categoryColorsOf(
  ItemCategory category, {
  required List<ItemCategory> categories,
  required String defaultCategoryId,
}) {
  return categoryPalette[categoryColorKeyOf(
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

/// アプリ全体の見た目の設定。
ThemeData buildAppTheme() {
  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.ink,
        brightness: Brightness.light,
      ).copyWith(
        primary: AppColors.ink,
        onPrimary: Colors.white,
        surface: AppColors.background,
        onSurface: AppColors.ink,
        outline: AppColors.secondary,
        outlineVariant: AppColors.separator,
      );

  final base = ThemeData(colorScheme: colorScheme, useMaterial3: true);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    // 上のバーは背景と同じ色にして、境目を見せない。スクロールしても色を変えない。
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
    ),
    // チェックボックスは丸。チェックすると黒く塗りつぶす。
    checkboxTheme: CheckboxThemeData(
      shape: const CircleBorder(),
      side: const BorderSide(color: AppColors.outline, width: 1.5),
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.ink
            : Colors.transparent,
      ),
      checkColor: const WidgetStatePropertyAll(Colors.white),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.ink,
      foregroundColor: Colors.white,
      elevation: 2,
      shape: CircleBorder(),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.separator,
      thickness: 0.5,
      space: 0.5,
    ),
    // 行の高さを少し詰めて、1画面に多く表示する。
    listTileTheme: const ListTileThemeData(
      visualDensity: VisualDensity(vertical: -2),
      textColor: AppColors.ink,
      iconColor: AppColors.ink,
    ),
    drawerTheme: const DrawerThemeData(backgroundColor: AppColors.background),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
