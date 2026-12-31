import 'package:flutter/material.dart';

import '../models/app_design_id.dart';

/// 一覧の行の並べ方。
enum RowStyle {
  /// カテゴリごとに、行をまとめて1枚のカードにする。
  grouped,

  /// 1行ずつ、別々のカードにする。
  separate,

  /// カードにせず、ノートの罫線のように行の下に線を引く。
  ruled,
}

/// デザイン1つ分の色と形。
///
/// 画面では [AppDesign.of] で今のデザインを取り出して使う。
/// デザインを増やすときは、[AppDesignId] に名前を足し、[_designs] に色と形を足す。
@immutable
class AppDesign extends ThemeExtension<AppDesign> {
  const AppDesign({
    required this.background,
    required this.card,
    required this.ink,
    required this.secondary,
    required this.separator,
    required this.outline,
    required this.primary,
    required this.onPrimary,
    required this.fab,
    required this.onFab,
    required this.checkFill,
    required this.checkMark,
    required this.complete,
    required this.progressStops,
    required this.cardRadius,
    required this.labelRadius,
    required this.dialogRadius,
    required this.menuRadius,
    required this.checkboxShape,
    required this.fabShape,
    this.isDark = false,
    this.strongLabels = false,
    this.rowStyle = RowStyle.grouped,
    this.frame,
    this.checkedOutline,
    this.dashedSeparator = false,
    this.buttonRadius,
    this.marginLine,
  });

  /// 今の画面に適用されているデザイン。
  static AppDesign of(BuildContext context) =>
      Theme.of(context).extension<AppDesign>() ?? _designs[AppDesignId.simple]!;

  /// [id] のデザイン。
  static AppDesign byId(AppDesignId id) => _designs[id]!;

  /// 暗い背景のデザインなら true。
  final bool isDark;

  /// true のとき、カテゴリの淡い色を少し濃くして、背景と見分けやすくする。
  final bool strongLabels;

  /// 画面の背景。
  final Color background;

  /// カードの背景。
  final Color card;

  /// 文字の色。
  final Color ink;

  /// 補足の文字や、チェック済みの持ち物の色。
  final Color secondary;

  /// 行の区切り線や、進み具合の円の下地。
  final Color separator;

  /// 未チェックのチェックボックスの枠線。
  final Color outline;

  /// 文字のボタンや入力欄など、操作できる部分の色。
  final Color primary;
  final Color onPrimary;

  /// ＋ボタンの背景とアイコンの色。
  final Color fab;
  final Color onFab;

  /// チェックしたときの、塗りつぶしと印の色。
  final Color checkFill;
  final Color checkMark;

  /// すべてチェックしたときの、進み具合の円の色。
  final Color complete;

  /// 進み具合の円の色の移り変わり。完了した割合（0〜1）と、その時点の色。
  final List<(double, Color)> progressStops;

  final double cardRadius;
  final double labelRadius;
  final double dialogRadius;
  final double menuRadius;
  final OutlinedBorder checkboxShape;
  final ShapeBorder fabShape;

  final RowStyle rowStyle;

  /// カードやラベルを囲む線の色。null のときは囲まない。
  final Color? frame;

  /// チェックしたあとも残す、チェックボックスの枠線の色。null のときは残さない。
  final Color? checkedOutline;

  /// true のとき、行の区切り線を点線にする。
  final bool dashedSeparator;

  /// ボタンの角の丸み。null のときは標準の形（両端が半円）。
  final double? buttonRadius;

  /// 画面の左に引く、ノートの余白の線の色。null のときは引かない。
  final Color? marginLine;

  /// カードを囲む線の太さ。
  static const double frameWidth = 2;

  /// 完了した割合 [ratio]（0〜1）に応じた、進み具合の円の色を返す。
  Color progressColor(double ratio) {
    final value = ratio.clamp(0.0, 1.0);
    for (var i = 1; i < progressStops.length; i++) {
      final (endAt, endColor) = progressStops[i];
      if (value <= endAt) {
        final (startAt, startColor) = progressStops[i - 1];
        final t = (value - startAt) / (endAt - startAt);
        return Color.lerp(startColor, endColor, t)!;
      }
    }
    return progressStops.last.$2;
  }

  @override
  AppDesign copyWith() => this;

  /// デザインは途中の状態を作らず、一度に切り替える。
  @override
  AppDesign lerp(AppDesign? other, double t) => t < 0.5 ? this : other ?? this;
}

const Color _popInk = Color(0xFF3D2352);
const Color _noteInk = Color(0xFF22355C);
const Color _noteRed = Color(0xFFD0342C);

