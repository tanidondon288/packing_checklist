import 'id.dart';
import 'packing_item.dart';
import 'todo_item.dart';

/// リストの種類。作ったあとは変えられない。[name] を保存データに書き込む。
enum ChecklistKind {
  /// 旅行の持ち物。カテゴリごとに並べる。
  packing,

  /// やること。時刻と目安時間を付けられ、時刻順に並べる。
  todo;

  /// 保存データの値から求める。種類がなかった頃のデータでは [packing] にする。
  static ChecklistKind fromName(String? name) =>
      values.where((kind) => kind.name == name).firstOrNull ?? packing;
}

/// 名前の付いたチェックリスト1つ（例：北海道旅行）。
class Checklist {
  Checklist({
    required this.name,
    this.kind = ChecklistKind.packing,
    List<PackingItem>? items,
  }) : id = generateId(),
       items = items ?? [],
       todos = [];

  Checklist.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      kind = ChecklistKind.fromName(json['kind'] as String?),
      todos = ((json['todos'] as List<dynamic>?) ?? const [])
          .map((entry) => TodoItem.fromJson(entry as Map<String, dynamic>))
          .toList(),
      items = (json['items'] as List<dynamic>)
          .map((entry) => PackingItem.fromJson(entry as Map<String, dynamic>))
          .toList(),
      suggestionsDone = json['suggestionsDone'] as bool? ?? false;

  final String id;
  String name;
  final ChecklistKind kind;

  /// 持ち物。カテゴリ内での表示順は、このリストの順番に従う。
  ///
  /// TODO のリストでは空のまま使わない。
  final List<PackingItem> items;

  /// 振り返りからの提案を、反映したか見送ったら true。もうお知らせを出さない。
  bool suggestionsDone = false;

  /// TODO。追加した順に並ぶ。持ち物のリストでは空のまま使わない。
  final List<TodoItem> todos;

  /// 時刻のある TODO を時刻順に並べたもの。同じ時刻なら追加した順。
  List<TodoItem> get timedTodos {
    final timed = todos.indexed
        .where((entry) => entry.$2.startMinute != null)
        .toList();
    timed.sort((a, b) {
      final byTime = a.$2.startMinute!.compareTo(b.$2.startMinute!);
      return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
    });
    return [for (final (_, todo) in timed) todo];
  }

  /// 時刻のない TODO。追加した順。
  List<TodoItem> get untimedTodos =>
      todos.where((todo) => todo.startMinute == null).toList();

  /// まだ終わっていない TODO の、目安時間の合計（分）。
  int get remainingMinutes => todos
      .where((todo) => !todo.isDone)
      .fold(0, (sum, todo) => sum + (todo.durationMinutes ?? 0));

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    'items': items.map((item) => item.toJson()).toList(),
    if (suggestionsDone) 'suggestionsDone': true,
    if (todos.isNotEmpty) 'todos': todos.map((todo) => todo.toJson()).toList(),
  };
}
