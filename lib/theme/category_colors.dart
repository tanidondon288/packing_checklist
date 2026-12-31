import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_design.dart';

/// カテゴリのラベルの色。背景 [background] と文字 [foreground] の組み合わせ。
///
/// [outline] は、背景に溶け込む色（明るいデザインの白など）のラベルを囲む線の色。不要なら null。
typedef CategoryColors = ({Color background, Color foreground, Color? outline});

/// カテゴリに選べる45色。キー（'red' など）をカテゴリに保存し、[label] を読み上げに使う。
///
/// 並びは選択画面に表示する順で、似た色が近くなるようにしている。
/// 小さいラベルでも見分けられるよう、互いに似すぎない色を選んである。
const Map<String, ({String label, Color color})> categoryColorTable = {
  'white': (label: '白', color: Color(0xFFFFFFFF)),
  'cream': (label: 'クリーム', color: Color(0xFFF7EBCB)),
  'lightGray': (label: 'ライトグレー', color: Color(0xFFCDD2D8)),
  'gray': (label: 'グレー', color: Color(0xFF96999C)),
  'charcoal': (label: 'チャコール', color: Color(0xFF4B5764)),
  'black': (label: '黒', color: Color(0xFF111111)),
  'darkBrown': (label: 'こげ茶', color: Color(0xFF4A2308)),
  'brown': (label: '茶', color: Color(0xFF7A4A22)),
  'beige': (label: 'ベージュ', color: Color(0xFFDDB377)),
  'amber': (label: 'からし', color: Color(0xFFB5880F)),
  'red': (label: '赤', color: Color(0xFFDC2B2B)),
  'wine': (label: 'えんじ', color: Color(0xFF86123A)),
  'coral': (label: 'サーモン', color: Color(0xFFFF9488)),
  'peach': (label: '桃色', color: Color(0xFFFFD0B0)),
  'orange': (label: 'オレンジ', color: Color(0xFFF27A00)),
  'paleYellow': (label: '薄い黄', color: Color(0xFFFFF29A)),
  'yellow': (label: '黄', color: Color(0xFFFFDD33)),
  'paleGreen': (label: '薄緑', color: Color(0xFFC3F2A8)),
  'lime': (label: '黄緑', color: Color(0xFFA6D44A)),
  'brightGreen': (label: '明るい緑', color: Color(0xFF1FC74A)),
  'green': (label: '緑', color: Color(0xFF3A8526)),
  'olive': (label: 'オリーブ', color: Color(0xFF76703A)),
  'darkGreen': (label: '深緑', color: Color(0xFF12482C)),
  'emerald': (label: 'エメラルド', color: Color(0xFF2DB07C)),
  'mint': (label: 'ミント', color: Color(0xFF8FE0C4)),
  'teal': (label: '青緑', color: Color(0xFF008489)),
  'darkTeal': (label: '濃い青緑', color: Color(0xFF06404F)),
  'paleBlue': (label: '薄い水色', color: Color(0xFFC2E6FF)),
  'cyan': (label: '水色', color: Color(0xFF55C8F5)),
  'slateBlue': (label: '青グレー', color: Color(0xFF6A8FC9)),
  'blue': (label: '青', color: Color(0xFF1670DA)),
  'royalBlue': (label: 'あざやかな青', color: Color(0xFF2B2BE3)),
  'navy': (label: '紺', color: Color(0xFF1D2F7A)),
  'palePurple': (label: '薄紫', color: Color(0xFFE0CFFF)),
  'lavender': (label: '藤色', color: Color(0xFFB69CF0)),
  'violet': (label: '明るい紫', color: Color(0xFFB05CFF)),
  'purple': (label: '紫', color: Color(0xFF8636C4)),
  'plum': (label: '濃い紫', color: Color(0xFF5A1E5E)),
  'dullPurple': (label: 'くすみ紫', color: Color(0xFF94507F)),
  'fuchsia': (label: '赤紫', color: Color(0xFFF545EE)),
  'magenta': (label: '濃いピンク', color: Color(0xFFD41F82)),
  'hotPink': (label: '明るいピンク', color: Color(0xFFFF69B8)),
  'palePink': (label: '薄いピンク', color: Color(0xFFFFDCEB)),
  'pink': (label: 'ピンク', color: Color(0xFFFFB3D1)),
  'dustyPink': (label: 'くすみピンク', color: Color(0xFFC67A8C)),
};

/// 以前の25色にあり、今はないキーと、代わりに使う近い色。
const Map<String, String> _retiredKeys = {
  'deepRed': 'coral',
  'deepOrange': 'orange',
  'deepYellow': 'yellow',
  'deepLime': 'lime',
  'deepGreen': 'emerald',
  'deepTeal': 'mint',
  'deepBlue': 'cyan',
  'deepIndigo': 'lavender',
  'deepPurple': 'violet',
  'deepPink': 'hotPink',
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
