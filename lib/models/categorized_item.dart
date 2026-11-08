/// カテゴリに属する持ち物の共通の形。
///
/// チェックリストの持ち物（PackingItem）とテンプレートの持ち物（TemplateItem）の
/// 両方がこの形を持つので、表示や並び替えの処理を共通にできる。
abstract interface class CategorizedItem {
  String get id;

  String get name;
  set name(String value);

  String get categoryId;
  set categoryId(String value);
}
