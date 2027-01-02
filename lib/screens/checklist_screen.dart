import 'package:flutter/material.dart';

import '../app_version.dart';
import '../data/app_store.dart';
import '../data/packing_suggestions.dart';
import '../models/checklist.dart';
import '../models/packing_item.dart';
import '../models/packing_template.dart';
import '../models/todo_item.dart';
import '../theme/app_design.dart';
import '../widgets/add_template_dialog.dart';
import '../widgets/grouped_item_list.dart';
import '../widgets/inline_name_editor.dart';
import '../widgets/item_dialog.dart';
import '../widgets/name_dialog.dart';
import '../widgets/new_list_dialog.dart';
import '../widgets/progress_ring.dart';
import '../widgets/selection_mode.dart';
import '../widgets/suggestion_banner.dart';
import '../widgets/view_filter_button.dart';
import '../widgets/swipe_action_row.dart';
import 'categories_screen.dart';
import 'design_screen.dart';
import 'forgotten_screen.dart';
import 'review_edit_screen.dart';
import 'reviews_screen.dart';
import 'suggestions_screen.dart';
import 'templates_screen.dart';
import 'todo_list_view.dart';

/// 持ち物の一覧画面。表示中のチェックリストの持ち物をカテゴリごとに表示する。
class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

/// メニュー内のチェックリスト名の「⋮」の選択肢。
enum _MenuAction { rename, delete }

/// 画面右上の「⋮」メニューの選択肢。
enum _ScreenAction {
  addFromTemplate,
  saveAsTemplate,
  select,
  uncheckAll,
  resetsDaily,
  review,
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  AppStore get _store => widget.store;

  /// 「未チェック」の表示中にチェックした持ち物のID。
  ///
  /// すぐには隠さず、取り消し線を付けて表示したままにする。表示を切り替えたとき、
  /// 別のチェックリストに切り替えたとき、アプリを開き直したときに空にする（＝隠れる）。
  final Set<String> _checkedWhileFiltered = {};

  /// 選択モード中なら true。削除やカテゴリ変更をする持ち物を選ぶ。
  bool _isSelecting = false;

  /// 選択モードで選んだ持ち物のID。
  final Set<String> _selectedIds = {};

  /// 「忘れやすい」の印を付ける持ち物の名前。画面を作り直すたびに求める。
  Set<String> _forgettableNames = const {};

  /// 「すべて」と「未チェック」の表示を切り替える。
  void _toggleView() {
    _checkedWhileFiltered.clear();
    _store.setShowUncheckedOnly(!_store.showUncheckedOnly);
  }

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

  void _setChecked(PackingItem item, bool isChecked) {
    // 「未チェック」の表示中にチェックしても、その場では隠さない。
    if (isChecked && _store.showUncheckedOnly) {
      _checkedWhileFiltered.add(item.id);
    }
    _store.setChecked(item, isChecked);
  }

  // ---------- 行のスワイプ ----------

  /// 持ち物の行を左にスワイプしたときに出すボタン。
  List<SwipeAction> _swipeActions(PackingItem item) => [
    SwipeAction(
      label: 'カテゴリ',
      icon: Icons.folder_outlined,
      color: AppDesign.of(context).cardSecondary,
      onPressed: () => _changeCategoryOf(item),
    ),
    SwipeAction(
      label: '削除',
      icon: Icons.delete_outline,
      color: Theme.of(context).colorScheme.error,
      onPressed: () => _deleteWithUndo(item),
    ),
  ];

  Future<void> _changeCategoryOf(PackingItem item) async {
    final category = await pickCategory(
      context,
      _store.categories,
      title: '「${item.name}」のカテゴリ',
    );
    if (category == null) return;

    _store.updateItem(item, name: item.name, categoryId: category.id);
  }

