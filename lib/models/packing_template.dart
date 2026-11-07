import 'categorized_item.dart';
import 'id.dart';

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

/// 名前の付いたテンプレート1つ（例：国内旅行）。
class PackingTemplate {
  PackingTemplate({required this.name, List<TemplateItem>? items})
    : id = generateId(),
      items = items ?? [];

  PackingTemplate.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      items = (json['items'] as List<dynamic>)
          .map((entry) => TemplateItem.fromJson(entry as Map<String, dynamic>))
          .toList();

  final String id;
  String name;
  final List<TemplateItem> items;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'items': items.map((item) => item.toJson()).toList(),
  };
}
