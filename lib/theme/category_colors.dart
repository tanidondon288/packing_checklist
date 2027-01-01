import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_design.dart';

/// カテゴリのラベルの色。背景 [background] と文字 [foreground] の組み合わせ。
///
/// [outline] は、背景に溶け込む色（明るいデザインの白など）のラベルを囲む線の色。不要なら null。
typedef CategoryColors = ({Color background, Color foreground, Color? outline});

/// 色の系統。選択画面では、系統ごとに囲みを分けて表示する。
enum CategoryColorGroup {
  mono('モノトーン'),
  brown('茶'),
  red('赤'),
  pink('ピンク'),
  orange('オレンジ'),
  yellow('黄'),
  green('緑'),
  blue('青'),
  purple('紫');

  const CategoryColorGroup(this.label);

  /// 選択画面の囲みに付ける見出し。
  final String label;
}

/// カテゴリに選べる72色（9系統×8色）。キー（'red' など）をカテゴリに保存し、[label] を読み上げに使う。
///
/// 選択画面に表示する順に、系統ごとにまとめて並べている。
/// どの系統にも、淡い色（パステル）、鮮やかな色（原色）、くすんだ色、濃い色を入れてある。
/// 小さいラベルでも見分けられるよう、互いに似すぎない色を選んである。
const Map<String, ({CategoryColorGroup group, String label, Color color})>
categoryColorTable = {
  'white': (
    group: CategoryColorGroup.mono,
    label: '白',
    color: Color(0xFFFFFFFF),
  ),
  'lightGray': (
    group: CategoryColorGroup.mono,
    label: '薄いグレー',
    color: Color(0xFFCDD2D8),
  ),
  'mediumGray': (
    group: CategoryColorGroup.mono,
    label: '明るいグレー',
    color: Color(0xFFB0B4B8),
  ),
  'gray': (
    group: CategoryColorGroup.mono,
    label: 'グレー',
    color: Color(0xFF96999C),
  ),
  'darkGray': (
    group: CategoryColorGroup.mono,
    label: '濃いグレー',
    color: Color(0xFF6F7377),
  ),
  'charcoal': (
    group: CategoryColorGroup.mono,
    label: 'チャコール',
    color: Color(0xFF4B5764),
  ),
  'softBlack': (
    group: CategoryColorGroup.mono,
    label: '墨色',
    color: Color(0xFF2D3136),
  ),
  'black': (
    group: CategoryColorGroup.mono,
    label: '黒',
    color: Color(0xFF111111),
  ),
  'cream': (
    group: CategoryColorGroup.brown,
    label: 'クリーム',
    color: Color(0xFFF3E3CD),
  ),
  'beige': (
    group: CategoryColorGroup.brown,
    label: 'ベージュ',
    color: Color(0xFFDDB377),
  ),
  'greige': (
    group: CategoryColorGroup.brown,
    label: 'グレージュ',
    color: Color(0xFFB8A07F),
  ),
  'camel': (
    group: CategoryColorGroup.brown,
    label: 'キャメル',
    color: Color(0xFFB28A5C),
  ),
  'mocha': (
    group: CategoryColorGroup.brown,
    label: 'モカ',
    color: Color(0xFF8A6550),
  ),
  'chestnut': (
    group: CategoryColorGroup.brown,
    label: '栗色',
    color: Color(0xFF8F4E1C),
  ),
  'brown': (
    group: CategoryColorGroup.brown,
    label: '茶',
    color: Color(0xFF6B4220),
  ),
  'darkBrown': (
    group: CategoryColorGroup.brown,
    label: '焦げ茶',
    color: Color(0xFF3D2410),
  ),
  'paleRed': (
    group: CategoryColorGroup.red,
    label: 'パステルレッド',
    color: Color(0xFFFFC2B8),
  ),
  'lightRed': (
    group: CategoryColorGroup.red,
    label: '明るい赤',
    color: Color(0xFFFF6B66),
  ),
  'vividRed': (
    group: CategoryColorGroup.red,
    label: '原色の赤',
    color: Color(0xFFFF2020),
  ),
  'red': (group: CategoryColorGroup.red, label: '赤', color: Color(0xFFDC2B2B)),
  'dustyRed': (
    group: CategoryColorGroup.red,
    label: 'くすみ赤',
    color: Color(0xFFC46C6C),
  ),
  'crimson': (
    group: CategoryColorGroup.red,
    label: '深紅',
    color: Color(0xFFB0102E),
  ),
  'wine': (
    group: CategoryColorGroup.red,
    label: 'ワイン',
    color: Color(0xFF7E1233),
  ),
  'darkRed': (
    group: CategoryColorGroup.red,
    label: '濃い赤',
    color: Color(0xFF5E0A14),
  ),
  'palePink': (
    group: CategoryColorGroup.pink,
    label: 'パステルピンク',
    color: Color(0xFFFFDCEB),
  ),
  'pink': (
    group: CategoryColorGroup.pink,
    label: 'ピンク',
    color: Color(0xFFFFB3D1),
  ),
  'rose': (
    group: CategoryColorGroup.pink,
    label: 'ローズ',
    color: Color(0xFFFF85AD),
  ),
  'hotPink': (
    group: CategoryColorGroup.pink,
    label: '明るいピンク',
    color: Color(0xFFFF69C4),
  ),
  'vividPink': (
    group: CategoryColorGroup.pink,
    label: '原色のピンク',
    color: Color(0xFFFF1493),
  ),
  'dustyPink': (
    group: CategoryColorGroup.pink,
    label: 'くすみピンク',
    color: Color(0xFFCF8FA6),
  ),
  'magenta': (
    group: CategoryColorGroup.pink,
    label: '濃いピンク',
    color: Color(0xFFC81E7C),
  ),
  'darkPink': (
    group: CategoryColorGroup.pink,
    label: '深いピンク',
    color: Color(0xFF8C1A5C),
  ),
  'peach': (
    group: CategoryColorGroup.orange,
    label: 'パステルオレンジ',
    color: Color(0xFFFFD2A3),
  ),
  'coral': (
    group: CategoryColorGroup.orange,
    label: 'サーモン',
    color: Color(0xFFFF9C80),
  ),
  'lightOrange': (
    group: CategoryColorGroup.orange,
    label: '明るいオレンジ',
    color: Color(0xFFFFA64D),
  ),
  'vividOrange': (
    group: CategoryColorGroup.orange,
    label: '原色のオレンジ',
    color: Color(0xFFFF7F00),
  ),
  'vermilion': (
    group: CategoryColorGroup.orange,
    label: '朱色',
    color: Color(0xFFEB5424),
  ),
  'terracotta': (
    group: CategoryColorGroup.orange,
    label: 'テラコッタ',
    color: Color(0xFFD2764C),
  ),
  'burntOrange': (
    group: CategoryColorGroup.orange,
    label: '濃いオレンジ',
    color: Color(0xFFB84A00),
  ),
  'redBrown': (
    group: CategoryColorGroup.orange,
    label: 'れんが色',
    color: Color(0xFFA23B22),
  ),
  'paleYellow': (
    group: CategoryColorGroup.yellow,
    label: 'パステルイエロー',
    color: Color(0xFFFFF8B8),
  ),
  'lemon': (
    group: CategoryColorGroup.yellow,
    label: 'レモン',
    color: Color(0xFFFFED80),
  ),
  'vividYellow': (
    group: CategoryColorGroup.yellow,
    label: '原色の黄色',
    color: Color(0xFFFFE500),
  ),
  'yellow': (
    group: CategoryColorGroup.yellow,
    label: '黄',
    color: Color(0xFFFFCB1F),
  ),
  'softYellow': (
    group: CategoryColorGroup.yellow,
    label: 'くすみ黄',
    color: Color(0xFFE3CB74),
  ),
  'gold': (
    group: CategoryColorGroup.yellow,
    label: '金色',
    color: Color(0xFFDFA400),
  ),
  'amber': (
    group: CategoryColorGroup.yellow,
    label: 'からし',
    color: Color(0xFFB5880F),
  ),
  'darkYellow': (
    group: CategoryColorGroup.yellow,
    label: '濃い黄',
    color: Color(0xFF6F5C00),
  ),
  'paleGreen': (
    group: CategoryColorGroup.green,
    label: 'パステルグリーン',
    color: Color(0xFFC2F0C2),
  ),
  'lightGreen': (
    group: CategoryColorGroup.green,
    label: '明るい緑',
    color: Color(0xFF86DB8C),
  ),
  'vividGreen': (
    group: CategoryColorGroup.green,
    label: '原色の緑',
    color: Color(0xFF00C832),
  ),
  'sage': (
    group: CategoryColorGroup.green,
    label: 'くすみ緑',
    color: Color(0xFF8FB08A),
  ),
  'emerald': (
    group: CategoryColorGroup.green,
    label: 'エメラルド',
    color: Color(0xFF27A35A),
  ),
  'green': (
    group: CategoryColorGroup.green,
    label: '緑',
    color: Color(0xFF2F8527),
  ),
  'moss': (
    group: CategoryColorGroup.green,
    label: 'こけ色',
    color: Color(0xFF55704F),
  ),
  'darkGreen': (
    group: CategoryColorGroup.green,
    label: '濃い緑',
    color: Color(0xFF12482C),
  ),
  'paleBlue': (
    group: CategoryColorGroup.blue,
    label: 'パステルブルー',
    color: Color(0xFFC2E6FF),
  ),
  'lightBlue': (
    group: CategoryColorGroup.blue,
    label: '明るい青',
    color: Color(0xFF8CC4F5),
  ),
  'cyan': (
    group: CategoryColorGroup.blue,
    label: '水色',
    color: Color(0xFF45BDF5),
  ),
  'slateBlue': (
    group: CategoryColorGroup.blue,
    label: 'くすみ青',
    color: Color(0xFF6A8FC9),
  ),
  'blue': (
    group: CategoryColorGroup.blue,
    label: '青',
    color: Color(0xFF1670DA),
  ),
  'vividBlue': (
    group: CategoryColorGroup.blue,
    label: '原色の青',
    color: Color(0xFF1414FF),
  ),
  'denim': (
    group: CategoryColorGroup.blue,
    label: 'デニム',
    color: Color(0xFF2F5F91),
  ),
  'navy': (
    group: CategoryColorGroup.blue,
    label: '紺',
    color: Color(0xFF1D2F7A),
  ),
  'palePurple': (
    group: CategoryColorGroup.purple,
    label: 'パステルパープル',
    color: Color(0xFFE0CFFF),
  ),
  'lavender': (
    group: CategoryColorGroup.purple,
    label: 'ラベンダー',
    color: Color(0xFFB69CF0),
  ),
  'orchid': (
    group: CategoryColorGroup.purple,
    label: 'らん色',
    color: Color(0xFFD97FE6),
  ),
  'violet': (
    group: CategoryColorGroup.purple,
    label: '明るい紫',
    color: Color(0xFFB05CFF),
  ),
  'vividPurple': (
    group: CategoryColorGroup.purple,
    label: '原色の紫',
    color: Color(0xFF9410F0),
  ),
  'dullPurple': (
    group: CategoryColorGroup.purple,
    label: 'くすみ紫',
    color: Color(0xFF7E649C),
  ),
  'bluePurple': (
    group: CategoryColorGroup.purple,
    label: '青紫',
    color: Color(0xFF5636A8),
  ),
  'plum': (
    group: CategoryColorGroup.purple,
    label: '濃い紫',
    color: Color(0xFF5A1E5E),
  ),
};

