import 'package:flutter/material.dart';

import 'daily_reset_choice.dart';

/// 「追加する」を押したときの結果。[checklistName] は、名前を変えないとき null。
/// [resetsDaily] は、新しいリストを作るときだけ意味がある。
typedef AddTemplateResult = ({String? checklistName, bool resetsDaily});

/// テンプレートから追加する持ち物を確認するダイアログ。
///
/// [suggestedName] を渡すと、チェックリスト名の入力欄を表示し、最初にその名前を入れておく。
/// キャンセルしたときは null を返す。
class AddTemplateDialog extends StatefulWidget {
  const AddTemplateDialog({
    super.key,
    required this.templateName,
    required this.itemNames,
    required this.skippedCount,
    this.suggestedName,
    this.confirmLabel = '追加する',
    this.unit = '個',
    this.asksDailyReset = false,
  });

  final String templateName;

  /// 追加する持ち物の名前。
  final List<String> itemNames;

  /// すでにあるため追加しない持ち物の数。
  final int skippedCount;

  final String? suggestedName;

  /// 確定ボタンの文字。
  final String confirmLabel;

  /// 数の単位。TODO のときは「件」にする。
  final String unit;

  /// 日付が変わったときのチェックの扱いを聞くかどうか。新しいリストを作るときに使う。
  final bool asksDailyReset;

  @override
  State<AddTemplateDialog> createState() => _AddTemplateDialogState();
}

class _AddTemplateDialogState extends State<AddTemplateDialog> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.suggestedName,
  );
  String? _errorText;
  bool _resetsDaily = false;

  bool get _asksName => widget.suggestedName != null;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_asksName) {
      Navigator.of(context).pop((checklistName: null, resetsDaily: false));
      return;
    }
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = '名前を入力してください');
      return;
    }
    Navigator.of(context).pop((checklistName: name, resetsDaily: _resetsDaily));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('「${widget.templateName}」テンプレート'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_asksName) ...[
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'チェックリストの名前',
                errorText: _errorText,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  tooltip: '名前を消す',
                  onPressed: _nameController.clear,
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 20),
          ],
          if (widget.asksDailyReset) ...[
            DailyResetChoice(
              value: _resetsDaily,
              onChanged: (value) => setState(() => _resetsDaily = value),
            ),
            const SizedBox(height: 20),
          ],
          Text(
            '次の ${widget.itemNames.length} ${widget.unit}を追加します。\n'
            '${widget.skippedCount > 0 ? '（すでにある ${widget.skippedCount} ${widget.unit}は追加しません）\n' : ''}'
            '\n${widget.itemNames.join('、')}',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        TextButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
