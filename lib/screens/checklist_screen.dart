import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/packing_item.dart';
import '../widgets/item_dialog.dart';

/// 持ち物の一覧画面。持ち物をカテゴリごとに表示する。
class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

/// 持ち物の「⋮」メニューの選択肢。
enum _ItemAction { edit, delete }

class _ChecklistScreenState extends State<ChecklistScreen> {
  AppStore get _store => widget.store;

  @override
  void initState() {
    super.initState();
    _store.onSaveError = _showSaveError;
  }

  @override
  void dispose() {
    if (_store.onSaveError == _showSaveError) {
      _store.onSaveError = null;
    }
    super.dispose();
  }

  void _showSaveError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('保存できませんでした')));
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

    _store.addItem(result.name, result.categoryId);
  }

  Future<void> _editItem(PackingItem item) async {
    final result = await showDialog<ItemDialogResult>(
      context: context,
      builder: (context) => ItemDialog(
        title: '持ち物を編集',
        confirmLabel: '保存',
        categories: _store.categories,
        initialCategoryId: item.categoryId,
        initialName: item.name,
      ),
    );
    if (result == null) return;

    _store.updateItem(item, name: result.name, categoryId: result.categoryId);
  }

  void _setChecked(PackingItem item, bool isChecked) {
    _store.setChecked(item, isChecked);

    // 未チェックのみの表示では、チェックした持ち物がすぐ消える。押し間違いに備えて戻せるようにする。
    if (isChecked && _store.showUncheckedOnly) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('「${item.name}」をチェックしました'),
            persist: false,
            action: SnackBarAction(
              label: '元に戻す',
              onPressed: () => _store.setChecked(item, false),
            ),
          ),
        );
    }
  }

  void _deleteItem(PackingItem item) {
    final index = _store.deleteItem(item);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('「${item.name}」を削除しました'),
          persist: false,
          action: SnackBarAction(
            label: '元に戻す',
            onPressed: () => _store.restoreItem(item, index),
          ),
        ),
      );
  }

  Future<void> _uncheckAll(int checkedCount) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('チェックの一括解除'),
        content: Text('$checkedCount 個のチェックをすべて外します。よろしいですか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('解除する'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    _store.uncheckAll();
  }

  Future<void> _addFromTemplate() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_store.templates.isEmpty) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('テンプレートがありません')));
      return;
    }

    // 複数テンプレートの選択は後の段階で作る。今は先頭のテンプレートを使う。
    final template = _store.templates.first;
    // 同じ名前の持ち物がすでにあれば、追加しない。
    final newItems = _store.newItemsFromTemplate(template);
    if (newItems.isEmpty) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('「${template.name}」の持ち物はすべて追加済みです')),
        );
      return;
    }

    final skippedCount = template.items.length - newItems.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('「${template.name}」テンプレート'),
        scrollable: true,
        content: Text(
          '次の ${newItems.length} 個を追加します。\n'
          '${skippedCount > 0 ? '（すでにある $skippedCount 個は追加しません）\n' : ''}'
          '\n${newItems.map((item) => item.name).join('、')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('追加する'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    _store.addTemplateItems(newItems);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final isLoading = _store.isLoading;
        final items = isLoading
            ? const <PackingItem>[]
            : _store.currentChecklist.items;
        final checkedCount = items.where((item) => item.isChecked).length;

        return Scaffold(
          appBar: AppBar(
            title: const Text('持ち物チェック'),
            backgroundColor: Theme.of(context).colorScheme.inversePrimary,
            actions: [
              TextButton(
                onPressed: isLoading ? null : _addFromTemplate,
                child: const Text('テンプレート'),
              ),
              TextButton(
                onPressed: checkedCount == 0
                    ? null
                    : () => _uncheckAll(checkedCount),
                child: const Text('一括解除'),
              ),
            ],
          ),
          body: isLoading
              ? const Center(child: CircularProgressIndicator())
              : _buildBody(items, checkedCount),
          floatingActionButton: isLoading
              ? null
              : FloatingActionButton(
                  onPressed: _addItem,
                  tooltip: '持ち物を追加',
                  child: const Icon(Icons.add),
                ),
        );
      },
    );
  }

  Widget _buildBody(List<PackingItem> items, int checkedCount) {
    if (items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            '持ち物はまだありません。\n＋ボタン、または右上の「テンプレート」から追加してください。',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final visibleItems = _store.showUncheckedOnly
        ? items.where((item) => !item.isChecked).toList()
        : items;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(child: Text('$checkedCount / ${items.length} 個 完了')),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('すべて')),
                  ButtonSegment(value: true, label: Text('未チェック')),
                ],
                selected: {_store.showUncheckedOnly},
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                onSelectionChanged: (selection) =>
                    _store.setShowUncheckedOnly(selection.first),
              ),
            ],
          ),
        ),
        Expanded(
          child: visibleItems.isEmpty
              ? const Center(child: Text('未チェックのものはありません'))
              : ListView(
                  // 最後の行が＋ボタンに隠れないよう、下に余白を取る。
                  padding: const EdgeInsets.only(bottom: 88),
                  children: _buildGroupedTiles(visibleItems, items),
                ),
        ),
      ],
    );
  }

  /// カテゴリの順に、見出しとそのカテゴリの持ち物を並べる。
  ///
  /// [visibleItems] のうち表示する持ち物がないカテゴリは、見出しごと表示しない。
  /// 見出しの完了数は、隠した持ち物も含めた [allItems] で数える。
  List<Widget> _buildGroupedTiles(
    List<PackingItem> visibleItems,
    List<PackingItem> allItems,
  ) {
    final tiles = <Widget>[];
    for (final category in _store.categories) {
      final visibleInCategory = visibleItems
          .where((item) => item.categoryId == category.id)
          .toList();
      if (visibleInCategory.isEmpty) continue;

      final allInCategory = allItems.where(
        (item) => item.categoryId == category.id,
      );
      tiles.add(
        _CategoryHeader(
          key: ValueKey('header-${category.id}'),
          name: category.name,
          checkedCount: allInCategory.where((item) => item.isChecked).length,
          totalCount: allInCategory.length,
        ),
      );
      tiles.addAll(visibleInCategory.map(_buildItemTile));
    }
    return tiles;
  }

  Widget _buildItemTile(PackingItem item) {
    return CheckboxListTile(
      key: ValueKey(item.id),
      title: Text(item.name),
      value: item.isChecked,
      controlAffinity: ListTileControlAffinity.leading,
      onChanged: (value) => _setChecked(item, value ?? false),
      secondary: PopupMenuButton<_ItemAction>(
        tooltip: 'メニュー',
        icon: const Icon(Icons.more_vert),
        onSelected: (action) {
          switch (action) {
            case _ItemAction.edit:
              _editItem(item);
            case _ItemAction.delete:
              _deleteItem(item);
          }
        },
        itemBuilder: (context) => const [
          PopupMenuItem(value: _ItemAction.edit, child: Text('編集')),
          PopupMenuItem(value: _ItemAction.delete, child: Text('削除')),
        ],
      ),
    );
  }
}

/// カテゴリの見出し。カテゴリ名と、そのカテゴリの完了数を表示する。
class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({
    super.key,
    required this.name,
    required this.checkedCount,
    required this.totalCount,
  });

  final String name;
  final int checkedCount;
  final int totalCount;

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
          Text(
            '$checkedCount / $totalCount',
            style: theme.textTheme.bodySmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
