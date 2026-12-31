/// 選べるデザインの種類。[name]（'simple' など）を保存データに書き込む。
///
/// 色や形は theme/app_design.dart で決める。
enum AppDesignId {
  simple('シンプル', '白と黒のすっきりしたデザイン'),
  natural('ナチュラル', 'クリーム色と深緑のやさしいデザイン'),
  dark('ダーク', '夜でもまぶしくない、濃紺のデザイン'),
  pop('ポップ', 'ピンクと黄色の楽しいデザイン'),
  note('ノート', '紙のノートに赤ペンでチェックするデザイン'),
  coffee('コーヒー', 'こげ茶とカフェラテ色の落ち着いたデザイン'),
  marine('マリン', '水色と紺のさわやかなデザイン'),
  sunset('サンセット', '黄色とオレンジの明るいデザイン'),
  mono('モノトーン', 'チャコールと白の引き締まったデザイン');

  const AppDesignId(this.label, this.description);

  /// 画面に表示する名前。
  final String label;

  /// 選択画面に表示する説明。
  final String description;

  /// 保存データの値から求める。値がないときや知らない値のときは [simple] にする。
  static AppDesignId fromName(String? name) =>
      values.where((id) => id.name == name).firstOrNull ?? simple;
}
