import 'id.dart';
import 'packing_item.dart';

/// 名前の付いたチェックリスト1つ（例：北海道旅行）。
class Checklist {
  Checklist({required this.name, List<PackingItem>? items})
    : id = generateId(),
      items = items ?? [];

  Checklist.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      items = (json['items'] as List<dynamic>)
          .map((entry) => PackingItem.fromJson(entry as Map<String, dynamic>))
          .toList();

  final String id;
  String name;

  /// 持ち物。カテゴリ内での表示順は、このリストの順番に従う。
  final List<PackingItem> items;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'items': items.map((item) => item.toJson()).toList(),
  };
}
