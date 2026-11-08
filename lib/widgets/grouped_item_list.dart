import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../models/categorized_item.dart';
import '../models/item_category.dart';

/// 行を長押ししてから並び替えが始まるまでの時間。
///
/// Flutter 標準の長押し（0.5秒）より短くしている。短すぎると、ゆっくりタップしたときに
/// 名前の編集ではなく並び替えが始まるので、調整するときはこの値を変える。
const Duration longPressDragDelay = Duration(milliseconds: 200);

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

/// カテゴリの見出し。右側に件数などの補足を表示できる。
class CategoryHeader extends StatelessWidget {
  const CategoryHeader({super.key, required this.name, this.trailing});

  final String name;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: theme.textTheme.titleSmall?.copyWith(color: color),
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
        ],
      ),
    );
  }
}

/// 一覧の1行。カテゴリの見出しか、持ち物のどちらか。
sealed class _Row<T> {}

class _HeaderRow<T> extends _Row<T> {
  _HeaderRow(this.category);
  final ItemCategory category;
}

class _ItemRow<T> extends _Row<T> {
  _ItemRow(this.item);
  final T item;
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
    this.headerTrailing,
    this.reorderable = true,
  });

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

  /// 見出しと持ち物を、表示する順番に1列に並べる。
  List<_Row<T>> _buildRows() {
    final rows = <_Row<T>>[];
    for (final category in categories) {
      final itemsInCategory = items.where(
        (item) => item.categoryId == category.id,
      );
      if (itemsInCategory.isEmpty) continue;
      rows.add(_HeaderRow(category));
      rows.addAll(itemsInCategory.map(_ItemRow.new));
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

  @override
  Widget build(BuildContext context) {
    final rows = _buildRows();
    return ReorderableListView.builder(
      // 最後の行が＋ボタンに隠れないよう、下に余白を取る。
      padding: const EdgeInsets.only(bottom: 88),
      // 並び替えは持ち物の行の長押しで行う（下で設定する）。標準のつまみは出さない。
      buildDefaultDragHandles: false,
      itemCount: rows.length,
      itemBuilder: (context, index) {
        return switch (rows[index]) {
          _HeaderRow<T>(:final category) => CategoryHeader(
            key: ValueKey('header-${category.id}'),
            name: category.name,
            trailing: headerTrailing?.call(category),
          ),
          _ItemRow<T>(:final item) =>
            reorderable
                ? QuickLongPressDragListener(
                    key: ValueKey(item.id),
                    index: index,
                    child: itemBuilder(context, item),
                  )
                : KeyedSubtree(
                    key: ValueKey(item.id),
                    child: itemBuilder(context, item),
                  ),
        };
      },
      onReorder: (oldIndex, newIndex) =>
          _handleReorder(rows, oldIndex, newIndex),
    );
  }
}
