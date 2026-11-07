import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/packing_template.dart';
import '../widgets/grouped_item_list.dart';
import '../widgets/item_dialog.dart';
import '../widgets/name_dialog.dart';

/// テンプレート1つの中身を編集する画面。持ち物の追加、編集、削除、並び替えと名前の変更ができる。
class TemplateEditScreen extends StatelessWidget {
  const TemplateEditScreen({
    super.key,
    required this.store,
    required this.template,
  });

  final AppStore store;
  final PackingTemplate template;

  Future<void> _rename(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => NameDialog(
        title: 'テンプレートの名前を変更',
        confirmLabel: '保存',
        label: 'テンプレート名',
        initialName: template.name,
      ),
    );
    if (name == null) return;

    store.renameTemplate(template, name);
  }

  Future<void> _addItem(BuildContext context) async {
    final result = await showDialog<ItemDialogResult>(
      context: context,
      builder: (context) => ItemDialog(
        title: '持ち物を追加',
        confirmLabel: '追加',
        categories: store.categories,
        initialCategoryId: store.defaultCategoryId,
      ),
    );
    if (result == null) return;

    store.addTemplateItem(template, result.name, result.categoryId);
  }

  Future<void> _editItem(BuildContext context, TemplateItem item) async {
    final result = await showDialog<ItemDialogResult>(
      context: context,
      builder: (context) => ItemDialog(
        title: '持ち物を編集',
        confirmLabel: '保存',
        categories: store.categories,
        initialCategoryId: item.categoryId,
        initialName: item.name,
      ),
    );
    if (result == null) return;

    store.updateTemplateItem(
      template,
      item,
      name: result.name,
      categoryId: result.categoryId,
    );
  }

  void _deleteItem(BuildContext context, TemplateItem item) {
    final index = store.deleteTemplateItem(template, item);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('「${item.name}」を削除しました'),
          persist: false,
          action: SnackBarAction(
            label: '元に戻す',
            onPressed: () => store.restoreTemplateItem(template, item, index),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items = template.items;
        return Scaffold(
          appBar: AppBar(
            title: Text(template.name),
            backgroundColor: Theme.of(context).colorScheme.inversePrimary,
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'テンプレートの名前を変更',
                onPressed: () => _rename(context),
              ),
            ],
          ),
          body: items.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'このテンプレートには持ち物がありません。\n＋ボタンで追加してください。',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : GroupedItemList<TemplateItem>(
                  categories: store.categories,
                  items: items,
                  headerTrailing: (category) {
                    final count = items
                        .where((item) => item.categoryId == category.id)
                        .length;
                    return '$count 個';
                  },
                  onReorder: (itemsInCategory, oldIndex, newIndex) =>
                      store.reorderTemplateItems(
                        template,
                        itemsInCategory,
                        oldIndex,
                        newIndex,
                      ),
                  itemBuilder: (context, item, dragHandle) => ListTile(
                    title: Text(item.name),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PopupMenuButton<String>(
                          tooltip: 'メニュー',
                          onSelected: (action) {
                            if (action == 'edit') {
                              _editItem(context, item);
                            } else {
                              _deleteItem(context, item);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('編集')),
                            PopupMenuItem(value: 'delete', child: Text('削除')),
                          ],
                        ),
                        dragHandle,
                      ],
                    ),
                  ),
                ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _addItem(context),
            tooltip: '持ち物を追加',
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
