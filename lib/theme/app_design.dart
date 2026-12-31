import 'package:flutter/material.dart';

import '../models/app_design_id.dart';
import '../models/app_shape_id.dart';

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
    this.rowStyle = RowStyle.grouped,
    this.frame,
    this.frameWidth = 2,
    this.framedLabels = false,
    this.stripe,
    this.track,
    Color? cardInk,
    Color? cardSecondary,
    this.checkedOutline,
    this.dashedSeparator = false,
    this.buttonRadius,
    this.chipRadius,
    this.selectionShape = const CircleBorder(),
    this.marginLine,
  }) : cardInk = cardInk ?? ink,
       cardSecondary = cardSecondary ?? secondary;

  /// 今の画面に適用されているデザイン。
  static AppDesign of(BuildContext context) =>
      Theme.of(context).extension<AppDesign>() ?? _designs[AppDesignId.simple]!;

  /// [id] のデザイン。[shape] を選ぶと、色や飾りはそのままで角の丸みだけを変える。
  static AppDesign byId(AppDesignId id, [AppShapeId shape = AppShapeId.auto]) =>
      _shapedDesigns.putIfAbsent((
        id,
        shape,
      ), () => _designs[id]!._withShape(shape));

  static final Map<(AppDesignId, AppShapeId), AppDesign> _shapedDesigns = {};

  /// 暗い背景のデザインなら true。
  final bool isDark;

  /// 画面の背景。
  final Color background;

  /// カードの背景。
  final Color card;

  /// 背景の上の文字の色。
  final Color ink;

  /// カードやダイアログの上の文字の色。指定しなければ [ink] と同じ。
  final Color cardInk;

  /// 補足の文字や、チェック済みの持ち物の色。
  final Color secondary;

  /// カードやダイアログの上での [secondary]。指定しなければ [secondary] と同じ。
  final Color cardSecondary;

  /// 暗い背景に明るいカードのように、背景とカードで文字の色が違うなら true。
  bool get hasContrastingCard => ink != cardInk;

  /// 背景に溶け込むカテゴリの色を囲む線の色。
  Color get labelOutline => hasContrastingCard ? outline : secondary;

  /// 行の区切り線。
  final Color separator;

  /// 進み具合の円の下地。null のときは [separator] と同じ。
  final Color? track;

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
  final OutlinedBorder fabShape;

  final RowStyle rowStyle;

  /// カードやダイアログを囲む線の色と太さ。色が null のときは囲まない。
  final Color? frame;
  final double frameWidth;

  /// true のとき、カテゴリのラベルもすべて [frame] の色で囲む。
  final bool framedLabels;

  /// カードの左端に引く太い線の色。null のときは引かない。
  final Color? stripe;

  /// チェックしたあとも残す、チェックボックスの枠線の色。null のときは残さない。
  final Color? checkedOutline;

  /// true のとき、行の区切り線を点線にする。
  final bool dashedSeparator;

  /// ボタンの角の丸み。null のときは標準の形（両端が半円）。
  final double? buttonRadius;

  /// カテゴリを選ぶ小さなボタンの角の丸み。null のときは標準の形。
  final double? chipRadius;

  /// 選択モードで使うチェックボックスの形。
  final OutlinedBorder selectionShape;

  /// 画面の左に引く、ノートの余白の線の色。null のときは引かない。
  final Color? marginLine;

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

  /// 角の丸みを [shape] に合わせて変えたデザインを返す。
  AppDesign _withShape(AppShapeId shape) => switch (shape) {
    AppShapeId.auto => this,
    AppShapeId.square => _reshaped(
      card: 0,
      label: 0,
      dialog: 0,
      menu: 0,
      button: 0,
      chip: 0,
      checkbox: const RoundedRectangleBorder(),
      fab: const RoundedRectangleBorder(),
    ),
    AppShapeId.rounded => _reshaped(
      card: 12,
      label: 7,
      dialog: 14,
      menu: 10,
      button: 10,
      chip: 8,
      checkbox: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(5)),
      ),
      fab: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),
    AppShapeId.round => _reshaped(
      card: 22,
      label: 20,
      dialog: 26,
      menu: 18,
      button: null,
      chip: 20,
      checkbox: const CircleBorder(),
      fab: const CircleBorder(),
    ),
  };

  AppDesign _reshaped({
    required double card,
    required double label,
    required double dialog,
    required double menu,
    required double? button,
    required double chip,
    required OutlinedBorder checkbox,
    required OutlinedBorder fab,
  }) {
    return AppDesign(
      background: background,
      card: this.card,
      ink: ink,
      cardInk: cardInk,
      secondary: secondary,
      cardSecondary: cardSecondary,
      separator: separator,
      track: track,
      outline: outline,
      primary: primary,
      onPrimary: onPrimary,
      fab: this.fab,
      onFab: onFab,
      checkFill: checkFill,
      checkMark: checkMark,
      complete: complete,
      progressStops: progressStops,
      isDark: isDark,
      rowStyle: rowStyle,
      frame: frame,
      frameWidth: frameWidth,
      framedLabels: framedLabels,
      stripe: stripe,
      checkedOutline: checkedOutline,
      dashedSeparator: dashedSeparator,
      marginLine: marginLine,
      cardRadius: card,
      labelRadius: label,
      dialogRadius: dialog,
      menuRadius: menu,
      buttonRadius: button,
      chipRadius: chip,
      checkboxShape: checkbox,
      selectionShape: checkbox,
      // ＋ボタンを囲む線があるデザインでは、線を残す。
      fabShape: fab.copyWith(side: fabShape.side),
    );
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
    fabShape: CircleBorder(side: BorderSide(color: _popInk, width: 2)),
    frame: _popInk,
    framedLabels: true,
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
  // 濃いこげ茶の背景に、カフェラテ色のカードを置く。背景とカードで文字の色が違う。
  AppDesignId.coffee: AppDesign(
    background: Color(0xFF3A2418),
    card: Color(0xFFF4E8D6),
    ink: Color(0xFFF7EBDA),
    cardInk: Color(0xFF3A2418),
    secondary: Color(0xFFCDB49B),
    cardSecondary: Color(0xFF735B48),
    separator: Color(0xFFDFCDB5),
    track: Color(0xFF5F4231),
    outline: Color(0xFFA98C70),
    primary: Color(0xFF6F4126),
    onPrimary: Colors.white,
    fab: Color(0xFFD9A566),
    onFab: Color(0xFF3A2418),
    checkFill: Color(0xFF6F4126),
    checkMark: Colors.white,
    complete: Color(0xFFF3D08C),
    progressStops: [(0.0, Color(0xFFD9A566)), (1.0, Color(0xFFF3D08C))],
    cardRadius: 14,
    labelRadius: 10,
    dialogRadius: 18,
    menuRadius: 12,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
  ),
  AppDesignId.marine: AppDesign(
    background: Color(0xFFE4F2FA),
    card: Colors.white,
    ink: Color(0xFF16305C),
    secondary: Color(0xFF4F6788),
    separator: Color(0xFFD5E4EF),
    track: Color(0xFFC5DDEB),
    outline: Color(0xFF7E9BBD),
    primary: Color(0xFF1D3F7A),
    onPrimary: Colors.white,
    fab: Color(0xFF1D3F7A),
    onFab: Colors.white,
    checkFill: Color(0xFF1D3F7A),
    checkMark: Colors.white,
    complete: Color(0xFF0A7058),
    progressStops: [(0.0, Color(0xFF0F659F)), (1.0, Color(0xFF0A7058))],
    cardRadius: 0,
    labelRadius: 3,
    dialogRadius: 6,
    menuRadius: 4,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(4)),
    ),
    fabShape: CircleBorder(),
    stripe: Color(0xFF1D3F7A),
    buttonRadius: 4,
  ),
  AppDesignId.sunset: AppDesign(
    background: Color(0xFFFFF0CC),
    card: Colors.white,
    ink: Color(0xFF4A2A12),
    secondary: Color(0xFF7A5B3A),
    separator: Color(0xFFF3DBA6),
    outline: Color(0xFFE6A65C),
    primary: Color(0xFFAD4700),
    onPrimary: Colors.white,
    fab: Color(0xFFF27A00),
    onFab: Color(0xFF3A1D00),
    checkFill: Color(0xFFF27A00),
    checkMark: Color(0xFF3A1D00),
    complete: Color(0xFFB3246B),
    progressStops: [(0.0, Color(0xFFB84300)), (1.0, Color(0xFFB3246B))],
    cardRadius: 28,
    labelRadius: 20,
    dialogRadius: 28,
    menuRadius: 20,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
    rowStyle: RowStyle.separate,
  ),
  AppDesignId.mono: AppDesign(
    isDark: true,
    background: Color(0xFF26282C),
    card: Color(0xFF33363B),
    ink: Color(0xFFF2F2F2),
    secondary: Color(0xFFB4B7BC),
    separator: Color(0xFF4A4E55),
    outline: Color(0xFF8D9197),
    primary: Color(0xFFF2F2F2),
    onPrimary: Color(0xFF26282C),
    fab: Color(0xFFF2F2F2),
    onFab: Color(0xFF26282C),
    checkFill: Color(0xFFF2F2F2),
    checkMark: Color(0xFF26282C),
    complete: Colors.white,
    progressStops: [(0.0, Color(0xFFB4B7BC)), (1.0, Colors.white)],
    cardRadius: 8,
    labelRadius: 4,
    dialogRadius: 10,
    menuRadius: 8,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(4)),
    ),
    fabShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
    ),
    frame: Color(0xFF7D8188),
    frameWidth: 1,
    buttonRadius: 6,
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

/// 画面の本体を包み、背景の上の文字の色を決める。デザインに余白の線があれば後ろに引く。
class DesignBackground extends StatelessWidget {
  const DesignBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    final color = design.marginLine;
    // どのデザインでも同じ部品で包み、切り替えても一覧のスクロール位置を保つ。
    return DecoratedBox(
      decoration: color == null
          ? const BoxDecoration()
          : ShapeDecoration(shape: MarginLineBorder(color)),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: design.ink),
        child: child,
      ),
    );
  }
}
