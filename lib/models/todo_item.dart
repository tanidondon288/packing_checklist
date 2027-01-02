import 'categorized_item.dart';
import 'id.dart';
import 'weekdays.dart';

/// TODO を持つもの。TODO のリストと、TODO のテンプレート。
mixin TodoHolder {
  /// TODO。追加した順に並ぶ。
  List<TodoItem> get todos;

  /// 曜日を決めた TODO が1つでもあれば true。曜日ごとの表示を出すかどうかに使う。
  bool get usesWeekdays => todos.any((todo) => !todo.isEveryDay);

  /// TODO を時刻順に並べたもの。時刻のないものは最後に並べる。
  ///
  /// 同じ時刻のものと、時刻のないものは、[todos] の順にする。
  List<TodoItem> get sortedTodos {
    const last = 24 * 60;
    final sorted = todos.indexed.toList()
      ..sort((a, b) {
        final byTime = (a.$2.sortMinute ?? last).compareTo(
          b.$2.sortMinute ?? last,
        );
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    return [for (final (_, todo) in sorted) todo];
  }
}

/// TODO 1件。開始時刻、終了時刻、目安時間は、どれもなくてもよい。
class TodoItem implements CategorizedItem {
  TodoItem({
    required this.name,
    required this.categoryId,
    this.startMinute,
    this.endMinute,
    this.durationMinutes,
    Set<int>? weekdays,
    this.isDone = false,
  }) : weekdays = weekdays ?? {...everyDay},
       id = generateId();

  TodoItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      startMinute = json['startMinute'] as int?,
      endMinute = json['endMinute'] as int?,
      durationMinutes = json['durationMinutes'] as int?,
      weekdays = _parseWeekdays(json['weekdays']),
      // この項目がない古い保存データでは、AppData が「未分類」に入れる。
      categoryId = json['categoryId'] as String? ?? '',
      isDone = json['isDone'] as bool;

  /// この項目がない古い保存データと、使える曜日が1つもないときは「毎日」にする。
  static Set<int> _parseWeekdays(dynamic json) {
    final days = {
      for (final day in (json as List<dynamic>?) ?? const [])
        if (everyDay.contains(day)) day as int,
    };
    return days.isEmpty ? {...everyDay} : days;
  }

  @override
  final String id;
  @override
  String name;
  @override
  String categoryId;

  /// 始める時刻。0時0分からの分数で持つ（8:10 なら 490）。決めていなければ null。
  int? startMinute;

  /// 終わる時刻。持ち方は [startMinute] と同じ。
  ///
  /// [startMinute] より前の時刻なら、次の日の時刻とみなす（23:00 から 1:00 まで）。
  int? endMinute;

  /// 目安時間（分）。決めていなければ null。
  int? durationMinutes;

  /// する曜日。番号は [DateTime.weekday] と同じで、月曜が1、日曜が7。空にはしない。
  Set<int> weekdays;

  bool get isEveryDay => weekdays.length == everyDay.length;

  /// 並べる順番を決める時刻。開始がなければ終了を使い、どちらもなければ null。
  int? get sortMinute => startMinute ?? endMinute;

  /// かかる時間（分）。目安時間がなければ、開始から終了までの長さにする。
  int? get estimatedMinutes =>
      durationMinutes ?? minutesBetween(startMinute, endMinute);

  bool isDone;

  /// 同じ内容の、まだ終わっていない TODO を新しく作る。リストとテンプレートの間で写すのに使う。
  TodoItem copy() => TodoItem(
    name: name,
    categoryId: categoryId,
    startMinute: startMinute,
    endMinute: endMinute,
    durationMinutes: durationMinutes,
    weekdays: {...weekdays},
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (startMinute != null) 'startMinute': startMinute,
    if (endMinute != null) 'endMinute': endMinute,
    if (durationMinutes != null) 'durationMinutes': durationMinutes,
    if (!isEveryDay) 'weekdays': weekdays.toList()..sort(),
    'categoryId': categoryId,
    'isDone': isDone,
  };
}

/// まだ終わっていない TODO の、かかる時間の合計（分）。
int remainingMinutesOf(Iterable<TodoItem> todos) =>
    totalMinutesOf(todos.where((todo) => !todo.isDone));

/// 終わったものも含めた、TODO のかかる時間の合計（分）。
int totalMinutesOf(Iterable<TodoItem> todos) =>
    todos.fold(0, (sum, todo) => sum + (todo.estimatedMinutes ?? 0));

/// カテゴリの見出しに出す、終わった数と残りの時間（例：1 / 3 件・残り 約40分）。
String todoProgressLabel(Iterable<TodoItem> todos) {
  final done = todos.where((todo) => todo.isDone).length;
  final remaining = remainingMinutesOf(todos);
  return '$done / ${todos.length} 件'
      '${remaining > 0 ? '・残り 約${formatDuration(remaining)}' : ''}';
}

/// チェックを付けない表示で出す、件数と合計の時間（例：3 件・約1時間10分）。
String todoTotalLabel(Iterable<TodoItem> todos) {
  final total = totalMinutesOf(todos);
  return '${todos.length} 件${total > 0 ? '・約${formatDuration(total)}' : ''}';
}

/// [start] から [end] までの長さ（分）。[end] が前の時刻なら、次の日とみなす。
///
/// どちらかが決まっていないときと、同じ時刻のときは null を返す。
int? minutesBetween(int? start, int? end) {
  if (start == null || end == null || start == end) return null;
  return (end - start) % (24 * 60);
}

/// 時刻を「8:10」の形にする。[minute] は0時0分からの分数。
String formatMinute(int minute) =>
    '${minute ~/ 60}:${(minute % 60).toString().padLeft(2, '0')}';

/// 長さを「30分」「1時間」「1時間20分」の形にする。
String formatDuration(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return '${hours > 0 ? '$hours時間' : ''}'
      '${rest > 0 || hours == 0 ? '$rest分' : ''}';
}
