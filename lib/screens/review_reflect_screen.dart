import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/checklist.dart';
import '../models/packing_template.dart';
import '../models/trip_review.dart';
import '../theme/app_design.dart';
import '../widgets/grouped_item_list.dart';
import 'review_edit_screen.dart';

/// 振り返りの結果を、テンプレートに反映する画面。
///
/// 足りなかった物は追加、使わなかった物は削除の候補として並べ、選んだ物だけを反映する。
/// 使わなくても持って行きたい物があるので、削除は最初は選んでおかない。
class ReviewReflectScreen extends StatefulWidget {
  const ReviewReflectScreen({
    super.key,
    required this.store,
    required this.review,
    this.cancelLabel = 'キャンセル',
  });

  final AppStore store;
  final TripReview review;

  /// 反映せずに閉じるボタンの文字。
  final String cancelLabel;

  @override
  State<ReviewReflectScreen> createState() => _ReviewReflectScreenState();
}

class _ReviewReflectScreenState extends State<ReviewReflectScreen> {
  AppStore get _store => widget.store;

  late PackingTemplate? _template = _store.suggestedTemplateFor(widget.review);
  late final Set<ReviewItem> _selectedToAdd = widget.review.missing.toSet();
  final Set<ReviewItem> _selectedToRemove = {};

  void _apply(
    PackingTemplate template,
    List<ReviewItem> add,
    List<ReviewItem> remove,
  ) {
    final before = _store.applyToTemplate(template, add: add, remove: remove);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '「${template.name}」に反映しました（追加 ${add.length}・削除 ${remove.length}）',
          ),
          persist: false,
          action: SnackBarAction(
            label: '元に戻す',
            onPressed: () => _store.restoreTemplateContents(template, before),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    final template = _template;
    final toAdd = template == null
        ? const <ReviewItem>[]
        : _store.itemsToAdd(widget.review, template);
    final toRemove = template == null
        ? const <ReviewItem>[]
        : _store.itemsToRemove(widget.review, template);
    final add = toAdd.where(_selectedToAdd.contains).toList();
    final remove = toRemove.where(_selectedToRemove.contains).toList();
    final canApply = add.isNotEmpty || remove.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('テンプレートに反映')),
      body: DesignBackground(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            const ReviewSectionTitle('反映するテンプレート'),
            CardSegment(
              isFirst: true,
              isLast: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: DropdownButton<PackingTemplate>(
                  key: const ValueKey('reflect-template'),
                  value: template,
                  hint: const Text('選んでください'),
                  isExpanded: true,
                  underline: const SizedBox.shrink(),
                  dropdownColor: design.card,
                  items: [
                    for (final template in _store.templatesOf(
                      ChecklistKind.packing,
                    ))
                      DropdownMenuItem(
                        value: template,
                        child: Text(
                          template.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (template) => setState(() {
                    _template = template;
                    // 別のテンプレートで選んだ削除を、引き継がない。
                    _selectedToRemove.clear();
                  }),
                ),
              ),
            ),
            if (template != null) ...[
              ..._buildSection(
                title: '追加する物（足りなかった物）',
                emptyText: '追加できる物はありません。足りなかった物がないか、すべてテンプレートに入っています。',
                items: toAdd,
                selected: _selectedToAdd,
              ),
              ..._buildSection(
                title: '削除する物（使わなかった物）',
                note: '次から持って行かない物だけを選んでください。',
                emptyText: '削除できる物はありません。使わなかった物がないか、テンプレートに入っていません。',
                items: toRemove,
                selected: _selectedToRemove,
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(widget.cancelLabel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: canApply
                          ? () => _apply(template!, add, remove)
                          : null,
                      child: const Text('反映する'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSection({
    required String title,
    String? note,
    required String emptyText,
    required List<ReviewItem> items,
    required Set<ReviewItem> selected,
  }) {
    final text = items.isEmpty ? emptyText : note;
    return [
      ReviewSectionTitle(title),
      if (text != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            text,
            style: TextStyle(
              color: AppDesign.of(context).secondary,
              fontSize: 13,
            ),
          ),
        ),
      for (final item in items)
        CardSegment(
          isFirst: item == items.first,
          isLast: item == items.last,
          child: CheckboxListTile(
            contentPadding: const EdgeInsets.only(left: 4, right: 16),
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(item.name),
            value: selected.contains(item),
            onChanged: (value) => setState(() {
              if (value ?? false) {
                selected.add(item);
              } else {
                selected.remove(item);
              }
            }),
          ),
        ),
    ];
  }
}
