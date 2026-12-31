import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../models/categorized_item.dart';
import '../models/item_category.dart';
import '../theme/app_design.dart';
import '../theme/app_theme.dart';
import '../theme/category_colors.dart';
import 'swipe_action_row.dart';

/// 行を長押ししてから並び替えが始まるまでの時間。
///
/// 短すぎると、画面をスクロールしようとして指を置いただけで並び替えが始まってしまう。
/// 以前は 0.2秒だったが、意図しない並び替えが起きたため 0.5秒（iPhone の長押しと同じくらい）にした。
/// 調整するときはこの値を変える。
const Duration longPressDragDelay = Duration(milliseconds: 500);

/// [longPressDragDelay] だけ押し続けると、ドラッグで並び替えを始める部品。
///
/// ReorderableListView の行をこれで包むと、その行を長押しで動かせる。
/// 短いタップは行の中の部品（チェックボックスや名前の編集）に届く。
class QuickLongPressDragListener extends ReorderableDragStartListener {
  const QuickLongPressDragListener({
    super.key,
    required super.child,
    required super.index,
  });

  @override
  MultiDragGestureRecognizer createRecognizer() {
    return DelayedMultiDragGestureRecognizer(
      delay: longPressDragDelay,
      debugOwner: this,
    );
  }
}

/// カテゴリ名を、色の付いた角丸のラベルで表示する。
class CategoryLabel extends StatelessWidget {
  const CategoryLabel({super.key, required this.name, required this.colors});

  final String name;
  final CategoryColors colors;

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    // すべてのラベルを囲むデザインと、背景に溶け込む色のときに、線を付ける。
    final border = design.framedLabels ? design.frame : colors.outline;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(design.labelRadius),
        border: border == null
            ? null
            : Border.all(color: border, width: design.framedLabels ? 1.5 : 1),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Text(
          name,
          style: TextStyle(
            color: colors.foreground,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// カテゴリの見出し。左に色付きのラベル、右に件数などの補足を表示する。
class CategoryHeader extends StatelessWidget {
  const CategoryHeader({
    super.key,
    required this.name,
    required this.colors,
    this.trailing,
  });

  final String name;
  final CategoryColors colors;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
      child: Row(
        children: [
          // ラベルが長いときは、補足の手前で折り返す。
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: CategoryLabel(name: name, colors: colors),
            ),
          ),
          const SizedBox(width: 8),
          if (trailing != null)
            Text(
              trailing!,
              style: TextStyle(
                color: AppDesign.of(context).secondary,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }
}

/// カードの一部として、1行を表示する。並べ方はデザインの [RowStyle] で変わる。
///
/// 以下は [RowStyle.grouped] の場合。
/// 縦に並んだ行のうち、[isFirst] の行は上の角を、[isLast] の行は下の角を丸める。
/// 最後の行以外は、下に区切り線を引く。続けて並べると1枚のカードに見える。
class CardSegment extends StatelessWidget {
  const CardSegment({
    super.key,
    required this.child,
    required this.isFirst,
    required this.isLast,
    this.dividerIndent = 56,
  });

  final Widget child;
  final bool isFirst;
  final bool isLast;

  /// 区切り線の左の余白。チェックボックスの下には線を引かない。
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    final isGrouped = design.rowStyle == RowStyle.grouped;
    final roundTop = isFirst || !isGrouped;
    final roundBottom = isLast || !isGrouped;
    final hasDivider = switch (design.rowStyle) {
      RowStyle.grouped => !isLast,
      RowStyle.separate => false,
      RowStyle.ruled => true,
    };
    BorderRadius corners(double radius) => BorderRadius.vertical(
      top: roundTop ? Radius.circular(radius) : Radius.zero,
      bottom: roundBottom ? Radius.circular(radius) : Radius.zero,
    );

    // Material で包むと、行をタップしたときの波紋がカードの中に表示される。
    Widget row = Material(
      color: design.card,
      clipBehavior: Clip.antiAlias,
      borderRadius: corners(
        design.frame == null
            ? design.cardRadius
            : math.max(0, design.cardRadius - design.frameWidth),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          child,
          if (hasDivider)
            design.dashedSeparator
                ? const _DashedDivider()
                : Divider(
                    indent: design.rowStyle == RowStyle.ruled
                        ? 0
                        : dividerIndent,
                    thickness: design.rowStyle == RowStyle.ruled ? 1 : null,
                    height: design.rowStyle == RowStyle.ruled ? 1 : null,
                  ),
        ],
      ),
    );

    final frame = design.frame;
    if (frame != null) {
      // 線の色の上に、線の太さだけ小さいカードを重ねて、囲み線に見せる。
      row = DecoratedBox(
        decoration: BoxDecoration(
          color: frame,
          borderRadius: corners(design.cardRadius),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            design.frameWidth,
            roundTop ? design.frameWidth : 0,
            design.frameWidth,
            roundBottom ? design.frameWidth : 0,
          ),
          child: row,
        ),
      );
    }

    final stripe = design.stripe;
    if (stripe != null) {
      row = CustomPaint(
        foregroundPainter: _StripePainter(stripe, joinsAbove: !roundTop),
        child: row,
      );
      // 角の丸いカードから、線がはみ出さないようにする。
      row = ClipRRect(
        clipper: _CardClipper(corners(design.cardRadius)),
        child: row,
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        design.rowStyle == RowStyle.separate ? 6 : 0,
      ),
      child: row,
    );
  }
}

/// カードの左の線。[joinsAbove] なら上の行に少し重ねて描き、境目で途切れて見えるのを防ぐ。
class _StripePainter extends CustomPainter {
  const _StripePainter(this.color, {required this.joinsAbove});

