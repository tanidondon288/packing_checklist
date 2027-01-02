import 'package:flutter/material.dart';

/// 日付が変わったときに、チェックを自動で外すかどうかを選ぶ部品。リストを作るときに使う。
class DailyResetChoice extends StatelessWidget {
  const DailyResetChoice({
    super.key,
    required this.value,
    required this.onChanged,
  });

  /// true なら自動で外す。
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('日付が変わったら、チェックを', style: textTheme.labelLarge),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          children: [
            for (final (resets, label) in [(false, 'そのままにする'), (true, '自動で外す')])
              ChoiceChip(
                label: Text(label),
                showCheckmark: false,
                selected: value == resets,
                onSelected: (_) => onChanged(resets),
              ),
          ],
        ),
        Text('あとから、右上の「⋮」で変えられます。', style: textTheme.bodySmall),
      ],
    );
  }
}
