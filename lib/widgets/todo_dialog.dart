import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/todo_item.dart';

/// [TodoDialog] で入力した内容。
typedef TodoDialogResult = ({
  String name,
  int? startMinute,
  int? durationMinutes,
});

/// TODO の内容、時刻、目安時間を入力するダイアログ。追加と編集の両方で使う。
class TodoDialog extends StatefulWidget {
  const TodoDialog({super.key, this.initial});

  /// 編集する TODO。追加のときは null。
  final TodoItem? initial;

  @override
  State<TodoDialog> createState() => _TodoDialogState();
}

class _TodoDialogState extends State<TodoDialog> {
  /// ボタンで選べる目安時間（分）。ほかの長さは、分の数を入力する。
  static const List<int> _durations = [5, 10, 15, 30, 60, 90, 120];

  late final TextEditingController _nameController = TextEditingController(
    text: widget.initial?.name,
  );
  late final TextEditingController _durationController = TextEditingController(
    text: widget.initial?.durationMinutes?.toString(),
  );
  late int? _startMinute = widget.initial?.startMinute;
  String? _nameError;

  /// 入力した目安時間。空欄と 0 は「なし」として扱う。
  int? get _durationMinutes {
    final minutes = int.tryParse(_durationController.text);
    return minutes == 0 ? null : minutes;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final current = _startMinute;
    final picked = await showTimePicker(
      context: context,
      initialTime: current == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay(hour: current ~/ 60, minute: current % 60),
      helpText: '時刻を選ぶ',
      cancelText: 'キャンセル',
      confirmText: '決定',
      hourLabelText: '時',
      minuteLabelText: '分',
      errorInvalidText: '正しい時刻を入力してください',
      // 午前・午後ではなく、0〜23時で選ぶ。
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _startMinute = picked.hour * 60 + picked.minute);
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'やることを入力してください');
      return;
    }
    Navigator.of(context).pop((
      name: name,
      startMinute: _startMinute,
      durationMinutes: _durationMinutes,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.initial == null;
    final startMinute = _startMinute;
    final labelStyle = Theme.of(context).textTheme.labelLarge;
    return AlertDialog(
      title: Text(isNew ? 'TODOを追加' : 'TODOを編集'),
      scrollable: true,
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const ValueKey('todo-name'),
              controller: _nameController,
              autofocus: isNew,
              decoration: InputDecoration(
                labelText: 'やること',
                errorText: _nameError,
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 16),
            Text('時刻（なくてもよい）', style: labelStyle),
            const SizedBox(height: 4),
            Row(
              children: [
                // 幅は固定にする。Web 版では、フォントの読み込み前に測った幅だと文字が切れるため。
                SizedBox(
                  width: 140,
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule, size: 18),
                    label: Text(
                      startMinute == null
                          ? '選ぶ'
                          : formatStartMinute(startMinute),
                    ),
                  ),
                ),
                if (startMinute != null)
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: '時刻をなしにする',
                    onPressed: () => setState(() => _startMinute = null),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('目安時間（なくてもよい）', style: labelStyle),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('なし'),
                  showCheckmark: false,
                  selected: _durationMinutes == null,
                  onSelected: (_) => setState(_durationController.clear),
                ),
                for (final minutes in _durations)
                  ChoiceChip(
                    label: Text(formatDuration(minutes)),
                    showCheckmark: false,
                    selected: _durationMinutes == minutes,
                    onSelected: (_) =>
                        setState(() => _durationController.text = '$minutes'),
                  ),
              ],
            ),
            SizedBox(
              width: 140,
              child: TextField(
                key: const ValueKey('todo-duration'),
                controller: _durationController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                decoration: const InputDecoration(
                  labelText: 'ほかの長さ',
                  suffixText: '分',
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        TextButton(onPressed: _submit, child: Text(isNew ? '追加' : '保存')),
      ],
    );
  }
}
