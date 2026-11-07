import 'id.dart';

/// 持ち物のカテゴリ（例：貴重品、衣類）。
class ItemCategory {
  ItemCategory({required this.name}) : id = generateId();

  ItemCategory.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String;

  final String id;
  String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}
