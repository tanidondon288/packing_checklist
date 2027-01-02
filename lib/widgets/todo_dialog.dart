import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/item_category.dart';
import '../models/todo_item.dart';
import '../models/weekdays.dart';
import '../theme/app_design.dart';
import 'weekday_picker.dart';

/// [TodoDialog] で入力した内容。
typedef TodoDialogResult = ({
  String name,
  int? startMinute,
  int? endMinute,
  int? durationMinutes,
  Set<int> weekdays,
  String categoryId,
});

/// TODO の内容、カテゴリ、曜日、時刻、目安時間を入力するダイアログ。追加と編集の両方で使う。
class TodoDialog extends StatefulWidget {
  const TodoDialog({
    super.key,
    this.initial,
    required this.categories,
    required this.initialCategoryId,
  });

  /// 編集する TODO。追加のときは null。
  final TodoItem? initial;

  final List<ItemCategory> categories;
  final String initialCategoryId;

  @override
  State<TodoDialog> createState() => _TodoDialogState();
}

class _TodoDialogState extends State<TodoDialog> {
  /// ボタンで選べる目安時間（分）。ほかの長さは、時間と分の数を入力する。
  static const List<int> _durations = [5, 10, 15, 30, 60, 90, 120];

  late final TextEditingController _nameController = TextEditingController(
    text: widget.initial?.name,
  );
  final TextEditingController _hoursController = TextEditingController();
  final TextEditingController _minutesController = TextEditingController();
  late int? _startMinute = widget.initial?.startMinute;
  late int? _endMinute = widget.initial?.endMinute;
  late Set<int> _weekdays = {...?widget.initial?.weekdays};
  late String _categoryId = widget.initialCategoryId;
  String? _nameError;

  /// 入力した目安時間（分）。空欄と 0 は「なし」として扱う。
  ///
  /// 「90分」のように、分だけで60以上を入れてもよい。
  int? get _durationMinutes {
    final hours = int.tryParse(_hoursController.text) ?? 0;
    final minutes = int.tryParse(_minutesController.text) ?? 0;
    final total = hours * 60 + minutes;
    return total == 0 ? null : total;
  }

  /// 目安時間の入力欄を、[total] 分を時間と分に分けた数にする。null なら空にする。
  void _setDuration(int? total) {
    final hours = (total ?? 0) ~/ 60;
    final minutes = (total ?? 0) % 60;
    _hoursController.text = hours == 0 ? '' : '$hours';
    _minutesController.text = minutes == 0 ? '' : '$minutes';
  }

  @override
  void initState() {
    super.initState();
    if (_weekdays.isEmpty) _weekdays = {...everyDay};
    _setDuration(widget.initial?.durationMinutes);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _hoursController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  /// 時刻を選ぶ画面を出す。[current] がなければ [fallback] から選び始める。
  Future<int?> _pickTime(int? current, {required int fallback}) async {
    final initial = current ?? fallback;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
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
    return picked == null ? null : picked.hour * 60 + picked.minute;
  }

  Future<void> _pickStart() async {
    final picked = await _pickTime(_startMinute, fallback: 9 * 60);
    if (picked == null || !mounted) return;
    setState(() => _startMinute = picked);
  }

  Future<void> _pickEnd() async {
    // 終了は、開始が決まっていればその1時間後から選び始める。
    final start = _startMinute;
    final picked = await _pickTime(
      _endMinute,
      fallback: start == null ? 9 * 60 : (start + 60) % (24 * 60),
    );
    if (picked == null || !mounted) return;
    setState(() => _endMinute = picked);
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
      endMinute: _endMinute,
      durationMinutes: _durationMinutes,
      weekdays: _weekdays,
      categoryId: _categoryId,
    ));
  }

  /// 開始か終了の1行。時刻を選ぶボタンと、選んだ時刻をなしにするボタンを並べる。
  Widget _buildTimeRow({
    required String label,
    required int? minute,
    required VoidCallback onPick,
    required VoidCallback onClear,
  }) {
    return Row(
      children: [
        SizedBox(width: 36, child: Text(label)),
        // 幅は固定にする。Web 版では、フォントの読み込み前に測った幅だと文字が切れるため。
        SizedBox(
          width: 112,
          child: OutlinedButton.icon(
            key: ValueKey('todo-time-$label'),
            onPressed: onPick,
            icon: const Icon(Icons.schedule, size: 18),
            label: Text(minute == null ? '選ぶ' : formatMinute(minute)),
          ),
        ),
        if (minute != null)
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: '$labelをなしにする',
            visualDensity: VisualDensity.compact,
            onPressed: onClear,
          ),
      ],
    );
  }

  /// 目安時間の数字を入れる欄と、その単位。
  Widget _buildNumberField({
    required String key,
    required TextEditingController controller,
    required String unit,
    required int maxLength,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 48,
          child: Semantics(
            label: '目安時間（$unit）',
            child: TextField(
              key: ValueKey(key),
              controller: controller,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(maxLength),
              ],
              decoration: const InputDecoration(hintText: '0'),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submit(),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(unit),
      ],
    );
  }

  /// 開始と終了の両方を選んだときに出す、長さの説明。
  String? get _spanText {
    final start = _startMinute;
    final end = _endMinute;
    final minutes = minutesBetween(start, end);
    if (minutes == null) return null;
    final nextDay = end! < start! ? '（終了は次の日）' : '';
    return '開始から終了まで ${formatDuration(minutes)}$nextDay';
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.initial == null;
    final spanText = _spanText;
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
            Text('カテゴリ', style: labelStyle),
            // 時刻まで1画面に収まるよう、ボタンを並べずに一覧から選ぶ形にする。
            DropdownButton<String>(
              key: const ValueKey('todo-category'),
              value: _categoryId,
              isExpanded: true,
              dropdownColor: AppDesign.of(context).card,
              items: [
                for (final category in widget.categories)
                  DropdownMenuItem(
                    value: category.id,
                    child: Text(category.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (id) => setState(() => _categoryId = id!),
            ),
            const SizedBox(height: 16),
            Text('曜日', style: labelStyle),
            const SizedBox(height: 4),
            WeekdayPicker(
              weekdays: _weekdays,
              onChanged: (weekdays) => setState(() => _weekdays = weekdays),
            ),
            const SizedBox(height: 16),
            Text('時刻（片方だけでも、なくてもよい）', style: labelStyle),
            const SizedBox(height: 4),
            _buildTimeRow(
              label: '開始',
              minute: _startMinute,
              onPick: _pickStart,
              onClear: () => setState(() => _startMinute = null),
            ),
            const SizedBox(height: 4),
            _buildTimeRow(
              label: '終了',
              minute: _endMinute,
              onPick: _pickEnd,
              onClear: () => setState(() => _endMinute = null),
            ),
            if (spanText != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  spanText,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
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
                  onSelected: (_) => setState(() => _setDuration(null)),
                ),
                for (final minutes in _durations)
                  ChoiceChip(
                    label: Text(formatDuration(minutes)),
                    showCheckmark: false,
                    selected: _durationMinutes == minutes,
                    onSelected: (_) => setState(() => _setDuration(minutes)),
                  ),
              ],
            ),
            // 画面が狭いときは折り返す。
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('ほかの長さ'),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildNumberField(
                      key: 'todo-hours',
                      controller: _hoursController,
                      unit: '時間',
                      maxLength: 2,
                    ),
                    const SizedBox(width: 8),
                    _buildNumberField(
                      key: 'todo-minutes',
                      controller: _minutesController,
                      unit: '分',
                      maxLength: 3,
                    ),
                  ],
                ),
              ],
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
