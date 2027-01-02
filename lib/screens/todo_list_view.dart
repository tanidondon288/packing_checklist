import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/checklist.dart';
import '../models/todo_item.dart';
import '../models/weekdays.dart';
import '../theme/app_design.dart';
import '../widgets/name_dialog.dart';
import '../widgets/todo_editing.dart';
import '../widgets/view_filter_button.dart';
import '../widgets/weekday_picker.dart';

/// TODO のリスト [checklist] を表示する画面。カテゴリごとに分け、その中を時刻順に並べる。
///
/// 曜日を決めた TODO があるときは、今日の曜日のものだけを出し、ほかの曜日にも切り替えられる。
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
    required this.onToggleResetsDaily,
  });

  final AppStore store;
  final Checklist checklist;

  /// 左のメニュー。持ち物リストと同じものを使う。
  final Widget drawer;

  final VoidCallback onAddFromTemplate;
  final VoidCallback onSaveAsTemplate;
  final VoidCallback onToggleResetsDaily;

  @override
  State<TodoListView> createState() => _TodoListViewState();
}

/// 画面右上の「⋮」メニューの選択肢。
enum _ScreenAction {
  addFromTemplate,
  saveAsTemplate,
  select,
  uncheckAll,
  resetsDaily,
}

class _TodoListViewState extends State<TodoListView> with TodoEditing {
  @override
  AppStore get store => widget.store;

  @override
  Checklist get holder => widget.checklist;

  @override
  void Function(TodoItem todo, bool isDone)? get onDoneChanged =>
      _showsToday ? _setDone : null;

  /// 表示する曜日。null なら今日。日付が変わると、今日の表示も自動で変わる。
  int? _weekday;

  /// すべての曜日の TODO を表示しているなら true。
  bool _showsAllDays = false;

  /// 今日の TODO を表示しているなら true。チェックは、今日の表示のときだけ付けられる。
  bool get _showsToday =>
      !holder.usesWeekdays ||
      (!_showsAllDays && (_weekday == null || _weekday == store.todayWeekday));

  /// 表示中の曜日の TODO。「未チェック」の表示で隠すものも含む。
  List<TodoItem> get _todosOfDay {
    final sorted = holder.sortedTodos;
    if (_showsAllDays || !holder.usesWeekdays) return sorted;
    final weekday = _weekday ?? store.todayWeekday;
    return sorted.where((todo) => todo.weekdays.contains(weekday)).toList();
  }

  void _selectWeekday(int weekday) => setState(() {
    _showsAllDays = false;
    _weekday = weekday == store.todayWeekday ? null : weekday;
  });

  /// 表示中の曜日に出ない TODO を保存したときは、消えたと思わせないように知らせる。
  @override
  void onTodoSaved(TodoItem todo) {
    if (_todosOfDay.contains(todo)) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '「${todo.name}」を保存しました。表示するのは「${weekdaysLabel(todo.weekdays)}」です',
          ),
          persist: false,
        ),
      );
  }

  /// 「未チェック」の表示中にチェックした TODO のID。
  ///
  /// すぐには隠さず、表示を切り替えるか、別のリストに切り替えるまで残す。
  final Set<String> _doneWhileFiltered = {};

  @override
  void didUpdateWidget(TodoListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.checklist.id != widget.checklist.id) {
      _doneWhileFiltered.clear();
      _weekday = null;
      _showsAllDays = false;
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
    for (final todo in _todosOfDay)
      if (!_showsToday ||
          !store.showUncheckedOnly ||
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
          case _ScreenAction.resetsDaily:
            widget.onToggleResetsDaily();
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
        CheckedPopupMenuItem(
          value: _ScreenAction.resetsDaily,
          checked: holder.resetsDaily,
          child: const Text('毎日チェックを自動で外す'),
        ),
      ],
    );
  }

  /// 名前の下に出す件数。今日の表示では、終わった数と残りの時間も出す。
  String _summaryOf(List<TodoItem> todos) {
    if (_showsAllDays && holder.usesWeekdays) {
      return 'すべての曜日 ${todoTotalLabel(todos)}';
    }
    if (!_showsToday) {
      return '${weekdayName(_weekday!)}曜日 ${todoTotalLabel(todos)}';
    }
    final done = todos.where((todo) => todo.isDone).length;
    final remaining = remainingMinutesOf(todos);
    return '$done / ${todos.length} 件 完了'
        '${remaining > 0 ? '　残り 約${formatDuration(remaining)}' : ''}';
  }

  /// 曜日を選ぶボタンと、「すべての曜日」のボタン。
  Widget _buildWeekdays(AppDesign design) {
    final selected = {if (!_showsAllDays) _weekday ?? store.todayWeekday};
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: WeekdayRow(
        selected: selected,
        today: store.todayWeekday,
        onTap: _selectWeekday,
      ),
    );
  }

  Widget _buildAllDaysButton(AppDesign design) {
    return Padding(
      padding: EdgeInsets.fromLTRB(_showsToday ? 0 : 16, 4, 16, 0),
      // 幅は固定にする。Web 版では、日本語フォントの読み込み前に測った幅だと文字が切れるため。
      child: SizedBox(
        width: 128,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: _showsAllDays ? design.onPrimary : design.cardInk,
            backgroundColor: _showsAllDays ? design.primary : design.card,
            side: BorderSide(color: design.frame ?? design.separator),
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          onPressed: () => setState(() => _showsAllDays = !_showsAllDays),
          child: const Text('すべての曜日', maxLines: 1),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    final todos = holder.todos;
    final todosOfDay = _todosOfDay;
    final visible = _visibleTodos;
    final doneCount = todos.where((todo) => todo.isDone).length;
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
                    _summaryOf(todosOfDay),
                    style: TextStyle(color: design.secondary),
                  ),
                ),
                if (holder.usesWeekdays) _buildWeekdays(design),
                Row(
                  children: [
                    if (_showsToday)
                      ViewFilterButton(
                        showUncheckedOnly: store.showUncheckedOnly,
                        onPressed: _toggleView,
                      ),
                    if (holder.usesWeekdays) _buildAllDaysButton(design),
                  ],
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
                    ? Center(
                        child: Text(
                          todosOfDay.isEmpty
                              ? 'この曜日のTODOはありません'
                              : '未チェックのものはありません',
                        ),
                      )
                    : buildTodoList(
                        visible,
                        counted: todosOfDay,
                        headerTrailing: _showsToday
                            ? todoProgressLabel
                            : todoTotalLabel,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
