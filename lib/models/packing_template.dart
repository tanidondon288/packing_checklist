import 'categorized_item.dart';
import 'checklist.dart';
import 'id.dart';
import 'todo_item.dart';

/// テンプレートに入っている持ち物1件。チェック状態は持たない。
class TemplateItem implements CategorizedItem {
  TemplateItem({required this.name, required this.categoryId})
    : id = generateId();

  TemplateItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      categoryId = json['categoryId'] as String;

  @override
  final String id;
  @override
  String name;
  @override
  String categoryId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'categoryId': categoryId,
  };
}

/// 名前の付いたテンプレート1つ（例：国内旅行）。持ち物用と TODO 用がある。
class PackingTemplate with TodoHolder {
  PackingTemplate({
    required this.name,
    this.kind = ChecklistKind.packing,
    List<TemplateItem>? items,
    List<TodoItem>? todos,
  }) : id = generateId(),
       items = items ?? [],
       todos = todos ?? [],
       keptNames = {},
       skippedNames = {};

  PackingTemplate.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      kind = ChecklistKind.fromName(json['kind'] as String?),
      todos = ((json['todos'] as List<dynamic>?) ?? const [])
          .map((entry) => TodoItem.fromJson(entry as Map<String, dynamic>))
          .toList(),
      items = (json['items'] as List<dynamic>)
          .map((entry) => TemplateItem.fromJson(entry as Map<String, dynamic>))
          .toList(),
      keptNames = _parseNames(json['keptNames']),
      skippedNames = _parseNames(json['skippedNames']);

  static Set<String> _parseNames(dynamic json) =>
      (json as List<dynamic>?)?.cast<String>().toSet() ?? {};

  final String id;
  String name;

  /// 持ち物のテンプレートか、TODO のテンプレートか。作ったあとは変えられない。
  final ChecklistKind kind;

  /// 持ち物。TODO のテンプレートでは空のまま使わない。
  final List<TemplateItem> items;

  /// TODO。持ち物のテンプレートでは空のまま使わない。
  @override
  final List<TodoItem> todos;

  /// 中に入っている持ち物か TODO の数。
  int get length => kind == ChecklistKind.todo ? todos.length : items.length;

  /// 「21 個」「5 件」のような、中身の数の表示。
  String get lengthLabel =>
      kind == ChecklistKind.todo ? '$length 件' : '$length 個';

  /// 見直しの「外す？」で「今のまま」を選んだ物の名前。もう「外す？」に出さない。
  final Set<String> keptNames;

  /// 見直しの「足す？」で「今のまま」を選んだ物の名前。もう「足す？」に出さない。
  final Set<String> skippedNames;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (kind != ChecklistKind.packing) 'kind': kind.name,
    'items': items.map((item) => item.toJson()).toList(),
    if (todos.isNotEmpty) 'todos': todos.map((todo) => todo.toJson()).toList(),
    if (keptNames.isNotEmpty) 'keptNames': keptNames.toList(),
    if (skippedNames.isNotEmpty) 'skippedNames': skippedNames.toList(),
  };
}
