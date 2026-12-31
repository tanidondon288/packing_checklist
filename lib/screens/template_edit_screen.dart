import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/packing_template.dart';
import '../widgets/grouped_item_list.dart';
import '../widgets/inline_name_editor.dart';
import '../widgets/item_dialog.dart';
import '../widgets/name_dialog.dart';
import '../theme/app_theme.dart';
import '../widgets/selection_mode.dart';
import '../widgets/swipe_action_row.dart';

/// テンプレート1つの中身を編集する画面。
///
/// 名前のタップで名前とカテゴリを変更し、長押しで並び替える。
/// 1件の削除とカテゴリ変更は行の左スワイプ、まとめての操作は右上の「⋮」→「選択」から行う。
class TemplateEditScreen extends StatefulWidget {
  const TemplateEditScreen({
    super.key,
    required this.store,
    required this.template,
  });

  final AppStore store;
  final PackingTemplate template;

  @override
  State<TemplateEditScreen> createState() => _TemplateEditScreenState();
}

/// 画面右上の「⋮」メニューの選択肢。
enum _ScreenAction { rename, select }

class _TemplateEditScreenState extends State<TemplateEditScreen> {
  AppStore get _store => widget.store;
  PackingTemplate get _template => widget.template;

  /// 選択モード中なら true。
  bool _isSelecting = false;

  /// 選択モードで選んだ持ち物のID。
  final Set<String> _selectedIds = {};

