/// デザインの色の系統。選択画面では、系統ごとに見出しを付けて並べる。
enum AppDesignGroup {
  white('白系'),
  black('黒系'),
  brown('ベージュ・茶系'),
  pink('ピンク系'),
  red('赤系'),
  orange('オレンジ系'),
  yellow('黄系'),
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
  simple(AppDesignGroup.white, 'シンプル', '白と黒ですっきり'),
  snow(AppDesignGroup.white, 'スノー', '真っ白と薄いグレー'),
  milk(AppDesignGroup.white, 'ミルク', '温かみのある白'),
  note(AppDesignGroup.white, 'ノート', '紙のノートに赤ペン'),

  mono(AppDesignGroup.black, 'モノトーン', 'チャコールと白'),
  sumi(AppDesignGroup.black, '墨', '墨色と朱色の和風'),
  panda(AppDesignGroup.black, 'パンダ', '黒い背景に白いカード'),
  black(AppDesignGroup.black, 'ブラック', '真っ黒に白い文字'),

  natural(AppDesignGroup.brown, 'ナチュラル', 'クリーム色と深緑'),
  cafe(AppDesignGroup.brown, 'カフェオレ', 'ベージュとミルクティー色'),
  coffee(AppDesignGroup.brown, 'コーヒー', 'こげ茶とカフェラテ色'),
  chocolate(AppDesignGroup.brown, 'チョコレート', '濃いチョコと淡いピンク'),

  sakura(AppDesignGroup.pink, 'さくら', '淡い桜色と若葉色'),
  pop(AppDesignGroup.pink, 'ポップ', 'ピンクと黄色で楽しく'),
  rose(AppDesignGroup.pink, 'ローズ', '落ち着いたくすみピンク'),
  magenta(AppDesignGroup.pink, 'マゼンタ', 'はっきりした濃いピンク'),

  strawberry(AppDesignGroup.red, 'いちご', '淡い赤と白'),
  tomato(AppDesignGroup.red, 'トマト', '鮮やかな赤と黄色'),
  wine(AppDesignGroup.red, 'ワイン', '深い赤と薄いピンク'),
  ruby(AppDesignGroup.red, 'ルビー', '暗い赤に光る赤'),

  sunset(AppDesignGroup.orange, 'サンセット', '黄色とオレンジ'),
  mikan(AppDesignGroup.orange, 'みかん', '明るいオレンジと白'),
  carrot(AppDesignGroup.orange, 'キャロット', '鮮やかなオレンジ'),
  terracotta(AppDesignGroup.orange, 'テラコッタ', '素焼きのれんが色'),

  custard(AppDesignGroup.yellow, 'カスタード', 'やさしいクリーム黄色'),
  lemon(AppDesignGroup.yellow, 'レモン', '明るい黄色と紺'),
  sunflower(AppDesignGroup.yellow, 'ひまわり', '鮮やかな黄色と茶色'),
  gold(AppDesignGroup.yellow, 'ゴールド', '黒に近い茶と金色'),

  mint(AppDesignGroup.green, 'ミント', '薄いミント色と青緑'),
  clover(AppDesignGroup.green, 'クローバー', '明るい緑と白'),
  matcha(AppDesignGroup.green, '抹茶', '抹茶色と和紙の白'),
  forest(AppDesignGroup.green, 'フォレスト', '深い森の緑と生成り色'),

  soda(AppDesignGroup.blue, 'ソーダ', '水色と白で涼しげに'),
  marine(AppDesignGroup.blue, 'マリン', '水色と紺でさわやか'),
  denim(AppDesignGroup.blue, 'デニム', 'ジーンズの青と糸の色'),
  dark(AppDesignGroup.blue, 'ダーク', '夜もまぶしくない濃紺'),

  lavender(AppDesignGroup.purple, 'ラベンダー', '淡い紫でやさしく'),
  wisteria(AppDesignGroup.purple, '藤', '藤の花のような紫'),
  grape(AppDesignGroup.purple, 'ぶどう', '濃い紫と黄緑'),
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
