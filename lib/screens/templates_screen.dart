import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/packing_template.dart';
import '../widgets/name_dialog.dart';
import 'template_edit_screen.dart';

/// テンプレートの一覧画面。作成、名前変更、削除をし、タップで中身の編集画面を開く。
class TemplatesScreen extends StatelessWidget {
  const TemplatesScreen({super.key, required this.store});

  final AppStore store;

  void _openTemplate(BuildContext context, PackingTemplate template) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            TemplateEditScreen(store: store, template: template),
      ),
    );
  }

  Future<void> _addTemplate(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const NameDialog(
        title: '新しいテンプレート',
        confirmLabel: '作成',
        label: 'テンプレート名',
      ),
    );
    if (name == null || !context.mounted) return;

    final template = store.addTemplate(name);
    _openTemplate(context, template);
  }

  Future<void> _renameTemplate(
    BuildContext context,
    PackingTemplate template,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => NameDialog(
        title: 'テンプレートの名前を変更',
        confirmLabel: '保存',
        label: 'テンプレート名',
        initialName: template.name,
      ),
    );
    if (name == null) return;

    store.renameTemplate(template, name);
  }

  Future<void> _deleteTemplate(
    BuildContext context,
    PackingTemplate template,
  ) async {
    final confirmed = await confirmAction(
      context,
      title: 'テンプレートの削除',
      message:
          '「${template.name}」を削除します。'
          '中の持ち物 ${template.items.length} 個も削除され、元に戻せません。'
          'チェックリストに追加済みの持ち物は消えません。',
      confirmLabel: '削除する',
    );
    if (!confirmed) return;

    store.deleteTemplate(template);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final templates = store.templates;
        return Scaffold(
          appBar: AppBar(
            title: const Text('テンプレートの編集'),
            backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          ),
          body: templates.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'テンプレートはまだありません。\n＋ボタンで作成してください。',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 88),
                  children: [
                    for (final template in templates)
                      ListTile(
                        key: ValueKey(template.id),
                        title: Text(template.name),
                        subtitle: Text('${template.items.length} 個'),
                        onTap: () => _openTemplate(context, template),
                        trailing: PopupMenuButton<String>(
                          tooltip: 'メニュー',
                          onSelected: (action) {
                            if (action == 'rename') {
                              _renameTemplate(context, template);
                            } else {
                              _deleteTemplate(context, template);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'rename',
                              child: Text('名前を変更'),
                            ),
                            PopupMenuItem(value: 'delete', child: Text('削除')),
                          ],
                        ),
                      ),
                  ],
                ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _addTemplate(context),
            tooltip: 'テンプレートを作成',
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