  Future<void> _rename() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => NameDialog(
        title: 'テンプレートの名前を変更',
        confirmLabel: '保存',
        label: 'テンプレート名',
        initialName: _template.name,
      ),
    );
    if (name == null) return;

    _store.renameTemplate(_template, name);
  }

  Future<void> _addItem() async {
    final result = await showDialog<ItemDialogResult>(
      context: context,
      builder: (context) => ItemDialog(
        title: '持ち物を追加',
        confirmLabel: '追加',
        categories: _store.categories,
        initialCategoryId: _store.defaultCategoryId,
      ),
    );
    if (result == null) return;

    _store.addTemplateItem(_template, result.name, result.categoryId);
  }

  // ---------- 行のスワイプ ----------

  /// 持ち物の行を左にスワイプしたときに出すボタン。
  List<SwipeAction> _swipeActions(TemplateItem item) => [
    SwipeAction(
      label: 'カテゴリ',
      icon: Icons.folder_outlined,
      color: AppColors.secondary,
      onPressed: () => _changeCategoryOf(item),
    ),
    SwipeAction(
      label: '削除',
      icon: Icons.delete_outline,
      color: Theme.of(context).colorScheme.error,
      onPressed: () => _deleteWithUndo(item),
    ),
  ];

  Future<void> _changeCategoryOf(TemplateItem item) async {
    final category = await pickCategory(
      context,
      _store.categories,
      title: '「${item.name}」のカテゴリ',
    );
    if (category == null) return;

    _store.updateTemplateItem(
      _template,
      item,
      name: item.name,
      categoryId: category.id,
    );
  }

  /// 確認せずに削除し、しばらくの間「元に戻す」で戻せるようにする。
  void _deleteWithUndo(TemplateItem item) {
    final index = _store.deleteTemplateItem(_template, item);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('「${item.name}」を削除しました'),
          persist: false,
          action: SnackBarAction(
            label: '元に戻す',
            onPressed: () => _store.restoreTemplateItem(_template, item, index),
          ),
        ),
      );
  }

  // ---------- 選択モード ----------

  void _startSelecting() {
    setState(() {
      _isSelecting = true;
      _selectedIds.clear();
    });
  }

  void _stopSelecting() {
    setState(() {
      _isSelecting = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelected(TemplateItem item, bool selected) {
    setState(() {
      if (selected) {
        _selectedIds.add(item.id);
      } else {
        _selectedIds.remove(item.id);
      }
    });
  }

  List<TemplateItem> get _selectedItems =>
      _template.items.where((item) => _selectedIds.contains(item.id)).toList();

  Future<void> _deleteSelected() async {
    final selected = _selectedItems;
    final confirmed = await confirmAction(
      context,
      title: '持ち物の削除',
      message:
          '「${_template.name}」から、選んだ ${selected.length} 個の持ち物を削除します。'
          '元に戻せません。よろしいですか？',
      confirmLabel: '削除する',
    );
    if (!confirmed) return;

    _store.deleteTemplateItems(_template, selected);
    _stopSelecting();
  }

  Future<void> _changeSelectedCategory() async {
    final selected = _selectedItems;
    final category = await pickCategory(
      context,
      _store.categories,
      title: '${selected.length} 個のカテゴリを変更',
    );
    if (category == null) return;

    _store.changeTemplateItemsCategory(_template, selected, category.id);
    _stopSelecting();
  }

  // ---------- 画面 ----------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final items = _template.items;
        final hasSelection = _selectedIds.isNotEmpty;

        return PopScope(
          // 選択モード中の戻る操作では、画面を閉じずに選択モードを終える。
          canPop: !_isSelecting,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _stopSelecting();
          },
          child: Scaffold(
            appBar: _isSelecting
                ? selectionAppBar(
                    context,
                    selectedCount: _selectedIds.length,
                    selectableCount: items.length,
                    onClose: _stopSelecting,
                    onSelectAll: () => setState(() {
                      _selectedIds.addAll(items.map((item) => item.id));
                    }),
                    onClearAll: () => setState(_selectedIds.clear),
                  )
                : AppBar(
                    title: Text(_template.name),
                    actions: [
                      PopupMenuButton<_ScreenAction>(
                        tooltip: 'その他の操作',
                        onSelected: (action) {
                          switch (action) {
                            case _ScreenAction.rename:
                              _rename();
                            case _ScreenAction.select:
                              _startSelecting();
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: _ScreenAction.rename,
                            child: Text('テンプレート名を変更'),
                          ),
                          PopupMenuItem(
                            value: _ScreenAction.select,
                            enabled: items.isNotEmpty,
                            child: const Text('選択（削除・カテゴリ変更）'),
                          ),
                        ],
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
                    categories: _store.categories,
                    defaultCategoryId: _store.defaultCategoryId,
                    items: items,
                    reorderable: !_isSelecting,
                    headerTrailing: (category) {
                      final count = items
                          .where((item) => item.categoryId == category.id)
                          .length;
                      return '$count 個';
                    },
                    onMove: (item, to) => _store.moveTemplateItem(
                      _template,
                      item,
                      to.categoryId,
                      after: to.after,
                      before: to.before,
                    ),
                    itemBuilder: _buildItemTile,
                    swipeActions: _swipeActions,
                  ),
            floatingActionButton: _isSelecting
                ? null
                : FloatingActionButton(
                    onPressed: _addItem,
                    tooltip: '持ち物を追加',
                    child: const Icon(Icons.add),
                  ),
            bottomNavigationBar: _isSelecting
                ? selectionBottomBar(
                    actions: [
                      OutlinedButton(
                        onPressed: hasSelection
                            ? _changeSelectedCategory
                            : null,
                        child: const Text('カテゴリを変更'),
                      ),
                      selectionDeleteButton(
                        context,
                        enabled: hasSelection,
                        onPressed: _deleteSelected,
                      ),
                    ],
                  )
                : null,
          ),
        );
      },
    );
  }

  Widget _buildItemTile(BuildContext context, TemplateItem item) {
    if (_isSelecting) {
      final selected = _selectedIds.contains(item.id);
      return ListTile(
        leading: SelectionCheckbox(
          selected: selected,
          onChanged: (value) => _toggleSelected(item, value),
        ),
        title: Text(item.name),
        onTap: () => _toggleSelected(item, !selected),
      );
    }

    return ListTile(
      title: InlineNameEditor(
        name: item.name,
        onChanged: (name) => _store.renameTemplateItem(item, name),
        categories: _store.categories,
        categoryId: item.categoryId,
        onCategoryChanged: (categoryId) => _store.updateTemplateItem(
          _template,
          item,
          name: item.name,
          categoryId: categoryId,
        ),
      ),
    );
  }
}
