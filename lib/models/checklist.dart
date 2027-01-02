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
class Checklist with TodoHolder {
  Checklist({
    required this.name,
    this.kind = ChecklistKind.packing,
    List<PackingItem>? items,
    this.resetDate,
  }) : id = generateId(),
       items = items ?? [],
       todos = [],
       templateIds = [];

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
      suggestionsDone = json['suggestionsDone'] as bool? ?? false,
      resetDate = json['resetDate'] as String?,
      templateIds =
          (json['templateIds'] as List<dynamic>?)?.cast<String>().toList() ??
          [];

  final String id;
  String name;
  final ChecklistKind kind;

  /// 持ち物。カテゴリ内での表示順は、このリストの順番に従う。
  ///
  /// TODO のリストでは空のまま使わない。
  final List<PackingItem> items;

  /// 振り返りからの提案を、反映したか見送ったら true。もうお知らせを出さない。
  bool suggestionsDone = false;

  /// 最後にチェックを自動で外した日（例：2027-01-02）。
  ///
  /// 日付が変わってもチェックをそのままにするリストでは null。
  String? resetDate;

  /// 日付が変わったら、チェックを自動で外すリストなら true。
  bool get resetsDaily => resetDate != null;

  /// 持ち物を追加するのに使ったテンプレートのID。削除済みのテンプレートも残る。
  ///
  /// この記録がなかった頃のチェックリストでは、使っていても空になる。
  final List<String> templateIds;

  /// TODO。追加した順に並ぶ。持ち物のリストでは空のまま使わない。
  @override
  final List<TodoItem> todos;

  /// まだ終わっていない TODO の、かかる時間の合計（分）。
  int get remainingMinutes => remainingMinutesOf(todos);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    'items': items.map((item) => item.toJson()).toList(),
    if (suggestionsDone) 'suggestionsDone': true,
    if (resetDate != null) 'resetDate': resetDate,
    if (templateIds.isNotEmpty) 'templateIds': templateIds,
    if (todos.isNotEmpty) 'todos': todos.map((todo) => todo.toJson()).toList(),
  };
}
