import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/checklist.dart';
import '../models/todo_item.dart';
import '../theme/app_design.dart';
import '../widgets/name_dialog.dart';
import '../widgets/todo_editing.dart';
import '../widgets/view_filter_button.dart';

/// TODO のリスト [checklist] を表示する画面。カテゴリごとに分け、その中を時刻順に並べる。
///
/// チェックボックスで完了、名前のタップで名前の編集、それ以外の場所のタップで
/// すべての内容の編集ができる。長押しで順番を変えられる。左スワイプでは「編集」と「削除」を出す。
class TodoListView extends StatefulWidget {
  const TodoListView({
    super.key,
    required this.store,
    required this.checklist,
    required this.drawer,
    required this.onAddFromTemplate,
    required this.onSaveAsTemplate,
  });

  final AppStore store;
  final Checklist checklist;

  /// 左のメニュー。持ち物リストと同じものを使う。
  final Widget drawer;

  final VoidCallback onAddFromTemplate;
  final VoidCallback onSaveAsTemplate;

  @override
  State<TodoListView> createState() => _TodoListViewState();
}

/// 画面右上の「⋮」メニューの選択肢。
enum _ScreenAction { addFromTemplate, saveAsTemplate, select, uncheckAll }

class _TodoListViewState extends State<TodoListView> with TodoEditing {
  @override
  AppStore get store => widget.store;

  @override
  Checklist get holder => widget.checklist;

  @override
  void Function(TodoItem todo, bool isDone) get onDoneChanged => _setDone;

  /// 「未チェック」の表示中にチェックした TODO のID。
  ///
  /// すぐには隠さず、表示を切り替えるか、別のリストに切り替えるまで残す。
  final Set<String> _doneWhileFiltered = {};

  @override
  void didUpdateWidget(TodoListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.checklist.id != widget.checklist.id) {
      _doneWhileFiltered.clear();
    }
  }

  void _setDone(TodoItem todo, bool isDone) {
    if (isDone && store.showUncheckedOnly) _doneWhileFiltered.add(todo.id);
    store.setTodoDone(todo, isDone);
  }

  void _toggleView() {
    _doneWhileFiltered.clear();
    store.setShowUncheckedOnly(!store.showUncheckedOnly);
  }

  /// 表示する TODO。「未チェック」の表示では、終わったものを隠す。
  /// ただし、表示中にチェックしたものは残す。
  List<TodoItem> get _visibleTodos => [
    for (final todo in holder.sortedTodos)
      if (!store.showUncheckedOnly ||
          !todo.isDone ||
          _doneWhileFiltered.contains(todo.id))
        todo,
  ];

  Future<void> _uncheckAll(int doneCount) async {
    final confirmed = await confirmAction(
      context,
      title: 'チェックの一括解除',
      message: '$doneCount 件のチェックをすべて外します。よろしいですか？',
      confirmLabel: '解除する',
    );
    if (confirmed) store.uncheckAllTodos(holder);
  }

  Widget _buildMenu(int doneCount) {
    final hasTodos = holder.todos.isNotEmpty;
    return PopupMenuButton<_ScreenAction>(
      tooltip: 'その他の操作',
      onSelected: (action) {
        switch (action) {
          case _ScreenAction.addFromTemplate:
            widget.onAddFromTemplate();
          case _ScreenAction.saveAsTemplate:
            widget.onSaveAsTemplate();
          case _ScreenAction.select:
            startSelecting();
          case _ScreenAction.uncheckAll:
            _uncheckAll(doneCount);
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: _ScreenAction.addFromTemplate,
          child: Text('テンプレートから追加'),
        ),
        PopupMenuItem(
          value: _ScreenAction.saveAsTemplate,
          enabled: hasTodos,
          child: const Text('テンプレートとして保存'),
        ),
        PopupMenuItem(
          value: _ScreenAction.select,
          enabled: hasTodos,
          child: const Text('選択（削除・カテゴリ変更）'),
        ),
        PopupMenuItem(
          value: _ScreenAction.uncheckAll,
          enabled: doneCount > 0,
          child: const Text('チェックを一括解除'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    final todos = holder.todos;
    final visible = _visibleTodos;
    final doneCount = todos.where((todo) => todo.isDone).length;
    final remaining = holder.remainingMinutes;
    return PopScope(
      // 選択モード中の戻る操作では、画面を閉じずに選択モードを終える。
      canPop: !isSelecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) stopSelecting();
      },
      child: Scaffold(
        appBar: isSelecting
            ? buildSelectionAppBar(visible)
            : AppBar(actions: [_buildMenu(doneCount)]),
        drawer: isSelecting ? null : widget.drawer,
        bottomNavigationBar: isSelecting ? buildSelectionBottomBar() : null,
        floatingActionButton: isSelecting
            ? null
            : FloatingActionButton(
                onPressed: addTodo,
                tooltip: 'TODOを追加',
                child: const Icon(Icons.add),
              ),
        body: DesignBackground(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                child: Text(
                  holder.name,
                  key: const ValueKey('checklist-title'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: design.ink,
                    height: 1.25,
                  ),
                ),
              ),
              if (todos.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    '$doneCount / ${todos.length} 件 完了'
                    '${remaining > 0 ? '　残り 約${formatDuration(remaining)}' : ''}',
                    style: TextStyle(color: design.secondary),
                  ),
                ),
                ViewFilterButton(
                  showUncheckedOnly: store.showUncheckedOnly,
                  onPressed: _toggleView,
                ),
              ],
              Expanded(
                child: todos.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'TODOはまだありません。\n'
                            '＋ボタン、または右上の「⋮」→「テンプレートから追加」で追加してください。',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: design.secondary),
                          ),
                        ),
                      )
                    : visible.isEmpty
                    ? const Center(child: Text('未チェックのものはありません'))
                    : buildTodoList(
                        visible,
                        headerTrailing: (inCategory) {
                          final done = inCategory.where((todo) => todo.isDone);
                          return '${done.length} / ${inCategory.length}';
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
