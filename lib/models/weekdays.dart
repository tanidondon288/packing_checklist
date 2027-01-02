import 'package:flutter/foundation.dart';

/// 曜日の名前。月曜から日曜の順で、番号は [DateTime.weekday] と同じ1〜7に対応する。
const List<String> weekdayNames = ['月', '火', '水', '木', '金', '土', '日'];

/// 毎日、平日、土日を表す、曜日の番号の組。
const Set<int> everyDay = {1, 2, 3, 4, 5, 6, 7};
const Set<int> workdays = {1, 2, 3, 4, 5};
const Set<int> weekend = {6, 7};

/// 曜日の番号（1〜7）の名前。
String weekdayName(int weekday) => weekdayNames[weekday - 1];

/// 曜日の組を「毎日」「平日」「火・木」の形にする。
String weekdaysLabel(Set<int> weekdays) {
  if (setEquals(weekdays, everyDay)) return '毎日';
  if (setEquals(weekdays, workdays)) return '平日';
  if (setEquals(weekdays, weekend)) return '土日';
  return (weekdays.toList()..sort()).map(weekdayName).join('・');
}