/// 以前は選べて、今はないキーと、代わりに使う近い色。
const Map<String, String> _retiredKeys = {
  'deepRed': 'coral',
  'deepOrange': 'vividOrange',
  'deepYellow': 'yellow',
  'deepLime': 'lightGreen',
  'deepGreen': 'emerald',
  'deepTeal': 'lightGreen',
  'deepBlue': 'cyan',
  'deepIndigo': 'lavender',
  'deepPurple': 'violet',
  'deepPink': 'hotPink',
  'fuchsia': 'orchid',
  'skyBlue': 'lightBlue',
  'lime': 'lightGreen',
  'olive': 'moss',
  'mint': 'lightGreen',
  'aqua': 'cyan',
  'turquoise': 'emerald',
  'dustyTeal': 'slateBlue',
  'teal': 'denim',
  'darkTeal': 'darkGreen',
  'brightGreen': 'vividGreen',
  'orange': 'vividOrange',
  'royalBlue': 'vividBlue',
  'purple': 'vividPurple',
};

/// 保存されているキー [saved] を、今の色のキーに直す。知らないキーなら null を返す。
String? currentCategoryColorKey(String? saved) {
  final key = _retiredKeys[saved] ?? saved;
  return categoryColorTable.containsKey(key) ? key : null;
}

