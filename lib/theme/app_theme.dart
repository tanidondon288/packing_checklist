import 'package:flutter/material.dart';

import '../models/app_design_id.dart';
import '../models/app_shape_id.dart';
import '../models/item_category.dart';
import 'app_design.dart';
import 'category_colors.dart';

/// 色を選んでいないカテゴリに、並び順で割り当てる色。
const List<String> _autoColorKeys = [
  'coral',
  'blue',
  'cyan',
  'vividPurple',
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
  final chosen = currentCategoryColorKey(category.colorKey);
  if (chosen != null) return chosen;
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
/// [_autoColorKeys] を使い切ったら、残りの色から選ぶ。モノトーンと
/// 茶系は後回しにし、「未分類」のグレーは勧めない。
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
  bool isPlain(String key) => switch (categoryColorTable[key]!.group) {
    CategoryColorGroup.mono || CategoryColorGroup.brown => true,
    _ => false,
  };
  final candidates = [
    ..._autoColorKeys,
    ...categoryColorTable.keys.where((key) => !isPlain(key)),
    ...categoryColorTable.keys.where((key) => isPlain(key) && key != 'gray'),
  ];
  return candidates.firstWhere(
    (key) => !used.contains(key),
    orElse: () => _autoColorKeys.first,
  );
}

final Map<(AppDesignId, AppShapeId), ThemeData> _themes = {};

/// [id] のデザインを [shape] の形にした、アプリ全体の見た目の設定。一度作ったものは使い回す。
ThemeData appThemeOf(AppDesignId id, [AppShapeId shape = AppShapeId.auto]) =>
    _themes.putIfAbsent((
      id,
      shape,
    ), () => _buildTheme(AppDesign.byId(id, shape)));

ThemeData _buildTheme(AppDesign design) {
  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: design.primary,
        brightness: design.isDark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: design.primary,
        onPrimary: design.onPrimary,
        surface: design.background,
        // ダイアログやメニューなど、カードの色の上に出る文字の色。
        onSurface: design.cardInk,
        outline: design.cardSecondary,
        outlineVariant: design.separator,
      );

  final base = ThemeData(colorScheme: colorScheme, useMaterial3: true);
  final marginLine = design.marginLine;
  final frame = design.frame;
  final frameSide = frame == null
      ? BorderSide.none
      : BorderSide(color: frame, width: design.frameWidth);
  final chipRadius = design.chipRadius;
  final buttonRadius = design.buttonRadius;
  final buttonShape = buttonRadius == null
      ? null
      : RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
        );

  // 背景とカードで文字の色が違うデザインでは、背景に置いたボタンもカードの色で塗る。
  final buttonBackground = design.hasContrastingCard ? design.card : null;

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
      style: OutlinedButton.styleFrom(
        shape: buttonShape,
        backgroundColor: buttonBackground,
        disabledBackgroundColor: buttonBackground,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: buttonShape,
        disabledBackgroundColor: buttonBackground,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: buttonShape),
    ),
    chipTheme: chipRadius == null
        ? null
        : ChipThemeData(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(chipRadius),
            ),
          ),
    dividerTheme: DividerThemeData(
      color: design.separator,
      thickness: 0.5,
      space: 0.5,
    ),
    // 行の高さを少し詰めて、1画面に多く表示する。
    listTileTheme: ListTileThemeData(
      visualDensity: const VisualDensity(vertical: -2),
      textColor: design.cardInk,
      iconColor: design.cardInk,
    ),
    drawerTheme: DrawerThemeData(
      // 形を選んだときは、メニューの右の角も合わせる。
      shape: chipRadius == null
          ? null
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.horizontal(
                right: Radius.circular(design.dialogRadius),
              ),
            ),
      backgroundColor: design.hasContrastingCard
          ? design.card
          : design.background,
    ),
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
