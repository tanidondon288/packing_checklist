import 'package:flutter/material.dart';

import '../models/categorized_item.dart';
import '../models/item_category.dart';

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

/// 持ち物をカテゴリごとに見出しを付けて並べ、カテゴリの中でドラッグして並び替えられる一覧。
///
/// チェックリストとテンプレート編集の両方で使う。持ち物がないカテゴリは見出しごと表示しない。
class GroupedItemList<T extends CategorizedItem> extends StatelessWidget {
  const GroupedItemList({
    super.key,
    required this.categories,
    required this.items,
    required this.itemBuilder,
    required this.onReorder,
    this.headerTrailing,
  });

  final List<ItemCategory> categories;

  /// 表示する持ち物。
  final List<T> items;

  /// 持ち物1行を作る。[dragHandle] を行の中に置くと、そこをドラッグして並び替えられる。
  final Widget Function(BuildContext context, T item, Widget dragHandle)
  itemBuilder;

  /// カテゴリの中で並び替えたときに呼ばれる。[itemsInCategory] は表示中の並び。
  final void Function(List<T> itemsInCategory, int oldIndex, int newIndex)
  onReorder;

  /// 見出しの右側に出す補足。
  final String? Function(ItemCategory category)? headerTrailing;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (final category in categories) {
      final itemsInCategory = items
          .where((item) => item.categoryId == category.id)
          .toList();
      if (itemsInCategory.isEmpty) continue;

      children.add(
        CategoryHeader(
          key: ValueKey('header-${category.id}'),
          name: category.name,
          trailing: headerTrailing?.call(category),
        ),
      );
      children.add(
        ReorderableListView.builder(
          key: ValueKey('list-${category.id}'),
          // 外側の一覧の中に入れるので、自分ではスクロールせず中身の高さに合わせる。
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          // 長押しではなく、つまみ（≡）をドラッグしたときだけ動かす。
          buildDefaultDragHandles: false,
          itemCount: itemsInCategory.length,
          itemBuilder: (context, index) {
            final item = itemsInCategory[index];
            return KeyedSubtree(
              key: ValueKey(item.id),
              child: itemBuilder(
                context,
                item,
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.drag_handle, semanticLabel: '並び替え'),
                  ),
                ),
              ),
            );
          },
          onReorder: (oldIndex, newIndex) =>
              onReorder(itemsInCategory, oldIndex, newIndex),
        ),
      );
    }

    return ListView(
      // 最後の行が＋ボタンに隠れないよう、下に余白を取る。
      padding: const EdgeInsets.only(bottom: 88),
      children: children,
    );
  }
}
