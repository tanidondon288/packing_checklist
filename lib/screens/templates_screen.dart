import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/checklist.dart';
import '../models/packing_template.dart';
import '../theme/app_design.dart';
import '../widgets/grouped_item_list.dart';
import '../widgets/inline_name_editor.dart';
import '../widgets/name_dialog.dart';
import '../widgets/new_list_dialog.dart';
import '../widgets/selection_mode.dart';
import 'template_edit_screen.dart';
import 'template_review_screen.dart';
import 'todo_template_edit_screen.dart';

/// テンプレートの一覧画面。
///
/// 名前のタップで名前を変更し、それ以外の場所か「＞」で中身の編集画面を開く。
/// 旅行の記録から見直せるテンプレートには「見直し」のボタンを出す。
/// 長押しで並び替え、右上の「⋮」→「選択」で削除する。
class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  AppStore get _store => widget.store;

  /// 選択モード中なら true。
  bool _isSelecting = false;

  /// 選択モードで選んだテンプレートのID。
  final Set<String> _selectedIds = {};

  void _openTemplate(PackingTemplate template) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => template.kind == ChecklistKind.todo
            ? TodoTemplateEditScreen(store: _store, template: template)
            : TemplateEditScreen(store: _store, template: template),
      ),
    );
  }

  void _openReview(PackingTemplate template) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            TemplateReviewScreen(store: _store, template: template),
      ),
    );
  }

  Future<void> _addTemplate() async {
    final result = await showDialog<NewListResult>(
      context: context,
      builder: (context) => const NewListDialog(
        title: '新しいテンプレート',
        label: 'テンプレート名',
        asksDailyReset: false,
      ),
    );
    if (result == null || !mounted) return;

    final template = _store.addTemplate(result.name, kind: result.kind);
    _openTemplate(template);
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

  void _toggleSelected(PackingTemplate template, bool selected) {
    setState(() {
      if (selected) {
        _selectedIds.add(template.id);
      } else {
        _selectedIds.remove(template.id);
      }
    });
  }

  Future<void> _deleteSelected() async {
    final selected = _store.templates
        .where((template) => _selectedIds.contains(template.id))
        .toList();
    final confirmed = await confirmAction(
      context,
      title: 'テンプレートの削除',
      message:
          '選んだ ${selected.length} 個のテンプレートを、中身ごと削除します。'
          '元に戻せません。リストに追加済みのものは消えません。よろしいですか？',
      confirmLabel: '削除する',
    );
    if (!confirmed) return;

    _store.deleteTemplates(selected);
    _stopSelecting();
  }

  // ---------- 画面 ----------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final templates = _store.templates;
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
                    selectableCount: templates.length,
                    onClose: _stopSelecting,
                    onSelectAll: () => setState(() {
                      _selectedIds.addAll(templates.map((t) => t.id));
                    }),
                    onClearAll: () => setState(_selectedIds.clear),
                  )
                : AppBar(
                    title: const Text('テンプレートの編集'),
                    actions: [
                      PopupMenuButton<String>(
                        tooltip: 'その他の操作',
                        onSelected: (_) => _startSelecting(),
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'select',
                            enabled: templates.isNotEmpty,
                            child: const Text('選択（削除）'),
                          ),
                        ],
                      ),
                    ],
                  ),
            body: DesignBackground(
              child: templates.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'テンプレートはまだありません。\n＋ボタンで作成してください。',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.only(bottom: 88),
                      // 並び替えは行の長押しで行う。標準のつまみは出さない。
                      buildDefaultDragHandles: false,
                      header: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Text(
                          _isSelecting
                              ? '削除するテンプレートを選んでください。'
                              : '名前をタップすると名前を変更、それ以外の場所か「＞」で中身を編集できます。'
                                    '長押しすると並び順を変えられます。',
                        ),
                      ),
                      itemCount: templates.length,
                      itemBuilder: (context, index) {
                        final template = templates[index];
                        final tile = CardSegment(
                          isFirst: index == 0,
                          isLast: index == templates.length - 1,
                          dividerIndent: 16,
                          child: _buildTile(template),
                        );
                        return _isSelecting
                            ? KeyedSubtree(
                                key: ValueKey(template.id),
                                child: tile,
                              )
                            : QuickLongPressDragListener(
                                key: ValueKey(template.id),
                                index: index,
                                child: tile,
                              );
                      },
                      onReorder: _store.reorderTemplates,
                    ),
            ),
            floatingActionButton: _isSelecting
                ? null
                : FloatingActionButton(
                    onPressed: _addTemplate,
                    tooltip: 'テンプレートを作成',
                    child: const Icon(Icons.add),
                  ),
            bottomNavigationBar: _isSelecting
                ? selectionBottomBar(
                    actions: [
                      selectionDeleteButton(
                        context,
                        enabled: _selectedIds.isNotEmpty,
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

  Widget _buildTile(PackingTemplate template) {
    final subtitle = Text(
      template.kind == ChecklistKind.todo
          ? 'TODO ${template.lengthLabel}'
          : template.lengthLabel,
    );

    if (_isSelecting) {
      final selected = _selectedIds.contains(template.id);
      return ListTile(
        leading: SelectionCheckbox(
          selected: selected,
          onChanged: (value) => _toggleSelected(template, value),
        ),
        title: Text(template.name),
        subtitle: subtitle,
        onTap: () => _toggleSelected(template, !selected),
      );
    }

    final improvementCount = _store.improvementsOf(template).length;

    // 名前のタップは名前の変更。行のそれ以外の場所と「＞」は中身の編集を開く。
    return ListTile(
      title: InlineNameEditor(
        name: template.name,
        hintText: 'テンプレート名',
        onChanged: (name) => _store.renameTemplate(template, name),
      ),
      subtitle: subtitle,
      onTap: () => _openTemplate(template),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (improvementCount > 0)
            // 幅は固定にする。Web 版では、日本語フォントの読み込み前に測った幅だと
            // 文字が切れるため。
            SizedBox(
              width: 96,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  textStyle: const TextStyle(fontSize: 13),
                ),
                onPressed: () => _openReview(template),
                child: Text('見直し $improvementCount件', maxLines: 1),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: '中身を編集',
            onPressed: () => _openTemplate(template),
          ),
        ],
      ),
    );
  }
}
