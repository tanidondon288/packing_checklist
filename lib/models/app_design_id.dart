/// デザインの色の系統。選択画面では、系統ごとに見出しを付けて並べる。
enum AppDesignGroup {
  mono('白・黒系'),
  brown('ベージュ・茶系'),
  redPink('ピンク・赤系'),
  orangeYellow('黄・オレンジ系'),
  green('緑系'),
  blue('青系'),
  purple('紫系');

  const AppDesignGroup(this.label);

  /// 選択画面の見出し。
  final String label;
}

/// 選べるデザインの種類。[name]（'simple' など）を保存データに書き込む。
///
/// 選択画面に表示する順に、系統ごとに、明るい色から暗い色へ並べている。
/// 色や形は theme/app_design.dart で決める。
enum AppDesignId {
  simple(AppDesignGroup.mono, 'シンプル', '白と黒ですっきり'),
  note(AppDesignGroup.mono, 'ノート', '紙のノートに赤ペン'),
  mono(AppDesignGroup.mono, 'モノトーン', 'チャコールと白'),
  black(AppDesignGroup.mono, 'ブラック', '真っ黒に白い文字'),

  natural(AppDesignGroup.brown, 'ナチュラル', 'クリーム色と深緑'),
  cafe(AppDesignGroup.brown, 'カフェオレ', 'ベージュとミルクティー色'),
  coffee(AppDesignGroup.brown, 'コーヒー', 'こげ茶とカフェラテ色'),

  sakura(AppDesignGroup.redPink, 'さくら', '淡い桜色と若葉色'),
  pop(AppDesignGroup.redPink, 'ポップ', 'ピンクと黄色で楽しく'),
  wine(AppDesignGroup.redPink, 'ワイン', '深い赤と薄いピンク'),

  lemon(AppDesignGroup.orangeYellow, 'レモン', '明るい黄色と紺'),
  sunset(AppDesignGroup.orangeYellow, 'サンセット', '黄色とオレンジ'),
  terracotta(AppDesignGroup.orangeYellow, 'テラコッタ', '素焼きのれんが色'),

  mint(AppDesignGroup.green, 'ミント', '薄いミント色と青緑'),
  matcha(AppDesignGroup.green, '抹茶', '抹茶色と和紙の白'),
  forest(AppDesignGroup.green, 'フォレスト', '深い森の緑と生成り色'),

  soda(AppDesignGroup.blue, 'ソーダ', '水色と白で涼しげに'),
  marine(AppDesignGroup.blue, 'マリン', '水色と紺でさわやか'),
  denim(AppDesignGroup.blue, 'デニム', 'ジーンズの青と糸の色'),
  dark(AppDesignGroup.blue, 'ダーク', '夜もまぶしくない濃紺'),

  lavender(AppDesignGroup.purple, 'ラベンダー', '淡い紫でやさしく'),
  galaxy(AppDesignGroup.purple, 'ギャラクシー', '夜空の紫と星の黄色');

  const AppDesignId(this.group, this.label, this.description);

  final AppDesignGroup group;

  /// 画面に表示する名前。
  final String label;

  /// 選択画面に表示する説明。
  final String description;

  /// 保存データの値から求める。値がないときや知らない値のときは [simple] にする。
  static AppDesignId fromName(String? name) =>
      values.where((id) => id.name == name).firstOrNull ?? simple;
}