const Map<AppDesignId, AppDesign> _designs = {
  // iPhone の純正アプリのような、白黒を基調にした配色。
  AppDesignId.simple: AppDesign(
    background: Color(0xFFF2F2F7),
    card: Colors.white,
    ink: Color(0xFF111111),
    secondary: Color(0xFF8E8E93),
    separator: Color(0xFFE5E5EA),
    outline: Color(0xFFC7C7CC),
    primary: Color(0xFF111111),
    onPrimary: Colors.white,
    fab: Color(0xFF111111),
    onFab: Colors.white,
    checkFill: Color(0xFF111111),
    checkMark: Colors.white,
    complete: Color(0xFF1E9E4A),
    // 始めは落ち着いた青で、進むにつれて青緑、緑へと変わり、ゴールに近づく感じを出す。
    progressStops: [
      (0.0, Color(0xFF4A78D9)),
      (0.5, Color(0xFF1D9E8C)),
      (1.0, Color(0xFF4CAF2E)),
    ],
    cardRadius: 12,
    labelRadius: 10,
    dialogRadius: 16,
    menuRadius: 12,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
  ),
  AppDesignId.natural: AppDesign(
    strongLabels: true,
    background: Color(0xFFF6EFE2),
    card: Color(0xFFFFFCF5),
    ink: Color(0xFF43352A),
    secondary: Color(0xFF75644F),
    separator: Color(0xFFE3D7C3),
    outline: Color(0xFFC9B79F),
    primary: Color(0xFF45684A),
    onPrimary: Colors.white,
    fab: Color(0xFF4F7350),
    onFab: Colors.white,
    checkFill: Color(0xFF4F7350),
    checkMark: Colors.white,
    complete: Color(0xFF3F6B45),
    progressStops: [(0.0, Color(0xFF9C5218)), (1.0, Color(0xFF3F6B45))],
    cardRadius: 18,
    labelRadius: 12,
    dialogRadius: 22,
    menuRadius: 16,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(6)),
    ),
    fabShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(18)),
    ),
    rowStyle: RowStyle.separate,
  ),
  AppDesignId.dark: AppDesign(
    isDark: true,
    background: Color(0xFF12161F),
    card: Color(0xFF1D2431),
    ink: Color(0xFFEEF2F8),
    secondary: Color(0xFF93A0B4),
    separator: Color(0xFF2D3646),
    outline: Color(0xFF6B7990),
    primary: Color(0xFF5CC8F2),
    onPrimary: Color(0xFF0B2431),
    fab: Color(0xFF5CC8F2),
    onFab: Color(0xFF0B2431),
    checkFill: Color(0xFF5CC8F2),
    checkMark: Color(0xFF0B2431),
    complete: Color(0xFF6EE7A8),
    progressStops: [(0.0, Color(0xFF5CC8F2)), (1.0, Color(0xFF6EE7A8))],
    cardRadius: 4,
    labelRadius: 3,
    dialogRadius: 8,
    menuRadius: 6,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(3)),
    ),
    fabShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
    ),
    buttonRadius: 4,
  ),
  AppDesignId.pop: AppDesign(
    background: Color(0xFFFFE9F1),
    card: Colors.white,
    ink: _popInk,
    secondary: Color(0xFF755A87),
    separator: Color(0xFFD9BFE3),
    outline: _popInk,
    primary: Color(0xFFB81E5E),
    onPrimary: Colors.white,
    fab: Color(0xFFFF5C93),
    onFab: _popInk,
    checkFill: Color(0xFFFFD23F),
    checkMark: _popInk,
    complete: Color(0xFF7A3FC0),
    progressStops: [(0.0, Color(0xFFC2145B)), (1.0, Color(0xFF7A3FC0))],
    cardRadius: 22,
    labelRadius: 20,
    dialogRadius: 26,
    menuRadius: 18,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(
      side: BorderSide(color: _popInk, width: AppDesign.frameWidth),
    ),
    frame: _popInk,
    checkedOutline: _popInk,
    dashedSeparator: true,
  ),
  AppDesignId.note: AppDesign(
    background: Color(0xFFFFFEFA),
    card: Color(0xFFFFFEFA),
    ink: _noteInk,
    secondary: Color(0xFF5F6A82),
    separator: Color(0xFFC9D8EA),
    outline: _noteInk,
    primary: _noteInk,
    onPrimary: Colors.white,
    fab: _noteInk,
    onFab: Colors.white,
    checkFill: Colors.transparent,
    checkMark: _noteRed,
    complete: _noteRed,
    progressStops: [(0.0, _noteRed), (1.0, _noteRed)],
    cardRadius: 0,
    labelRadius: 0,
    dialogRadius: 4,
    menuRadius: 4,
    checkboxShape: RoundedRectangleBorder(),
    fabShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(4)),
    ),
    rowStyle: RowStyle.ruled,
    checkedOutline: _noteInk,
    buttonRadius: 2,
    marginLine: Color(0xFFE58A8A),
  ),
};

/// 画面の左に、ノートの余白の線を縦に引く形。上のバーと画面の本体の両方に使う。
class MarginLineBorder extends ShapeBorder {
  const MarginLineBorder(this.color);

  final Color color;

  /// 画面の左端から線までの距離。一覧の余白（16）の内側に収める。
  static const double _left = 9;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRect(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRect(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawRect(
      Rect.fromLTWH(rect.left + _left, rect.top, 1, rect.height),
      Paint()..color = color,
    );
  }

  @override
  ShapeBorder scale(double t) => this;
}

/// 画面の本体を包み、デザインに余白の線があれば後ろに引く。
class DesignBackground extends StatelessWidget {
  const DesignBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final color = AppDesign.of(context).marginLine;
    // どのデザインでも同じ部品で包み、切り替えても一覧のスクロール位置を保つ。
    return DecoratedBox(
      decoration: color == null
          ? const BoxDecoration()
          : ShapeDecoration(shape: MarginLineBorder(color)),
      child: child,
    );
  }
}
