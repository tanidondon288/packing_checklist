import 'package:flutter/material.dart';

import '../models/checklist.dart';
import '../theme/app_design.dart';
import 'daily_reset_choice.dart';

/// [NewListDialog] で決めた内容。
typedef NewListResult = ({String name, ChecklistKind kind, bool resetsDaily});

/// 新しいリストかテンプレートの、種類（持ち物か TODO）と名前を決めるダイアログ。
///
/// キャンセルしたときは null を返す。
class NewListDialog extends StatefulWidget {
  const NewListDialog({
    super.key,
    this.title = '新しいリスト',
    this.label = '名前',
    this.asksDailyReset = true,
  });

  final String title;

  /// 名前の入力欄の説明。
  final String label;

  /// 日付が変わったときのチェックの扱いを聞くかどうか。テンプレートでは聞かない。
  final bool asksDailyReset;

  @override
  State<NewListDialog> createState() => _NewListDialogState();
}

class _NewListDialogState extends State<NewListDialog> {
  final TextEditingController _controller = TextEditingController();
  ChecklistKind _kind = ChecklistKind.packing;
  bool _resetsDaily = false;
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = '名前を入力してください');
      return;
    }
    Navigator.of(
      context,
    ).pop((name: name, kind: _kind, resetsDaily: _resetsDaily));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildKind(
              ChecklistKind.packing,
              Icons.luggage_outlined,
              '持ち物',
              'カテゴリごとに並べます',
            ),
            const SizedBox(height: 8),
            _buildKind(
              ChecklistKind.todo,
              Icons.schedule,
              'TODO',
              '時刻と目安時間を付けられます',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              decoration: InputDecoration(
                labelText: widget.label,
                errorText: _errorText,
              ),
              onSubmitted: (_) => _submit(),
            ),
            if (widget.asksDailyReset) ...[
              const SizedBox(height: 16),
              DailyResetChoice(
                value: _resetsDaily,
                onChanged: (value) => setState(() => _resetsDaily = value),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        TextButton(onPressed: _submit, child: const Text('作成')),
      ],
    );
  }

  Widget _buildKind(
    ChecklistKind kind,
    IconData icon,
    String label,
    String description,
  ) {
    final design = AppDesign.of(context);
    final selected = kind == _kind;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: design.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(design.menuRadius),
          side: BorderSide(
            color: selected ? design.primary : design.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: ListTile(
          leading: Icon(icon),
          title: Text(label),
          subtitle: Text(
            description,
            style: TextStyle(fontSize: 12, color: design.cardSecondary),
          ),
          trailing: selected ? Icon(Icons.check, color: design.primary) : null,
          onTap: () => setState(() => _kind = kind),
        ),
      ),
    );
  }
}
