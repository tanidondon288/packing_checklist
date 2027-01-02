import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/todo_item.dart';
import '../models/weekdays.dart';
import '../theme/app_design.dart';
import 'grouped_item_list.dart';
import 'inline_name_editor.dart';
import 'name_dialog.dart';
import 'selection_mode.dart';
import 'swipe_action_row.dart';
import 'todo_dialog.dart';

/// TODO を並べて編集する画面の共通部分。TODO のリストと、TODO のテンプレートで使う。
///
/// 行の表示、追加、編集、削除、並び替えと、選択モード（まとめて削除・カテゴリ変更）を受け持つ。
mixin TodoEditing<W extends StatefulWidget> on State<W> {
  AppStore get store;

  /// 編集する TODO を持つもの（リストかテンプレート）。
  TodoHolder get holder;

  /// 完了のチェックを変えたときの処理。null ならチェックボックスを出さない（テンプレート）。
  void Function(TodoItem todo, bool isDone)? get onDoneChanged => null;

  /// 追加か編集を終えたときに呼ぶ。
  void onTodoSaved(TodoItem todo) {}

  /// 選択モード中なら true。
  bool isSelecting = false;

  /// 選択モードで選んだ TODO のID。
  final Set<String> _selectedIds = {};

  // ---------- 追加・編集・並び替え ----------

  Future<void> addTodo() async {
    final result = await showDialog<TodoDialogResult>(
      context: context,
      builder: (context) => TodoDialog(
        categories: store.categories,
        initialCategoryId: store.defaultCategoryId,
      ),
    );
    if (result == null) return;

    store.addTodo(
      holder,
      name: result.name,
      startMinute: result.startMinute,
      endMinute: result.endMinute,
      durationMinutes: result.durationMinutes,
      weekdays: result.weekdays,
      categoryId: result.categoryId,
    );
    if (mounted) onTodoSaved(holder.todos.last);
  }

  Future<void> editTodo(TodoItem todo) async {
    final result = await showDialog<TodoDialogResult>(
      context: context,
      builder: (context) => TodoDialog(
        initial: todo,
        categories: store.categories,
        initialCategoryId: todo.categoryId,
      ),
    );
    if (result == null) return;

    store.updateTodo(
      todo,
      name: result.name,
      startMinute: result.startMinute,
      endMinute: result.endMinute,
      durationMinutes: result.durationMinutes,
      weekdays: result.weekdays,
      categoryId: result.categoryId,
    );
    if (mounted) onTodoSaved(todo);
  }

  /// 確認せずに削除し、しばらくの間「元に戻す」で戻せるようにする。
  void _deleteWithUndo(TodoItem todo) {
    final index = store.deleteTodo(holder, todo);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('「${todo.name}」を削除しました'),
          persist: false,
          action: SnackBarAction(
            label: '元に戻す',
            onPressed: () => store.restoreTodo(holder, todo, index),
          ),
        ),
      );
  }

  /// 長押しで動かした TODO を移す。時刻順に戻ったときは、その理由を知らせる。
  void moveTodo(TodoItem todo, ItemMove<TodoItem> to) {
    final placed = store.moveTodo(
      holder,
      todo,
      to.categoryId,
      after: to.after,
      before: to.before,
    );
    if (placed) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('時刻の順に並べました。順番を変えられるのは、同じ時刻か、時刻のないものどうしです。'),
          persist: false,
        ),
      );
  }

  // ---------- 選択モード ----------

  void startSelecting() {
    setState(() {
      isSelecting = true;
      _selectedIds.clear();
    });
  }

  void stopSelecting() {
    setState(() {
      isSelecting = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelected(TodoItem todo, bool selected) {
    setState(() {
      if (selected) {
        _selectedIds.add(todo.id);
      } else {
        _selectedIds.remove(todo.id);
      }
    });
  }

  List<TodoItem> get _selectedTodos =>
      holder.todos.where((todo) => _selectedIds.contains(todo.id)).toList();

  Future<void> _deleteSelected() async {
    final selected = _selectedTodos;
    final confirmed = await confirmAction(
      context,
      title: 'TODOの削除',
      message: '選んだ ${selected.length} 件のTODOを削除します。元に戻せません。よろしいですか？',
      confirmLabel: '削除する',
    );
    if (!confirmed) return;

    store.deleteTodos(holder, selected);
    stopSelecting();
  }

  Future<void> _changeSelectedCategory() async {
    final selected = _selectedTodos;
    final category = await pickCategory(
      context,
      store.categories,
      title: '${selected.length} 件のカテゴリを変更',
    );
    if (category == null) return;

    store.changeTodosCategory(holder, selected, category.id);
    stopSelecting();
  }

  /// 選択モードの上のバー。[visible] は「すべて選択」で選ぶ、表示中の TODO。
  AppBar buildSelectionAppBar(List<TodoItem> visible) => selectionAppBar(
    context,
    selectedCount: _selectedIds.length,
    selectableCount: visible.length,
    onClose: stopSelecting,
    onSelectAll: () =>
        setState(() => _selectedIds.addAll(visible.map((todo) => todo.id))),
    onClearAll: () => setState(_selectedIds.clear),
  );

  /// 選択モードの下のバー。
  Widget buildSelectionBottomBar() => selectionBottomBar(
    actions: [
      OutlinedButton(
        onPressed: _selectedIds.isEmpty ? null : _changeSelectedCategory,
        child: const Text('カテゴリを変更'),
      ),
      selectionDeleteButton(
        context,
        enabled: _selectedIds.isNotEmpty,
        onPressed: _deleteSelected,
      ),
    ],
  );

  // ---------- 表示 ----------

  /// [visible] をカテゴリごとに並べた一覧。見出しの右には [headerTrailing] を出す。
  ///
  /// 見出しの件数は [counted] から数える。「未チェック」の表示で隠した TODO も含める。
  Widget buildTodoList(
    List<TodoItem> visible, {
    required List<TodoItem> counted,
    required String Function(Iterable<TodoItem> inCategory) headerTrailing,
  }) => GroupedItemList<TodoItem>(
    categories: store.categories,
    defaultCategoryId: store.defaultCategoryId,
    items: visible,
    reorderable: !isSelecting,
    headerTrailing: (category) =>
        headerTrailing(counted.where((todo) => todo.categoryId == category.id)),
    onMove: moveTodo,
    itemBuilder: buildTodoTile,
    swipeActions: todoSwipeActions,
  );

  List<SwipeAction> todoSwipeActions(TodoItem todo) => [
    SwipeAction(
      label: '編集',
      icon: Icons.edit_outlined,
      color: AppDesign.of(context).cardSecondary,
      onPressed: () => editTodo(todo),
    ),
    SwipeAction(
      label: '削除',
      icon: Icons.delete_outline,
      color: Theme.of(context).colorScheme.error,
      onPressed: () => _deleteWithUndo(todo),
    ),
  ];

  Widget buildTodoTile(BuildContext context, TodoItem todo) {
    final design = AppDesign.of(context);
    final selected = _selectedIds.contains(todo.id);
    final onDoneChanged = this.onDoneChanged;
    // 完了のチェックを出さない表示では、終わった見た目にもしない。
    final showsDone = onDoneChanged != null && todo.isDone;
    final nameStyle = showsDone
        ? TextStyle(
            decoration: TextDecoration.lineThrough,
            color: design.cardSecondary,
          )
        : null;
    final start = todo.startMinute;
    final end = todo.endMinute;
    final duration = todo.estimatedMinutes;
    final timeColor = showsDone ? design.cardSecondary : design.cardInk;

    // 開始は大きく、終了はその下に「〜9:00」と小さく出す。
    final time = TextSpan(
      children: [
        if (start != null)
          TextSpan(
            text: formatMinute(start),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: timeColor,
            ),
          ),
        if (start != null && end != null) const TextSpan(text: '\n'),
        if (end != null)
          TextSpan(
            text: '〜${formatMinute(end)}',
            style: TextStyle(fontSize: 13, color: timeColor),
          ),
      ],
    );

    // 名前のタップは名前の変更。行のそれ以外の場所と「＞」は編集のダイアログを開く。
    return ListTile(
      contentPadding: EdgeInsets.only(
        left: isSelecting || onDoneChanged != null ? 4 : 16,
        right: isSelecting ? 16 : 0,
      ),
      onTap: isSelecting
          ? () => _toggleSelected(todo, !selected)
          : () => editTodo(todo),
      horizontalTitleGap: 8,
      leading: isSelecting
          ? SelectionCheckbox(
              selected: selected,
              onChanged: (value) => _toggleSelected(todo, value),
            )
          : onDoneChanged == null
          ? null
          : Checkbox(
              value: todo.isDone,
              onChanged: (value) => onDoneChanged(todo, value ?? false),
            ),
      title: Row(
        children: [
          SizedBox(width: 58, child: Text.rich(time)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                isSelecting
                    ? Text(todo.name, style: nameStyle)
                    : InlineNameEditor(
                        name: todo.name,
                        hintText: 'やること',
                        fillsWidth: false,
                        style: nameStyle,
                        onChanged: (name) => store.renameTodo(todo, name),
                      ),
                if (holder.usesWeekdays)
                  Text(
                    weekdaysLabel(todo.weekdays),
                    style: TextStyle(fontSize: 12, color: design.cardSecondary),
                  ),
              ],
            ),
          ),
        ],
      ),
      // 名前の長さや目安時間の有無に関係なく、右端に押せる場所をいつも残す。
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (duration != null)
            Text(
              formatDuration(duration),
              style: TextStyle(fontSize: 13, color: design.cardSecondary),
            ),
          if (!isSelecting)
            IconButton(
              icon: const Icon(Icons.chevron_right),
              tooltip: '内容を編集',
              onPressed: () => editTodo(todo),
            ),
        ],
      ),
    );
  }
}