/// 2色の見た目の近さ。0 が同じ色で、大きいほど見分けやすい（OKLab という色の表し方での距離）。
double _colorDistance(Color a, Color b) {
  double linear(double v) =>
      v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  List<double> lab(Color c) {
    final (r, g, b) = (linear(c.r), linear(c.g), linear(c.b));
    double cone(double x, double y, double z) =>
        math.pow(x * r + y * g + z * b, 1 / 3).toDouble();
    final l = cone(0.4122214708, 0.5363325363, 0.0514459929);
    final m = cone(0.2119034982, 0.6806995451, 0.1073969566);
    final s = cone(0.0883024619, 0.2817188376, 0.6299787005);
    return [
      0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s,
      1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s,
      0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s,
    ];
  }

  final (x, y) = (lab(a), lab(b));
  var sum = 0.0;
  for (var i = 0; i < 3; i++) {
    sum += math.pow(x[i] - y[i], 2);
  }
  return 100 * math.sqrt(sum);
}

/// [color] が [design] の背景かカードに溶け込むなら true。このときは線で囲む。
bool _blendsIn(Color color, AppDesign design) =>
    _colorDistance(color, design.background) < 12 ||
    _colorDistance(color, design.card) < 12;

const Color _darkText = Color(0xFF1A1A1A);

