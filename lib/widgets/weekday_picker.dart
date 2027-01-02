import 'package:flutter/material.dart';

import '../models/weekdays.dart';
import '../theme/app_design.dart';

/// 月曜から日曜のボタンを、横いっぱいに1列で並べる部品。
class WeekdayRow extends StatelessWidget {
  const WeekdayRow({
    super.key,
    required this.selected,
    required this.onTap,
    this.today,
  });

  /// 塗りつぶして表示する曜日。
  final Set<int> selected;
  final ValueChanged<int> onTap;

  /// 「今日」の印を付ける曜日。null なら付けない。
  final int? today;

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    return Row(
      children: [
        for (var day = 1; day <= 7; day++) ...[
          if (day > 1) const SizedBox(width: 4),
          Expanded(child: _buildDay(design, day)),
        ],
      ],
    );
  }

  Widget _buildDay(AppDesign design, int day) {
    final isSelected = selected.contains(day);
    final isToday = day == today;
    final color = isSelected ? design.onPrimary : design.cardInk;
    return Semantics(
      button: true,
      selected: isSelected,
      label: '${weekdayName(day)}曜日${isToday ? '（今日）' : ''}',
      excludeSemantics: true,
      onTap: () => onTap(day),
      child: Material(
        key: ValueKey('weekday-$day'),
        color: isSelected ? design.primary : design.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(design.menuRadius),
          side: BorderSide(color: isSelected ? design.primary : design.outline),
        ),
        child: InkWell(
          onTap: () => onTap(day),
          child: SizedBox(
            height: 44,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  weekdayName(day),
                  style: TextStyle(fontSize: 14, height: 1.2, color: color),
                ),
                if (isToday)
                  Text(
                    '今日',
                    maxLines: 1,
                    style: TextStyle(fontSize: 10, height: 1.2, color: color),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// TODO をする曜日を選ぶ部品。「毎日」「平日」「土日」のボタンでまとめて選べる。
class WeekdayPicker extends StatelessWidget {
  const WeekdayPicker({
    super.key,
    required this.weekdays,
    required this.onChanged,
  });

  final Set<int> weekdays;
  final ValueChanged<Set<int>> onChanged;

  void _toggle(int day) {
    final next = {...weekdays};
    if (!next.remove(day)) next.add(day);
    // 1つも選んでいないと、どの日にも出なくなるので、最後の1つは外さない。
    if (next.isNotEmpty) onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final label = weekdaysLabel(weekdays);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          children: [
            for (final days in [everyDay, workdays, weekend])
              ChoiceChip(
                label: Text(weekdaysLabel(days)),
                showCheckmark: false,
                selected: weekdaysLabel(days) == label,
                onSelected: (_) => onChanged({...days}),
              ),
          ],
        ),
        const SizedBox(height: 6),
        WeekdayRow(selected: weekdays, onTap: _toggle),
      ],
    );
  }
}
