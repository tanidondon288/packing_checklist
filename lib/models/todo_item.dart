import 'id.dart';

/// TODO 1件。時刻と目安時間は、どちらもなくてもよい。
class TodoItem {
  TodoItem({
    required this.name,
    this.startMinute,
    this.durationMinutes,
    this.isDone = false,
  }) : id = generateId();

  TodoItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      startMinute = json['startMinute'] as int?,
      durationMinutes = json['durationMinutes'] as int?,
      isDone = json['isDone'] as bool;

  final String id;
  String name;

  /// 始める時刻。0時0分からの分数で持つ（8:10 なら 490）。決めていなければ null。
  int? startMinute;

  /// 目安時間（分）。決めていなければ null。
  int? durationMinutes;

  bool isDone;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (startMinute != null) 'startMinute': startMinute,
    if (durationMinutes != null) 'durationMinutes': durationMinutes,
    'isDone': isDone,
  };
}

/// 時刻を「8:10」の形にする。[minute] は0時0分からの分数。
String formatStartMinute(int minute) =>
    '${minute ~/ 60}:${(minute % 60).toString().padLeft(2, '0')}';

/// 長さを「30分」「1時間」「1時間20分」の形にする。
String formatDuration(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return '${hours > 0 ? '$hours時間' : ''}'
      '${rest > 0 || hours == 0 ? '$rest分' : ''}';
}
