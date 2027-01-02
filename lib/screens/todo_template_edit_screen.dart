import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/packing_template.dart';
import '../models/todo_item.dart';
import '../theme/app_design.dart';
import '../widgets/name_dialog.dart';
import '../widgets/todo_editing.dart';

/// TODO のテンプレート1つの中身を編集する画面。行の使い方は TODO のリストと同じ。
class TodoTemplateEditScreen extends StatefulWidget {
  const TodoTemplateEditScreen({
    super.key,
    required this.store,
    required this.template,
  });

  final AppStore store;
  final PackingTemplate template;

  @override
  State<TodoTemplateEditScreen> createState() => _TodoTemplateEditScreenState();
}

/// 画面右上の「⋮」メニューの選択肢。
enum _ScreenAction { rename, select }

class _TodoTemplateEditScreenState extends State<TodoTemplateEditScreen>
    with TodoEditing {
  @override
  AppStore get store => widget.store;

  @override
  PackingTemplate get holder => widget.template;

  Future<void> _rename() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => NameDialog(
        title: 'テンプレートの名前を変更',
        confirmLabel: '保存',
        label: 'テンプレート名',
        initialName: holder.name,
      ),
    );
    if (name == null) return;

    store.renameTemplate(holder, name);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final todos = holder.sortedTodos;
        return PopScope(
          // 選択モード中の戻る操作では、画面を閉じずに選択モードを終える。
          canPop: !isSelecting,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) stopSelecting();
          },
          child: Scaffold(
            appBar: isSelecting
                ? buildSelectionAppBar(todos)
                : AppBar(
                    title: Text(holder.name),
                    actions: [
                      PopupMenuButton<_ScreenAction>(
                        tooltip: 'その他の操作',
                        onSelected: (action) {
                          switch (action) {
                            case _ScreenAction.rename:
                              _rename();
                            case _ScreenAction.select:
                              startSelecting();
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: _ScreenAction.rename,
                            child: Text('テンプレート名を変更'),
                          ),
                          PopupMenuItem(
                            value: _ScreenAction.select,
                            enabled: todos.isNotEmpty,
                            child: const Text('選択（削除・カテゴリ変更）'),
                          ),
                        ],
                      ),
                    ],
                  ),
            bottomNavigationBar: isSelecting ? buildSelectionBottomBar() : null,
            floatingActionButton: isSelecting
                ? null
                : FloatingActionButton(
                    onPressed: addTodo,
                    tooltip: 'TODOを追加',
                    child: const Icon(Icons.add),
                  ),
            body: DesignBackground(
              child: todos.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'このテンプレートにはTODOがありません。\n＋ボタンで追加してください。',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : buildTodoList(
                      todos,
                      counted: todos,
                      headerTrailing: todoTotalLabel,
                    ),
            ),
          ),
        );
      },
    );
  }
}
