import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/item_category.dart';
import '../widgets/name_dialog.dart';

/// カテゴリの追加、名前変更、削除、並び替えをする画面。
///
/// ここでの並び順が、チェックリストとテンプレートの見出しの順番になる。
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key, required this.store});

  final AppStore store;

  /// 同じ名前のカテゴリがあればエラーメッセージを返す。
  String? Function(String) _nameValidator({ItemCategory? except}) {
    return (name) => store.isCategoryNameTaken(name, except: except)
        ? '同じ名前のカテゴリがあります'
        : null;
  }

  Future<void> _addCategory(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => NameDialog(
        title: 'カテゴリを追加',
        confirmLabel: '追加',
        label: 'カテゴリ名',
        validate: _nameValidator(),
      ),
    );
    if (name == null) return;

    store.addCategory(name);
  }

  Future<void> _renameCategory(
    BuildContext context,
    ItemCategory category,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => NameDialog(
        title: 'カテゴリの名前を変更',
        confirmLabel: '保存',
        label: 'カテゴリ名',
        initialName: category.name,
        validate: _nameValidator(except: category),
      ),
    );
    if (name == null) return;

    store.renameCategory(category, name);
  }

  Future<void> _deleteCategory(
    BuildContext context,
    ItemCategory category,
  ) async {
    final count = store.countItemsInCategory(category);
    final defaultName = store.categories
        .firstWhere((c) => c.id == store.defaultCategoryId)
        .name;
    final confirmed = await confirmAction(
      context,
      title: 'カテゴリの削除',
      message: count == 0
          ? '「${category.name}」を削除します。'
          : '「${category.name}」を削除します。'
                'このカテゴリの持ち物 $count 個（チェックリストとテンプレートの合計）は'
                '「$defaultName」に移ります。',
      confirmLabel: '削除する',
    );
    if (!confirmed) return;

    store.deleteCategory(category);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final categories = store.categories;
        return Scaffold(
          appBar: AppBar(
            title: const Text('カテゴリの編集'),
            backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          ),
          body: ReorderableListView.builder(
            // 最後の行が＋ボタンに隠れないよう、下に余白を取る。
            padding: const EdgeInsets.only(bottom: 88),
            buildDefaultDragHandles: false,
            header: const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text('≡ をドラッグすると並び順を変えられます。この順番で見出しが並びます。'),
            ),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              final isDefault = category.id == store.defaultCategoryId;
              final count = store.countItemsInCategory(category);
              return ListTile(
                key: ValueKey(category.id),
                title: Text(category.name),
                subtitle: Text(
                  isDefault ? '$count 個・追加するときの初期カテゴリ' : '$count 個',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PopupMenuButton<String>(
                      tooltip: 'メニュー',
                      onSelected: (action) {
                        if (action == 'rename') {
                          _renameCategory(context, category);
                        } else {
                          _deleteCategory(context, category);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'rename',
                          child: Text('名前を変更'),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          enabled: store.canDeleteCategory(category),
                          child: const Text('削除'),
                        ),
                      ],
                    ),
                    ReorderableDragStartListener(
                      index: index,
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.drag_handle, semanticLabel: '並び替え'),
                      ),
                    ),
                  ],
                ),
              );
            },
            onReorder: store.reorderCategories,
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _addCategory(context),
            tooltip: 'カテゴリを追加',
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
