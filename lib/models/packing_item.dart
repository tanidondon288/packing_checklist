import 'categorized_item.dart';
import 'id.dart';

/// チェックリストの持ち物1件。
class PackingItem implements CategorizedItem {
  PackingItem({
    required this.name,
    required this.categoryId,
    this.isChecked = false,
    this.fromTemplate = false,
  }) : id = generateId();

  /// 保存データ（JSON）から持ち物を復元する。
  PackingItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      categoryId = json['categoryId'] as String,
      isChecked = json['isChecked'] as bool,
      // この項目がない古い保存データでは false（自分で追加したもの）として扱う。
      fromTemplate = json['fromTemplate'] as bool? ?? false;

  @override
  final String id;
  @override
  String name;
  @override
  String categoryId;
  bool isChecked;

  /// テンプレートから追加した持ち物なら true。
  ///
  /// チェックリストに初めてテンプレートを使ったかどうかの判定に使う。
  final bool fromTemplate;

  /// 保存用にJSONへ変換する。
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'categoryId': categoryId,
    'isChecked': isChecked,
    if (fromTemplate) 'fromTemplate': true,
  };
}