  /// 確認せずに削除し、しばらくの間「元に戻す」で戻せるようにする。
  void _deleteWithUndo(PackingItem item) {
    final checklist = _store.currentChecklist;
    final index = _store.deleteItem(item);
    _showMessage(
      '「${item.name}」を削除しました',
      action: SnackBarAction(
        label: '元に戻す',
        // 途中で別のリストに切り替えていても、削除したリストに戻す。
        onPressed: () => _store.restoreItem(item, index, checklist: checklist),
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

  void _toggleSelected(PackingItem item, bool selected) {
    setState(() {
      if (selected) {
        _selectedIds.add(item.id);
      } else {
        _selectedIds.remove(item.id);
      }
    });
  }

  List<PackingItem> get _selectedItems => _store.currentChecklist.items
      .where((item) => _selectedIds.contains(item.id))
      .toList();

  Future<void> _deleteSelected() async {
    final selected = _selectedItems;
    final confirmed = await confirmAction(
      context,
      title: '持ち物の削除',
      message: '選んだ ${selected.length} 個の持ち物を削除します。元に戻せません。よろしいですか？',
      confirmLabel: '削除する',
    );
    if (!confirmed) return;

    _store.deleteItems(selected);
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

    _store.changeItemsCategory(selected, category.id);
    _stopSelecting();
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

  /// 日付が変わったときに、チェックを自動で外すかどうかを切り替える。
  void _toggleResetsDaily() {
    final checklist = _store.currentChecklist;
    final value = !checklist.resetsDaily;
    _store.setResetsDaily(checklist, value);
    _showMessage(value ? '日付が変わったら、チェックを自動で外します' : '日付が変わっても、チェックをそのままにします');
  }

  // ---------- テンプレートから追加 ----------

  /// 使うテンプレートを選ぶ。1つしかなければ、それをそのまま使う。
  ///
  /// [kind] を渡すと、その種類のテンプレートだけから選ぶ。
  /// 使えるテンプレートがないときや、選んだものが空のときは、メッセージを出して null を返す。
  Future<PackingTemplate?> _chooseTemplate({ChecklistKind? kind}) async {
    final templates = kind == null
        ? _store.templates
        : _store.templatesOf(kind);
    if (templates.isEmpty) {
      _showMessage(
        kind == ChecklistKind.todo
            ? 'TODOのテンプレートがありません。右上の「⋮」→「テンプレートとして保存」か、'
                  'メニューの「テンプレートの編集」で作成できます。'
            : 'テンプレートがありません。メニューの「テンプレートの編集」から作成できます。',
      );
      return null;
    }

    final template = templates.length == 1
        ? templates.single
        : await _showTemplatePicker(templates);
    if (template == null || !mounted) return null;

    if (template.length == 0) {
      final contents = template.kind == ChecklistKind.todo ? 'TODO' : '持ち物';
      _showMessage('「${template.name}」には$contentsがありません');
      return null;
    }
    return template;
  }

  Future<PackingTemplate?> _showTemplatePicker(
    List<PackingTemplate> templates,
  ) {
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
                child: Text(
                  '${template.name}（'
                  '${template.kind == ChecklistKind.todo ? 'TODO ' : ''}'
                  '${template.lengthLabel}）',
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 確認のダイアログに出す TODO の名前。時刻があれば前に付ける。
  String _todoLabel(TodoItem todo) {
    final start = todo.startMinute;
    final end = todo.endMinute;
    return [
      if (start != null || end != null)
        '${start == null ? '' : formatMinute(start)}'
            '${end == null ? '' : '〜${formatMinute(end)}'}',
      todo.name,
    ].join(' ');
  }

  /// テンプレートの TODO を、表示中の TODO のリストに追加する。
  Future<void> _addTodosFromTemplate() async {
    final checklist = _store.currentChecklist;
    final template = await _chooseTemplate(kind: ChecklistKind.todo);
    if (template == null || !mounted) return;

    final newTodos = _store.newTodosFromTemplate(checklist, template);
    if (newTodos.isEmpty) {
      _showMessage('「${template.name}」のTODOはすべて追加済みです');
      return;
    }
    final result = await showDialog<AddTemplateResult>(
      context: context,
      builder: (context) => AddTemplateDialog(
        templateName: template.name,
        itemNames: newTodos.map(_todoLabel).toList(),
        skippedCount: template.length - newTodos.length,
        unit: '件',
      ),
    );
    if (result == null) return;

    _store.addTemplateTodos(checklist, newTodos);
  }

  Future<void> _addFromTemplate() async {
    final template = await _chooseTemplate(kind: ChecklistKind.packing);
    if (template == null || !mounted) return;

    // 同じ名前の持ち物がすでにあれば、追加しない。
    final newItems = _store.newItemsFromTemplate(template);
    if (newItems.isEmpty) {
      _showMessage('「${template.name}」の持ち物はすべて追加済みです');
      return;
    }

    final result = await showDialog<AddTemplateResult>(
      context: context,
      builder: (context) => AddTemplateDialog(
        templateName: template.name,
        itemNames: newItems.map((item) => item.name).toList(),
        skippedCount: template.items.length - newItems.length,
        // 初めてテンプレートを使うときだけ、チェックリストの名前も決めてもらう。
        suggestedName: _store.suggestedChecklistName(template),
      ),
    );
    if (result == null) return;

    _store.addTemplateItems(
      template,
      newItems,
      checklistName: result.checklistName,
    );
  }

  /// 表示中のチェックリストの中身を、新しいテンプレートとして保存する。
  Future<void> _saveAsTemplate() async {
    final checklist = _store.currentChecklist;
    final name = await showDialog<String>(
      context: context,
      builder: (context) => NameDialog(
        title: 'テンプレートとして保存',
        label: 'テンプレートの名前',
        confirmLabel: '保存',
        initialName: checklist.name,
        validate: (name) =>
            _store.isTemplateNameTaken(name) ? '同じ名前のテンプレートがあります' : null,
      ),
    );
    if (name == null) return;

    final template = _store.addTemplateFromChecklist(name);
    _showMessage('テンプレート「${template.name}」を作りました（${template.lengthLabel}）');
  }

  /// 表示中のチェックリストの振り返りを開く。
  void _openReview() {
    final checklist = _store.currentChecklist;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ReviewEditScreen(
          store: _store,
          checklist: checklist,
          review: _store.reviewOf(checklist),
        ),
      ),
    );
  }

  /// 振り返りからの提案を選ぶ画面を開く。
  void _openSuggestions() {
    final checklist = _store.currentChecklist;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            SuggestionsScreen(store: _store, checklist: checklist),
      ),
    );
  }

  /// 表示中のチェックリストでは、提案のお知らせを出さないようにする。
  void _dismissSuggestions() {
    final checklist = _store.currentChecklist;
    _store.setSuggestionsDone(checklist, true);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('このリストでは、提案を出しません'),
          persist: false,
          action: SnackBarAction(
            label: '元に戻す',
            onPressed: () => _store.setSuggestionsDone(checklist, false),
          ),
        ),
      );
  }