  final Color color;
  final bool joinsAbove;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTRB(0, joinsAbove ? -1 : 0, 5, size.height),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_StripePainter oldDelegate) =>
      color != oldDelegate.color || joinsAbove != oldDelegate.joinsAbove;
}

/// カードの丸い角だけを切り取る。
///
/// 次の行とつながる側は少し外まで残し、行の境目で線が途切れて見えるのを防ぐ。
class _CardClipper extends CustomClipper<RRect> {
  const _CardClipper(this.corners);

  final BorderRadius corners;

  @override
  RRect getClip(Size size) => corners.toRRect(
    Rect.fromLTRB(
      0,
      corners.topLeft == Radius.zero ? -1 : 0,
      size.width,
      size.height + (corners.bottomLeft == Radius.zero ? 1 : 0),
    ),
  );

  @override
  bool shouldReclip(_CardClipper oldClipper) => corners != oldClipper.corners;
}

/// 点線の区切り線。
class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, 1.5),
      painter: _DashPainter(AppDesign.of(context).separator),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 5, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => oldDelegate.color != color;
}

/// 並び替えで持ち上げた行の見た目。影を付けて、浮いているように見せる。
Widget liftedRowDecorator(
  Widget child,
  int index,
  Animation<double> animation,
) {
  return AnimatedBuilder(
    animation: animation,
    builder: (context, child) => Material(
      color: Colors.transparent,
      elevation: 6 * Curves.easeOut.transform(animation.value),
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(AppDesign.of(context).cardRadius),
      child: child,
    ),
    child: child,
  );
}

/// 一覧の1行。カテゴリの見出しか、持ち物のどちらか。
sealed class _Row<T> {}

class _HeaderRow<T> extends _Row<T> {
  _HeaderRow(this.category);
  final ItemCategory category;
}

class _ItemRow<T> extends _Row<T> {
  _ItemRow(this.item, {required this.isFirst, required this.isLast});
  final T item;

  /// カテゴリの中で最初の行、最後の行なら true。カードの角を丸めるのに使う。
  final bool isFirst;
  final bool isLast;
}

/// 持ち物の移動先。[GroupedItemList.onMove] に渡す。
///
/// 落とした位置のカテゴリが [categoryId]、すぐ上の持ち物が [after]、
/// すぐ下の持ち物が [before]（同じカテゴリの中にないときは null）。
typedef ItemMove<T> = ({String categoryId, T? after, T? before});

/// 持ち物をカテゴリごとに見出しを付けて並べ、行の長押しで並び替えられる一覧。
///
/// 見出しも同じ一覧に入っているので、別のカテゴリの見出しの下に落とすと、
/// そのカテゴリへ移せる。チェックリストとテンプレート編集の両方で使う。
/// 持ち物がないカテゴリは見出しごと表示しない。
class GroupedItemList<T extends CategorizedItem> extends StatelessWidget {
  const GroupedItemList({
    super.key,
    required this.categories,
    required this.items,
    required this.itemBuilder,
    required this.onMove,
    required this.defaultCategoryId,
    this.headerTrailing,
    this.reorderable = true,
    this.swipeActions,
  });

  /// 初期カテゴリ（「未分類」）のID。このカテゴリのラベルはグレーにする。
  final String defaultCategoryId;

  /// false のときは長押しで動かせない（選択モード中など）。
  final bool reorderable;

  final List<ItemCategory> categories;

  /// 表示する持ち物。
  final List<T> items;

  /// 持ち物1行を作る。
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// 持ち物を長押しで動かしたときに呼ばれる。
  final void Function(T item, ItemMove<T> to) onMove;

