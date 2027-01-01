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

/// TODO のリスト [checklist] を表示する画面。時刻のあるものを時刻順に並べる。
///
/// チェックボックスで完了、名前のタップで名前の編集、時刻か目安時間のタップで
/// すべての内容の編集ができる。左スワイプでは「編集」と「削除」を出す。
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
      builder: (context) => const TodoDialog(),
    );
    if (result == null) return;

    store.addTodo(
      checklist,
      name: result.name,
      startMinute: result.startMinute,
      durationMinutes: result.durationMinutes,
    );
  }

  Future<void> _edit(BuildContext context, TodoItem todo) async {
    final result = await showDialog<TodoDialogResult>(
      context: context,
      builder: (context) => TodoDialog(initial: todo),
    );
    if (result == null) return;

    store.updateTodo(
      todo,
      name: result.name,
      startMinute: result.startMinute,
      durationMinutes: result.durationMinutes,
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
                  : ListView(
                      // 最後の行が＋ボタンに隠れないよう、下に余白を取る。
                      padding: const EdgeInsets.only(bottom: 88),
                      children: [
                        ..._buildSection(context, '時刻あり', checklist.timedTodos),
                        ..._buildSection(
                          context,
                          '時刻なし',
                          checklist.untimedTodos,
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSection(
    BuildContext context,
    String title,
    List<TodoItem> todos,
  ) {
    if (todos.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 12,
            color: AppDesign.of(context).secondary,
          ),
        ),
      ),
      for (final todo in todos)
        CardSegment(
          key: ValueKey(todo.id),
          isFirst: todo == todos.first,
          isLast: todo == todos.last,
          child: SwipeActionRow(
            actions: [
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
            ],
            child: _buildTile(context, todo),
          ),
        ),
    ];
  }

  Widget _buildTile(BuildContext context, TodoItem todo) {
    final design = AppDesign.of(context);
    final startMinute = todo.startMinute;
    final duration = todo.durationMinutes;

    /// タップすると編集のダイアログを開く文字（時刻と目安時間）。
    Widget editable(String text, TextStyle style) => InkWell(
      onTap: () => _edit(context, todo),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(text, style: style),
      ),
    );

    return ListTile(
      contentPadding: const EdgeInsets.only(left: 4, right: 16),
      horizontalTitleGap: 8,
      leading: Checkbox(
        value: todo.isDone,
        onChanged: (value) => store.setTodoDone(todo, value ?? false),
      ),
      title: Row(
        children: [
          SizedBox(
            width: 52,
            child: startMinute == null
                ? null
                : editable(
                    formatStartMinute(startMinute),
                    TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: todo.isDone
                          ? design.cardSecondary
                          : design.cardInk,
                    ),
                  ),
          ),
          Expanded(
            child: InlineNameEditor(
              name: todo.name,
              hintText: 'やること',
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
      trailing: duration == null
          ? null
          : editable(
              formatDuration(duration),
              TextStyle(fontSize: 13, color: design.cardSecondary),
            ),
    );
  }
}