  // ---------- チェックリストの管理（メニュー） ----------

  /// メニューを閉じる。メニューから別の画面やダイアログを開く前に呼ぶ。
  void _closeDrawer() => Navigator.of(context).pop();

  void _selectChecklist(Checklist checklist) {
    _closeDrawer();
    _checkedWhileFiltered.clear();
    _store.selectChecklist(checklist);
  }

  Future<void> _addChecklist() async {
    _closeDrawer();
    final result = await showDialog<NewListResult>(
      context: context,
      builder: (context) => const NewListDialog(),
    );
    if (result == null) return;

    _checkedWhileFiltered.clear();
    _store.addChecklist(
      result.name,
      kind: result.kind,
      resetsDaily: result.resetsDaily,
    );
  }

  /// テンプレートを選び、その中身が入った新しいリストを作る。
  Future<void> _addChecklistFromTemplate() async {
    _closeDrawer();
    final template = await _chooseTemplate();
    if (template == null || !mounted) return;

    final result = await showDialog<AddTemplateResult>(
      context: context,
      builder: (context) => AddTemplateDialog(
        templateName: template.name,
        itemNames: template.kind == ChecklistKind.todo
            ? template.sortedTodos.map(_todoLabel).toList()
            : template.items.map((item) => item.name).toList(),
        unit: template.kind == ChecklistKind.todo ? '件' : '個',
        skippedCount: 0,
        suggestedName: _store.datedNameOf(template),
        confirmLabel: '作成',
        asksDailyReset: true,
      ),
    );
    final name = result?.checklistName;
    if (result == null || name == null) return;

    _checkedWhileFiltered.clear();
    _store.addChecklistFromTemplate(
      name,
      template,
      resetsDaily: result.resetsDaily,
    );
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
          '中の${checklist.kind == ChecklistKind.todo ? 'TODO ${checklist.todos.length} 件' : '持ち物 ${checklist.items.length} 個'}'
          'も削除され、元に戻せません。',
      confirmLabel: '削除する',
    );
    if (!confirmed) return;

