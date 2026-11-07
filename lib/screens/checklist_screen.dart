import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/checklist.dart';
import '../models/packing_item.dart';
import '../models/packing_template.dart';
import '../widgets/grouped_item_list.dart';
import '../widgets/item_dialog.dart';
import '../widgets/name_dialog.dart';
import 'categories_screen.dart';
import 'templates_screen.dart';

/// 持ち物の一覧画面。表示中のチェックリストの持ち物をカテゴリごとに表示する。
class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

/// 持ち物とチェックリストの「⋮」メニューの選択肢。
enum _MenuAction { edit, rename, delete }

/// 画面右上の「⋮」メニューの選択肢。
enum _ScreenAction { addFromTemplate, uncheckAll }

/// 「すべて」「未チェック」の表示を切り替えるボタン。選ばれている方を塗りつぶして表示する。
class _ViewToggleButton extends StatelessWidget {
  const _ViewToggleButton({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const style = ButtonStyle(
      visualDensity: VisualDensity.compact,
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 4)),
    );
    final child = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    return selected
        ? FilledButton.tonal(onPressed: onPressed, style: style, child: child)
        : OutlinedButton(onPressed: onPressed, style: style, child: child);
  }
}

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

  void _showMessage(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), persist: false, action: action),
      );
  }

  void _showSaveError(Object error) {
    if (!mounted) return;
    _showMessage('保存できませんでした');
  }

  // ---------- 持ち物 ----------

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
      _showMessage(
        '「${item.name}」をチェックしました',
        action: SnackBarAction(
          label: '元に戻す',
          onPressed: () => _store.setChecked(item, false),
        ),
      );
    }
  }

  void _deleteItem(PackingItem item) {
    final checklist = _store.currentChecklist;
    final index = _store.deleteItem(item);

    _showMessage(
      '「${item.name}」を削除しました',
      action: SnackBarAction(
        label: '元に戻す',
        // 削除後に別のリストへ切り替えていても、削除した元のリストに戻す。
        onPressed: () => _store.restoreItem(item, index, checklist: checklist),
      ),
    );
  }

  Future<void> _uncheckAll(int checkedCount) async {
    final confirmed = await confirmAction(
      context,
      title: 'チェックの一括解除',
      message: '$checkedCount 個のチェックをすべて外します。よろしいですか？',
      confirmLabel: '解除する',
    );
    if (!confirmed) return;

    _store.uncheckAll();
  }

  // ---------- テンプレートから追加 ----------

  /// 使うテンプレートを選ぶ。1つしかなければ、それをそのまま使う。
  Future<PackingTemplate?> _chooseTemplate() async {
    final templates = _store.templates;
    if (templates.length == 1) return templates.single;

    return showDialog<PackingTemplate>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('テンプレートを選択'),
        children: [
          for (final template in templates)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(template),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text('${template.name}（${template.items.length} 個）'),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _addFromTemplate() async {
    if (_store.templates.isEmpty) {
      _showMessage('テンプレートがありません。メニューの「テンプレートの編集」から作成できます。');
      return;
    }

    final template = await _chooseTemplate();
    if (template == null || !mounted) return;

    if (template.items.isEmpty) {
      _showMessage('「${template.name}」には持ち物がありません');
      return;
    }
    // 同じ名前の持ち物がすでにあれば、追加しない。
    final newItems = _store.newItemsFromTemplate(template);
    if (newItems.isEmpty) {
      _showMessage('「${template.name}」の持ち物はすべて追加済みです');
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

  // ---------- チェックリストの管理（メニュー） ----------

  /// メニューを閉じる。メニューから別の画面やダイアログを開く前に呼ぶ。
  void _closeDrawer() => Navigator.of(context).pop();

  void _selectChecklist(Checklist checklist) {
    _closeDrawer();
    _store.selectChecklist(checklist);
  }

  Future<void> _addChecklist() async {
    _closeDrawer();
    final name = await showDialog<String>(
      context: context,
      builder: (context) =>
          const NameDialog(title: '新しいチェックリスト', confirmLabel: '作成'),
    );
    if (name == null) return;

    _store.addChecklist(name);
  }

  Future<void> _renameChecklist(Checklist checklist) async {
    _closeDrawer();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => NameDialog(
        title: 'チェックリストの名前を変更',
        confirmLabel: '保存',
        initialName: checklist.name,
      ),
    );
    if (name == null) return;

    _store.renameChecklist(checklist, name);
  }

  Future<void> _deleteChecklist(Checklist checklist) async {
    _closeDrawer();
    final confirmed = await confirmAction(
      context,
      title: 'チェックリストの削除',
      message:
          '「${checklist.name}」を削除します。'
          '中の持ち物 ${checklist.items.length} 個も削除され、元に戻せません。',
      confirmLabel: '削除する',
    );
    if (!confirmed) return;

    _store.deleteChecklist(checklist);
  }

  void _openScreen(Widget Function(AppStore store) builder) {
    _closeDrawer();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => builder(_store)));
  }

  Widget _buildDrawer() {
    final current = _store.currentChecklist;
    return Drawer(
      child: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'チェックリスト',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final checklist in _store.checklists)
              ListTile(
                key: ValueKey('checklist-${checklist.id}'),
                title: Text(checklist.name),
                selected: checklist == current,
                onTap: () => _selectChecklist(checklist),
                trailing: PopupMenuButton<_MenuAction>(
                  tooltip: 'チェックリストのメニュー',
                  onSelected: (action) {
                    switch (action) {
                      case _MenuAction.rename:
                        _renameChecklist(checklist);
                      case _MenuAction.delete:
                        _deleteChecklist(checklist);
                      case _MenuAction.edit:
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: _MenuAction.rename,
                      child: Text('名前を変更'),
                    ),
                    PopupMenuItem(
                      value: _MenuAction.delete,
                      enabled: _store.canDeleteChecklist,
                      child: const Text('削除'),
                    ),
                  ],
                ),
              ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('新しいチェックリスト'),
              onTap: _addChecklist,
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.label_outline),
              title: const Text('カテゴリの編集'),
              onTap: () =>
                  _openScreen((store) => CategoriesScreen(store: store)),
            ),
            ListTile(
              leading: const Icon(Icons.list_alt),
              title: const Text('テンプレートの編集'),
              onTap: () =>
                  _openScreen((store) => TemplatesScreen(store: store)),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- 画面 ----------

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
            title: Text(isLoading ? '持ち物チェック' : _store.currentChecklist.name),
            backgroundColor: Theme.of(context).colorScheme.inversePrimary,
            // リスト名を表示する幅を確保するため、操作は「⋮」メニューにまとめる。
            actions: [
              if (!isLoading)
                PopupMenuButton<_ScreenAction>(
                  tooltip: 'その他の操作',
                  onSelected: (action) {
                    switch (action) {
                      case _ScreenAction.addFromTemplate:
                        _addFromTemplate();
                      case _ScreenAction.uncheckAll:
                        _uncheckAll(checkedCount);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: _ScreenAction.addFromTemplate,
                      child: Text('テンプレートから追加'),
                    ),
                    PopupMenuItem(
                      value: _ScreenAction.uncheckAll,
                      enabled: checkedCount > 0,
                      child: const Text('チェックを一括解除'),
                    ),
                  ],
                ),
            ],
          ),
          drawer: isLoading ? null : _buildDrawer(),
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
            '持ち物はまだありません。\n'
            '＋ボタン、または右上の「⋮」→「テンプレートから追加」で追加してください。',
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
          // 幅はすべて画面幅から割り当てる。文字の幅に合わせると、Web 版では
          // 日本語フォントの読み込み前に測った狭い幅のままになり、文字が切れるため。
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text('$checkedCount / ${items.length} 個 完了'),
              ),
              for (final (uncheckedOnly, label) in const [
                (false, 'すべて'),
                (true, '未チェック'),
              ])
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: _ViewToggleButton(
                      label: label,
                      selected: _store.showUncheckedOnly == uncheckedOnly,
                      onPressed: () =>
                          _store.setShowUncheckedOnly(uncheckedOnly),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: visibleItems.isEmpty
              ? const Center(child: Text('未チェックのものはありません'))
              : GroupedItemList<PackingItem>(
                  categories: _store.categories,
                  items: visibleItems,
                  // 見出しの完了数は、隠した持ち物も含めて数える。
                  headerTrailing: (category) {
                    final inCategory = items.where(
                      (item) => item.categoryId == category.id,
                    );
                    final checked = inCategory.where((item) => item.isChecked);
                    return '${checked.length} / ${inCategory.length}';
                  },
                  onReorder: _store.reorderItems,
                  itemBuilder: _buildItemTile,
                ),
        ),
      ],
    );
  }

  Widget _buildItemTile(
    BuildContext context,
    PackingItem item,
    Widget dragHandle,
  ) {
    return CheckboxListTile(
      title: Text(item.name),
      value: item.isChecked,
      controlAffinity: ListTileControlAffinity.leading,
      onChanged: (value) => _setChecked(item, value ?? false),
      secondary: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PopupMenuButton<_MenuAction>(
            tooltip: 'メニュー',
            icon: const Icon(Icons.more_vert),
            onSelected: (action) {
              switch (action) {
                case _MenuAction.edit:
                  _editItem(item);
                case _MenuAction.delete:
                  _deleteItem(item);
                case _MenuAction.rename:
                  break;
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: _MenuAction.edit, child: Text('編集')),
              PopupMenuItem(value: _MenuAction.delete, child: Text('削除')),
            ],
          ),
          dragHandle,
        ],
      ),
    );
  }
}