  /// 見出しの右側に出す補足。
  final String? Function(ItemCategory category)? headerTrailing;

  /// 持ち物の行を左にスワイプしたときに出すボタン。null のときはスワイプできない。
  ///
  /// [reorderable] が false のとき（選択モード中など）もスワイプできない。
  final List<SwipeAction> Function(T item)? swipeActions;

  /// 見出しと持ち物を、表示する順番に1列に並べる。
  List<_Row<T>> _buildRows() {
    final rows = <_Row<T>>[];
    for (final category in categories) {
      final itemsInCategory = items
          .where((item) => item.categoryId == category.id)
          .toList();
      if (itemsInCategory.isEmpty) continue;
      rows.add(_HeaderRow(category));
      for (var i = 0; i < itemsInCategory.length; i++) {
        rows.add(
          _ItemRow(
            itemsInCategory[i],
            isFirst: i == 0,
            isLast: i == itemsInCategory.length - 1,
          ),
        );
      }
    }
    return rows;
  }

  /// 並び替えの結果から、動かした持ち物の移動先を求めて [onMove] を呼ぶ。
  void _handleReorder(List<_Row<T>> rows, int oldIndex, int newIndex) {
    final moved = rows[oldIndex];
    if (moved is! _ItemRow<T>) return; // 見出しは動かさない。

    // onReorder の newIndex は、動かす前の並びで数えた挿入位置。
    if (newIndex > oldIndex) newIndex -= 1;
    final reordered = List.of(rows)
      ..removeAt(oldIndex)
      ..insert(newIndex, moved);

    // 落とした位置より上で最も近い見出しが、移動先のカテゴリ。
    String? categoryId;
    for (var i = newIndex - 1; i >= 0; i--) {
      final row = reordered[i];
      if (row is _HeaderRow<T>) {
        categoryId = row.category.id;
        break;
      }
    }

    if (categoryId == null) {
      // 先頭の見出しより上に落としたときは、先頭のカテゴリの一番上へ。
      final firstHeader = reordered.whereType<_HeaderRow<T>>().first;
      final firstItem = reordered
          .skipWhile((row) => row != firstHeader)
          .skip(1)
          .whereType<_ItemRow<T>>()
          .where((row) => row != moved)
          .firstOrNull;
      onMove(moved.item, (
        categoryId: firstHeader.category.id,
        after: null,
        before: firstItem?.item,
      ));
      return;
    }

    T? itemAt(int index) {
      if (index < 0 || index >= reordered.length) return null;
      final row = reordered[index];
      return row is _ItemRow<T> ? row.item : null;
    }

    onMove(moved.item, (
      categoryId: categoryId,
      after: itemAt(newIndex - 1),
      before: itemAt(newIndex + 1),
    ));
  }

  Widget _buildItem(
    BuildContext context,
    int index,
    T item,
    bool isFirst,
    bool isLast,
  ) {
    final card = CardSegment(
      isFirst: isFirst,
      isLast: isLast,
      child: swipeActions == null
          ? itemBuilder(context, item)
          : SwipeActionRow(
              enabled: reorderable,
              actions: swipeActions!(item),
              child: itemBuilder(context, item),
            ),
    );
    return reorderable
        ? QuickLongPressDragListener(
            key: ValueKey(item.id),
            index: index,
            child: card,
          )
        : KeyedSubtree(key: ValueKey(item.id), child: card);
  }

  @override
  Widget build(BuildContext context) {
    final rows = _buildRows();
    return ReorderableListView.builder(
      // 最後の行が＋ボタンに隠れないよう、下に余白を取る。
      padding: const EdgeInsets.only(bottom: 88),
      // 並び替えは持ち物の行の長押しで行う（下で設定する）。標準のつまみは出さない。
      buildDefaultDragHandles: false,
      proxyDecorator: liftedRowDecorator,
      itemCount: rows.length,
      itemBuilder: (context, index) {
        return switch (rows[index]) {
          _HeaderRow<T>(:final category) => CategoryHeader(
            key: ValueKey('header-${category.id}'),
            name: category.name,
            colors: categoryColorsOf(
              category,
              design: AppDesign.of(context),
              categories: categories,
              defaultCategoryId: defaultCategoryId,
            ),
            trailing: headerTrailing?.call(category),
          ),
          _ItemRow<T>(:final item, :final isFirst, :final isLast) => _buildItem(
            context,
            index,
            item,
            isFirst,
            isLast,
          ),
        };
      },
      onReorder: (oldIndex, newIndex) =>
          _handleReorder(rows, oldIndex, newIndex),
    );
  }
}
