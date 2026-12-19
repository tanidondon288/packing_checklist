import 'id.dart';

/// 持ち物のカテゴリ（例：貴重品、衣類）。
class ItemCategory {
  ItemCategory({required this.name, this.colorKey}) : id = generateId();

  ItemCategory.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      // 色を保存していなかった頃のデータでは null になる。
      colorKey = json['color'] as String?;

  final String id;
  String name;

  /// ラベルの色の名前（例：'blue'）。null のときは、並び順から自動で決める。
  ///
  /// 実際の色は app_theme.dart の [categoryColorsOf] で決める。
  String? colorKey;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (colorKey != null) 'color': colorKey,
  };
}
