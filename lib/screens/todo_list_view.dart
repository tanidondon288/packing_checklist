import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/checklist.dart';
import '../models/todo_item.dart';
import '../theme/app_design.dart';
import '../widgets/grouped_item_list.dart';
import '../widgets/inline_name_editor.dart';
import '../widgets/name_dialog.dart';
import '../widgets/swipe_action_row.dart';
import '../widgets/todo_dialog.dart';

/// TODO のリスト [checklist] を表示する画面。カテゴリごとに分け、その中を時刻順に並べる。
///
/// チェックボックスで完了、名前のタップで名前の編集、それ以外の場所のタップで
/// すべての内容の編集ができる。長押しで順番を変えられる。左スワイプでは「編集」と「削除」を出す。
class TodoListView extends StatelessWidget {
  const TodoListView({
    super.key,
    required this.store,
    required this.checklist,
    required this.drawer,
  });

  final AppStore store;
  final Checklist checklist;

  /// 左のメニュー。持ち物リストと同じものを使う。
  final Widget drawer;

  Future<void> _add(BuildContext context) async {
    final result = await showDialog<TodoDialogResult>(
      context: context,
      builder: (context) => TodoDialog(
        categories: store.categories,
        initialCategoryId: store.defaultCategoryId,
      ),
    );
    if (result == null) return;

    store.addTodo(
      checklist,
      name: result.name,
      startMinute: result.startMinute,
      endMinute: result.endMinute,
      durationMinutes: result.durationMinutes,
      categoryId: result.categoryId,
    );
  }

  Future<void> _edit(BuildContext context, TodoItem todo) async {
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
      categoryId: result.categoryId,
    );
  }

  /// 確認せずに削除し、しばらくの間「元に戻す」で戻せるようにする。
  void _deleteWithUndo(BuildContext context, TodoItem todo) {
    final index = store.deleteTodo(checklist, todo);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('「${todo.name}」を削除しました'),
          persist: false,
          action: SnackBarAction(
            label: '元に戻す',
            onPressed: () => store.restoreTodo(checklist, todo, index),
          ),
        ),
      );
  }

  /// 長押しで動かした TODO を移す。時刻順に戻ったときは、その理由を知らせる。
  void _move(BuildContext context, TodoItem todo, ItemMove<TodoItem> to) {
    final placed = store.moveTodo(
      checklist,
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

  Future<void> _uncheckAll(BuildContext context, int doneCount) async {
    final confirmed = await confirmAction(
      context,
      title: 'チェックの一括解除',
      message: '$doneCount 件のチェックをすべて外します。よろしいですか？',
      confirmLabel: '解除する',
    );
    if (confirmed) store.uncheckAllTodos(checklist);
  }

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    final todos = checklist.todos;
    final doneCount = todos.where((todo) => todo.isDone).length;
    final remaining = checklist.remainingMinutes;
    return Scaffold(
      appBar: AppBar(
        actions: [
          PopupMenuButton<void>(
            tooltip: 'その他の操作',
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: doneCount > 0,
                onTap: () => _uncheckAll(context, doneCount),
                child: const Text('チェックを一括解除'),
              ),
            ],
          ),
        ],
      ),
      drawer: drawer,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _add(context),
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
                checklist.name,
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
            if (todos.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  '$doneCount / ${todos.length} 件 完了'
                  '${remaining > 0 ? '　残り 約${formatDuration(remaining)}' : ''}',
                  style: TextStyle(color: design.secondary),
                ),
              ),
            Expanded(
              child: todos.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'TODOはまだありません。\n＋ボタンで追加してください。',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: design.secondary),
                        ),
                      ),
                    )
                  : GroupedItemList<TodoItem>(
                      categories: store.categories,
                      defaultCategoryId: store.defaultCategoryId,
                      items: checklist.sortedTodos,
                      headerTrailing: (category) {
                        final inCategory = todos.where(
                          (todo) => todo.categoryId == category.id,
                        );
                        final done = inCategory.where((todo) => todo.isDone);
                        return '${done.length} / ${inCategory.length}';
                      },
                      onMove: (todo, to) => _move(context, todo, to),
                      itemBuilder: _buildTile,
                      swipeActions: (todo) => _swipeActions(context, todo),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  List<SwipeAction> _swipeActions(BuildContext context, TodoItem todo) => [
    SwipeAction(
      label: '編集',
      icon: Icons.edit_outlined,
      color: AppDesign.of(context).cardSecondary,
      onPressed: () => _edit(context, todo),
    ),
    SwipeAction(
      label: '削除',
      icon: Icons.delete_outline,
      color: Theme.of(context).colorScheme.error,
      onPressed: () => _deleteWithUndo(context, todo),
    ),
  ];

  Widget _buildTile(BuildContext context, TodoItem todo) {
    final design = AppDesign.of(context);
    final start = todo.startMinute;
    final end = todo.endMinute;
    final duration = todo.estimatedMinutes;
    final timeColor = todo.isDone ? design.cardSecondary : design.cardInk;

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
      contentPadding: const EdgeInsets.only(left: 4),
      onTap: () => _edit(context, todo),
      horizontalTitleGap: 8,
      leading: Checkbox(
        value: todo.isDone,
        onChanged: (value) => store.setTodoDone(todo, value ?? false),
      ),
      title: Row(
        children: [
          SizedBox(width: 58, child: Text.rich(time)),
          Expanded(
            child: InlineNameEditor(
              name: todo.name,
              hintText: 'やること',
              fillsWidth: false,
              style: todo.isDone
                  ? TextStyle(
                      decoration: TextDecoration.lineThrough,
                      color: design.cardSecondary,
                    )
                  : null,
              onChanged: (name) => store.renameTodo(todo, name),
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
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: '内容を編集',
            onPressed: () => _edit(context, todo),
          ),
        ],
      ),
    );
  }
}