    _checkedWhileFiltered.clear();
    _store.deleteChecklist(checklist);
  }

  void _openScreen(Widget Function(AppStore store) builder) {
    _closeDrawer();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => builder(_store)));
  }

  Widget _buildDrawer() {
    final checklists = _store.checklists;
    return Drawer(
      child: SafeArea(
        child: ReorderableListView.builder(
          // 並び替えは行の長押しで行う。標準のつまみは出さない。
          buildDefaultDragHandles: false,
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'チェックリスト',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (checklists.length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Text(
                    '長押しすると、並び順を変えられます。',
                    style: TextStyle(
                      color: AppDesign.of(context).cardSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          itemCount: checklists.length,
          itemBuilder: (context, index) => QuickLongPressDragListener(
            key: ValueKey('checklist-${checklists[index].id}'),
            index: index,
            child: _buildChecklistTile(checklists[index]),
          ),
          onReorder: _store.reorderChecklists,
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                leading: const Icon(Icons.add),
                title: const Text('新しいリスト'),
                onTap: _addChecklist,
              ),
              ListTile(
                leading: const Icon(Icons.playlist_add),
                title: const Text('テンプレから新しいリスト'),
                onTap: _addChecklistFromTemplate,
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.history),
                title: const Text('振り返りの記録'),
                onTap: () =>
                    _openScreen((store) => ReviewsScreen(store: store)),
              ),
              ListTile(
                leading: const Icon(Icons.leaderboard_outlined),
                title: const Text('忘れやすい物'),
                onTap: () =>
                    _openScreen((store) => ForgottenScreen(store: store)),
              ),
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
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('デザインの変更'),
                onTap: () => _openScreen((store) => DesignScreen(store: store)),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Text(
                  appVersionLabel,
                  key: const ValueKey('app-version'),
                  style: TextStyle(color: AppDesign.of(context).cardSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// メニューに並べるリスト1件。タップで表示を切り替え、「⋮」で名前の変更と削除をする。
  Widget _buildChecklistTile(Checklist checklist) {
    return ListTile(
      title: checklist.kind == ChecklistKind.todo
          ? Row(
              children: [
                const Icon(Icons.schedule, size: 18, semanticLabel: 'TODO'),
                const SizedBox(width: 6),
                Expanded(child: Text(checklist.name)),
              ],
            )
          : Text(checklist.name),
      selected: checklist == _store.currentChecklist,
      onTap: () => _selectChecklist(checklist),
      trailing: PopupMenuButton<_MenuAction>(
        tooltip: 'チェックリストのメニュー',
        onSelected: (action) {
          switch (action) {
            case _MenuAction.rename:
              _renameChecklist(checklist);
            case _MenuAction.delete:
              _deleteChecklist(checklist);
          }
        },
        itemBuilder: (context) => [
          const PopupMenuItem(value: _MenuAction.rename, child: Text('名前を変更')),
          PopupMenuItem(
            value: _MenuAction.delete,
            enabled: _store.canDeleteChecklist,
            child: const Text('削除'),
          ),
        ],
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
        if (!isLoading && _store.currentChecklist.kind == ChecklistKind.todo) {
          return TodoListView(
            store: _store,
            checklist: _store.currentChecklist,
            drawer: _buildDrawer(),
            onAddFromTemplate: _addTodosFromTemplate,
            onSaveAsTemplate: _saveAsTemplate,
            onToggleResetsDaily: _toggleResetsDaily,
          );
        }
        final items = isLoading
            ? const <PackingItem>[]
            : _store.currentChecklist.items;
        final checkedCount = items.where((item) => item.isChecked).length;

        if (_isSelecting && !isLoading) {
          return _buildSelectingScaffold(items, checkedCount);
        }

        return Scaffold(
          appBar: AppBar(
            // チェックリスト名は、画面の上部に大きく表示する（_buildTitle）。
            title: isLoading ? const Text('持ち物チェック') : null,
            actions: [
              if (!isLoading)
                PopupMenuButton<_ScreenAction>(
                  tooltip: 'その他の操作',
                  onSelected: (action) {
                    switch (action) {
                      case _ScreenAction.addFromTemplate:
                        _addFromTemplate();
                      case _ScreenAction.saveAsTemplate:
                        _saveAsTemplate();
                      case _ScreenAction.select:
                        _startSelecting();
                      case _ScreenAction.uncheckAll:
                        _uncheckAll(checkedCount);
                      case _ScreenAction.resetsDaily:
                        _toggleResetsDaily();
                      case _ScreenAction.review:
                        _openReview();
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: _ScreenAction.addFromTemplate,
                      child: Text('テンプレートから追加'),
                    ),
                    PopupMenuItem(
                      value: _ScreenAction.saveAsTemplate,
                      enabled: items.isNotEmpty,
                      child: const Text('テンプレートとして保存'),
                    ),
                    PopupMenuItem(
                      value: _ScreenAction.select,
                      enabled: items.isNotEmpty,
                      child: const Text('選択（削除・カテゴリ変更）'),
                    ),
                    PopupMenuItem(
                      value: _ScreenAction.uncheckAll,
                      enabled: checkedCount > 0,
                      child: const Text('チェックを一括解除'),
                    ),
                    CheckedPopupMenuItem(
                      value: _ScreenAction.resetsDaily,
                      checked: _store.currentChecklist.resetsDaily,
                      child: const Text('毎日チェックを自動で外す'),
                    ),
                    PopupMenuItem(
                      value: _ScreenAction.review,
                      enabled: items.isNotEmpty,
                      child: const Text('旅行を振り返る'),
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

  /// 選択モードの画面。上に件数と「すべて選択」、下に「カテゴリを変更」「削除」を出す。
  Widget _buildSelectingScaffold(List<PackingItem> items, int checkedCount) {
    final visibleItems = _visibleItems(items);
    final hasSelection = _selectedIds.isNotEmpty;
    return PopScope(
      // 戻る操作では、画面を閉じずに選択モードを終える。
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _stopSelecting();
      },
      child: Scaffold(
        appBar: selectionAppBar(
          context,
          selectedCount: _selectedIds.length,
          selectableCount: visibleItems.length,
          onClose: _stopSelecting,
          onSelectAll: () => setState(() {
            _selectedIds.addAll(visibleItems.map((item) => item.id));
          }),
          onClearAll: () => setState(_selectedIds.clear),
        ),
        body: _buildBody(items, checkedCount),
        bottomNavigationBar: selectionBottomBar(
          actions: [
            OutlinedButton(
              onPressed: hasSelection ? _changeSelectedCategory : null,
              child: const Text('カテゴリを変更'),
            ),
            selectionDeleteButton(
              context,
              enabled: hasSelection,
              onPressed: _deleteSelected,
            ),
          ],
        ),
      ),
    );
  }

  /// 表示する持ち物。「未チェック」の表示では、チェック済みを隠す。
  /// ただし、表示中にチェックしたものは残す。
  List<PackingItem> _visibleItems(List<PackingItem> items) {
    if (!_store.showUncheckedOnly) return items;
    return items
        .where(
          (item) => !item.isChecked || _checkedWhileFiltered.contains(item.id),
        )
        .toList();
  }

  /// チェックリスト名の大きな見出し。
  Widget _buildTitle() {
    return Text(
      _store.currentChecklist.name,
      key: const ValueKey('checklist-title'),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: AppDesign.of(context).ink,
        height: 1.25,
      ),
    );
  }

  Widget _buildBody(List<PackingItem> items, int checkedCount) {
    return DesignBackground(child: _buildBodyContent(items, checkedCount));
  }

  Widget _buildBodyContent(List<PackingItem> items, int checkedCount) {
    final design = AppDesign.of(context);
    if (items.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _buildTitle(),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  '持ち物はまだありません。\n'
                  '＋ボタン、または右上の「⋮」→「テンプレートから追加」で追加してください。',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: design.secondary),
                ),
              ),
            ),
          ),
        ],
      );
    }

    _forgettableNames = _store.forgettableNamesFor(_store.currentChecklist);
    final visibleItems = _visibleItems(items);
    final suggestions = _isSelecting
        ? PackingSuggestions.none
        : _store.suggestionsOf(_store.currentChecklist);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
          child: Row(
            children: [
              ProgressRing(done: checkedCount, total: items.length),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTitle(),
                    const SizedBox(height: 2),
                    Text(
                      '$checkedCount / ${items.length} 個 完了',
                      style: TextStyle(color: design.secondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!suggestions.isEmpty)
          SuggestionBanner(
            suggestions: suggestions,
            onOpen: _openSuggestions,
            onDismiss: _dismissSuggestions,
          ),
        ViewFilterButton(
          showUncheckedOnly: _store.showUncheckedOnly,
          onPressed: _toggleView,
        ),
        Expanded(
          child: visibleItems.isEmpty
              ? const Center(child: Text('未チェックのものはありません'))
              : GroupedItemList<PackingItem>(
                  categories: _store.categories,
                  defaultCategoryId: _store.defaultCategoryId,
                  items: visibleItems,
                  reorderable: !_isSelecting,
                  // 見出しの完了数は、隠した持ち物も含めて数える。
                  headerTrailing: (category) {
                    final inCategory = items.where(
                      (item) => item.categoryId == category.id,
                    );
                    final checked = inCategory.where((item) => item.isChecked);
                    return '${checked.length} / ${inCategory.length}';
                  },
                  onMove: (item, to) => _store.moveItem(
                    item,
                    to.categoryId,
                    after: to.after,
                    before: to.before,
                  ),
                  itemBuilder: _buildItemTile,
                  swipeActions: _swipeActions,
                ),
        ),
      ],
    );
  }

  Widget _buildItemTile(BuildContext context, PackingItem item) {
    // チェック済みは取り消し線を引き、文字を薄くする。
    final nameStyle = item.isChecked
        ? TextStyle(
            decoration: TextDecoration.lineThrough,
            color: Theme.of(context).colorScheme.outline,
          )
        : null;

    if (_isSelecting) {
      // 選択モードでは、行のどこをタップしても選択が切り替わる。荷物のチェックボックスは隠す。
      final selected = _selectedIds.contains(item.id);
      return ListTile(
        contentPadding: const EdgeInsets.only(left: 4),
        leading: SelectionCheckbox(
          selected: selected,
          onChanged: (value) => _toggleSelected(item, value),
        ),
        title: Text(item.name, style: nameStyle),
        onTap: () => _toggleSelected(item, !selected),
      );
    }

    // 名前をタップすると、名前を編集できる（カテゴリは左スワイプで変える）。チェックはチェックボックスで切り替える。
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 4, right: 16),
      leading: Checkbox(
        value: item.isChecked,
        onChanged: (value) => _setChecked(item, value ?? false),
      ),
      title: InlineNameEditor(
        name: item.name,
        style: nameStyle,
        onChanged: (name) => _store.renameItem(item, name),
      ),
      // チェックしたら、もう忘れないので印を消す。
      trailing: !item.isChecked && _forgettableNames.contains(item.name)
          ? const _ForgettableMark()
          : null,
    );
  }
}

/// 前に2回以上忘れた持ち物に付ける「忘れやすい」の印。
class _ForgettableMark extends StatelessWidget {
  const _ForgettableMark();

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    // 幅は固定にする。Web 版では、日本語フォントの読み込み前に測った幅だと文字が切れるため。
    return Container(
      width: 76,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(design.labelRadius),
        border: Border.all(color: design.outline),
      ),
      child: Text(
        '忘れやすい',
        maxLines: 1,
        style: TextStyle(fontSize: 12, color: design.cardInk),
      ),
    );
  }
}
