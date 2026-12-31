/// 選べる形の種類。チェックボックス、ボタン、カードなどの角の丸みをまとめて変える。
///
/// [name]（'square' など）を保存データに書き込む。実際の丸みは theme/app_design.dart で決める。
enum AppShapeId {
  /// デザインごとに決めてある形をそのまま使う。
  auto('おまかせ'),
  square('四角'),
  rounded('角丸'),
  round('丸');

  const AppShapeId(this.label);

  /// 画面に表示する名前。
  final String label;

  /// 保存データの値から求める。値がないときや知らない値のときは [auto] にする。
  static AppShapeId fromName(String? name) =>
      values.where((id) => id.name == name).firstOrNull ?? auto;
}