/// [background] の上で読みやすい方の文字の色（白か黒）を返す。
Color _textColorOn(Color background) {
  final luminance = background.computeLuminance() + 0.05;
  final withWhite = 1.05 / luminance;
  final withDark = luminance / (_darkText.computeLuminance() + 0.05);
  return withWhite > withDark ? Colors.white : _darkText;
}

/// 色の丸に付ける線の色。[color] を一段濃くした同系色にする。
///
/// 黒や紺のように暗い色は、濃くしても見分けられないので、逆に明るくする。
Color categoryOutlineColor(Color color) {
  final luminance = color.computeLuminance();
  return luminance < 0.09
      ? Color.lerp(color, Colors.white, 0.5)!
      : Color.lerp(color, Colors.black, luminance > 0.6 ? 0.5 : 0.45)!;
}

final Map<AppDesign, Map<String, CategoryColors>> _palettes = {};

/// [design] で使うカテゴリの色。キーと並び順は [categoryColorTable] と同じ。
Map<String, CategoryColors> categoryPaletteOf(AppDesign design) =>
    _palettes.putIfAbsent(design, () {
      return {
        for (final MapEntry(:key, :value) in categoryColorTable.entries)
          key: (
            background: value.color,
            foreground: _textColorOn(value.color),
            outline: _blendsIn(value.color, design)
                ? design.labelOutline
                : null,
          ),
      };
    });
