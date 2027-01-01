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
  AppDesignId.black: AppDesign(
    isDark: true,
    background: Color(0xFF000000),
    card: Color(0xFF161616),
    ink: Color(0xFFF5F5F5),
    secondary: Color(0xFFA3A3A3),
    separator: Color(0xFF303030),
    outline: Color(0xFF7A7A7A),
    primary: Color(0xFFF5F5F5),
    onPrimary: Color(0xFF000000),
    fab: Color(0xFFF5F5F5),
    onFab: Color(0xFF000000),
    checkFill: Color(0xFFF5F5F5),
    checkMark: Color(0xFF000000),
    complete: Color(0xFF7BE495),
    progressStops: [(0.0, Color(0xFFBDBDBD)), (1.0, Color(0xFF7BE495))],
    cardRadius: 16,
    labelRadius: 12,
    dialogRadius: 20,
    menuRadius: 14,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
  ),
  AppDesignId.cafe: AppDesign(
    background: Color(0xFFE9DAC7),
    card: Color(0xFFFFFAF2),
    ink: Color(0xFF47301F),
    secondary: Color(0xFF6F5541),
    separator: Color(0xFFE6D6C1),
    track: Color(0xFFCFB99F),
    outline: Color(0xFFB59A7D),
    primary: Color(0xFF80512F),
    onPrimary: Colors.white,
    fab: Color(0xFF80512F),
    onFab: Colors.white,
    checkFill: Color(0xFF80512F),
    checkMark: Colors.white,
    complete: Color(0xFF6B3E1E),
    progressStops: [(0.0, Color(0xFF8A4B1F)), (1.0, Color(0xFF6B3E1E))],
    cardRadius: 16,
    labelRadius: 12,
    dialogRadius: 20,
    menuRadius: 14,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
  ),
  AppDesignId.sakura: AppDesign(
    background: Color(0xFFFDF0F3),
    card: Colors.white,
    ink: Color(0xFF55303D),
    secondary: Color(0xFF85596A),
    separator: Color(0xFFF5DCE3),
    track: Color(0xFFF3CFDA),
    outline: Color(0xFFDDA3B4),
    primary: Color(0xFFA83F63),
    onPrimary: Colors.white,
    fab: Color(0xFFF2A7BC),
    onFab: Color(0xFF55303D),
    checkFill: Color(0xFFF2A7BC),
    checkMark: Color(0xFF55303D),
    complete: Color(0xFF4A7337),
    progressStops: [(0.0, Color(0xFFB5446B)), (1.0, Color(0xFF4A7337))],
    cardRadius: 20,
    labelRadius: 16,
    dialogRadius: 24,
    menuRadius: 16,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
    rowStyle: RowStyle.separate,
  ),
  // 深い赤の背景に、薄いピンクのカードを置く。背景とカードで文字の色が違う。
  AppDesignId.wine: AppDesign(
    background: Color(0xFF521426),
    card: Color(0xFFFBEDEE),
    ink: Color(0xFFFCEBED),
    cardInk: Color(0xFF45101F),
    secondary: Color(0xFFDDB0B8),
    cardSecondary: Color(0xFF855460),
    separator: Color(0xFFEFD3D7),
    track: Color(0xFF7A3347),
    outline: Color(0xFFBE8792),
    primary: Color(0xFF8A1F3D),
    onPrimary: Colors.white,
    fab: Color(0xFFE8B96A),
    onFab: Color(0xFF45101F),
    checkFill: Color(0xFF8A1F3D),
    checkMark: Colors.white,
    complete: Color(0xFFF2CF8A),
    progressStops: [(0.0, Color(0xFFF0A3B1)), (1.0, Color(0xFFF2CF8A))],
    cardRadius: 10,
    labelRadius: 8,
    dialogRadius: 14,
    menuRadius: 10,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(5)),
    ),
    fabShape: CircleBorder(),
    buttonRadius: 8,
  ),
  AppDesignId.lemon: AppDesign(
    background: Color(0xFFFFF9C9),
    card: Colors.white,
    ink: Color(0xFF26324D),
    secondary: Color(0xFF5E6473),
    separator: Color(0xFFF0E8A8),
    track: Color(0xFFEBDF8C),
    outline: Color(0xFFC2B04A),
    primary: Color(0xFF2F4A80),
    onPrimary: Colors.white,
    fab: Color(0xFFFFDE2E),
    onFab: Color(0xFF26324D),
    checkFill: Color(0xFFFFDE2E),
    checkMark: Color(0xFF26324D),
    complete: Color(0xFF2E6B3A),
    progressStops: [(0.0, Color(0xFF806200)), (1.0, Color(0xFF2E6B3A))],
    cardRadius: 14,
    labelRadius: 10,
    dialogRadius: 18,
    menuRadius: 12,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(6)),
    ),
    fabShape: CircleBorder(),
    stripe: Color(0xFFFFDE2E),
  ),
  AppDesignId.terracotta: AppDesign(
    background: Color(0xFFF5DDCF),
    card: Color(0xFFFFF8F3),
    ink: Color(0xFF4A2117),
    secondary: Color(0xFF7D4D3D),
    separator: Color(0xFFEFD5C7),
    track: Color(0xFFE2B9A4),
    outline: Color(0xFFCB927A),
    primary: Color(0xFF9C4023),
    onPrimary: Colors.white,
    fab: Color(0xFFB04E2D),
    onFab: Colors.white,
    checkFill: Color(0xFFB04E2D),
    checkMark: Colors.white,
    complete: Color(0xFF4A6132),
    progressStops: [(0.0, Color(0xFF9C4023)), (1.0, Color(0xFF4A6132))],
    cardRadius: 6,
    labelRadius: 4,
    dialogRadius: 10,
    menuRadius: 6,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(4)),
    ),
    fabShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    buttonRadius: 6,
  ),
  AppDesignId.mint: AppDesign(
    background: Color(0xFFDFF6EE),
    card: Colors.white,
    ink: Color(0xFF12423D),
    secondary: Color(0xFF44706A),
    separator: Color(0xFFD0EBE2),
    track: Color(0xFFB4DFD1),
    outline: Color(0xFF7FB8A9),
    primary: Color(0xFF0C6E62),
    onPrimary: Colors.white,
    fab: Color(0xFF6FD3B7),
    onFab: Color(0xFF0B3B36),
    checkFill: Color(0xFF6FD3B7),
    checkMark: Color(0xFF0B3B36),
    complete: Color(0xFF0C6E62),
    progressStops: [(0.0, Color(0xFF1F6A94)), (1.0, Color(0xFF0C6E62))],
    cardRadius: 20,
    labelRadius: 16,
    dialogRadius: 24,
    menuRadius: 16,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
  ),
  AppDesignId.matcha: AppDesign(
    background: Color(0xFFDDE3BF),
    card: Color(0xFFFCFBF0),
    ink: Color(0xFF2F3A1B),
    secondary: Color(0xFF55603A),
    separator: Color(0xFFDADFBE),
    track: Color(0xFFBCC792),
    outline: Color(0xFF95A368),
    primary: Color(0xFF4F6322),
    onPrimary: Colors.white,
    fab: Color(0xFF5E752A),
    onFab: Colors.white,
    checkFill: Color(0xFF5E752A),
    checkMark: Colors.white,
    complete: Color(0xFF3F5A1C),
    progressStops: [(0.0, Color(0xFF7A4A1E)), (1.0, Color(0xFF3F5A1C))],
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
    rowStyle: RowStyle.separate,
    buttonRadius: 4,
  ),
  // 深い緑の背景に、生成り色のカードを置く。背景とカードで文字の色が違う。
  AppDesignId.forest: AppDesign(
    background: Color(0xFF17382B),
    card: Color(0xFFF3F0E0),
    ink: Color(0xFFEDF3E6),
    cardInk: Color(0xFF17382B),
    secondary: Color(0xFFA9C2B0),
    cardSecondary: Color(0xFF53685B),
    separator: Color(0xFFDAD9C3),
    track: Color(0xFF345948),
    outline: Color(0xFF8AA08F),
    primary: Color(0xFF26593F),
    onPrimary: Colors.white,
    fab: Color(0xFFE3B34C),
    onFab: Color(0xFF17382B),
    checkFill: Color(0xFF26593F),
    checkMark: Colors.white,
    complete: Color(0xFFF0CD78),
    progressStops: [(0.0, Color(0xFF8FD0A4)), (1.0, Color(0xFFF0CD78))],
    cardRadius: 14,
    labelRadius: 10,
    dialogRadius: 18,
    menuRadius: 12,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(6)),
    ),
    fabShape: CircleBorder(),
  ),
  AppDesignId.soda: AppDesign(
    background: Color(0xFFD6F3FC),
    card: Colors.white,
    ink: Color(0xFF0E3D52),
    secondary: Color(0xFF3F6A7D),
    separator: Color(0xFFCDEAF4),
    track: Color(0xFFA9DCED),
    outline: Color(0xFF6DB6CF),
    primary: Color(0xFF006A8E),
    onPrimary: Colors.white,
    fab: Color(0xFF4CC9F0),
    onFab: Color(0xFF0A3143),
    checkFill: Color(0xFF4CC9F0),
    checkMark: Color(0xFF0A3143),
    complete: Color(0xFF00695A),
    progressStops: [(0.0, Color(0xFF00658A)), (1.0, Color(0xFF00695A))],
    cardRadius: 24,
    labelRadius: 20,
    dialogRadius: 26,
    menuRadius: 18,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
    rowStyle: RowStyle.separate,
  ),
  // ジーンズの青い背景に白いカード。点線の区切りと金茶色で、縫い目の糸に見立てる。
  AppDesignId.denim: AppDesign(
    background: Color(0xFF2F4B6E),
    card: Color(0xFFF7F8FA),
    ink: Color(0xFFF2F6FB),
    cardInk: Color(0xFF1F3450),
    secondary: Color(0xFFBDCCDF),
    cardSecondary: Color(0xFF55677F),
    separator: Color(0xFFE0B77A),
    track: Color(0xFF4B678B),
    outline: Color(0xFF8397B0),
    primary: Color(0xFF2F4B6E),
    onPrimary: Colors.white,
    fab: Color(0xFFE2A552),
    onFab: Color(0xFF1F3450),
    checkFill: Color(0xFF2F4B6E),
    checkMark: Colors.white,
    complete: Color(0xFFF5CE8E),
    progressStops: [(0.0, Color(0xFFA9CBF2)), (1.0, Color(0xFFF5CE8E))],
    cardRadius: 8,
    labelRadius: 6,
    dialogRadius: 12,
    menuRadius: 8,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(4)),
    ),
    fabShape: CircleBorder(),
    dashedSeparator: true,
    buttonRadius: 6,
  ),
  AppDesignId.lavender: AppDesign(
    background: Color(0xFFEFE8FA),
    card: Colors.white,
    ink: Color(0xFF38285A),
    secondary: Color(0xFF675788),
    separator: Color(0xFFE3D9F3),
    track: Color(0xFFD3C3EC),
    outline: Color(0xFFAB97D0),
    primary: Color(0xFF66459F),
    onPrimary: Colors.white,
    fab: Color(0xFFB79CE6),
    onFab: Color(0xFF2B1D49),
    checkFill: Color(0xFFB79CE6),
    checkMark: Color(0xFF2B1D49),
    complete: Color(0xFF8A2F7C),
    progressStops: [(0.0, Color(0xFF4F55A8)), (1.0, Color(0xFF8A2F7C))],
    cardRadius: 18,
    labelRadius: 14,
    dialogRadius: 22,
    menuRadius: 16,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
  ),
  AppDesignId.galaxy: AppDesign(
    isDark: true,
    background: Color(0xFF1A1230),
    card: Color(0xFF2A1F49),
    ink: Color(0xFFF2EDFF),
    secondary: Color(0xFFB3A6D4),
    separator: Color(0xFF40336A),
    outline: Color(0xFF8273B0),
    primary: Color(0xFFC9B0FF),
    onPrimary: Color(0xFF1F1240),
    fab: Color(0xFFFFD95E),
    onFab: Color(0xFF1F1240),
    checkFill: Color(0xFFFFD95E),
    checkMark: Color(0xFF1F1240),
    complete: Color(0xFFFFD95E),
    progressStops: [(0.0, Color(0xFFC9B0FF)), (1.0, Color(0xFFFFD95E))],
    cardRadius: 16,
    labelRadius: 12,
    dialogRadius: 20,
    menuRadius: 14,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
  ),
  AppDesignId.snow: AppDesign(
    background: Color(0xFFFFFFFF),
    card: Color(0xFFF3F5F7),
    ink: Color(0xFF1F2933),
    secondary: Color(0xFF5B6672),
    separator: Color(0xFFDFE3E8),
    track: Color(0xFFDDE1E6),
    outline: Color(0xFFA9B2BC),
    primary: Color(0xFF3A4653),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFF3A4653),
    onFab: Color(0xFFFFFFFF),
    checkFill: Color(0xFF3A4653),
    checkMark: Color(0xFFFFFFFF),
    complete: Color(0xFF1F7A4D),
    progressStops: [(0.0, Color(0xFF3F5F8A)), (1.0, Color(0xFF1F7A4D))],
    cardRadius: 14,
    labelRadius: 10,
    dialogRadius: 18,
    menuRadius: 12,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(6)),
    ),
    fabShape: CircleBorder(),
  ),
  AppDesignId.milk: AppDesign(
    background: Color(0xFFFBF7EF),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF3B3630),
    secondary: Color(0xFF6E665C),
    separator: Color(0xFFECE6DB),
    track: Color(0xFFE2DACB),
    outline: Color(0xFFBDB3A3),
    primary: Color(0xFF5F5648),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFF5F5648),
    onFab: Color(0xFFFFFFFF),
    checkFill: Color(0xFF5F5648),
    checkMark: Color(0xFFFFFFFF),
    complete: Color(0xFF4F6B3A),
    progressStops: [(0.0, Color(0xFF8A5A2B)), (1.0, Color(0xFF4F6B3A))],
    cardRadius: 20,
    labelRadius: 16,
    dialogRadius: 24,
    menuRadius: 16,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
    rowStyle: RowStyle.separate,
  ),
  AppDesignId.panda: AppDesign(
    background: Color(0xFF1A1A1A),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFFF5F5F5),
    cardInk: Color(0xFF1A1A1A),
    secondary: Color(0xFFB5B5B5),
    cardSecondary: Color(0xFF666666),
    separator: Color(0xFFE2E2E2),
    track: Color(0xFF444444),
    outline: Color(0xFF9A9A9A),
    primary: Color(0xFF1A1A1A),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFFFFFFFF),
    onFab: Color(0xFF1A1A1A),
    checkFill: Color(0xFF1A1A1A),
    checkMark: Color(0xFFFFFFFF),
    complete: Color(0xFF8FE3A5),
    progressStops: [(0.0, Color(0xFFD0D0D0)), (1.0, Color(0xFF8FE3A5))],
    cardRadius: 20,
    labelRadius: 16,
    dialogRadius: 24,
    menuRadius: 16,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
  ),
  AppDesignId.sumi: AppDesign(
    isDark: true,
    background: Color(0xFF211E1B),
    card: Color(0xFF2E2A26),
    ink: Color(0xFFF3EEE6),
    secondary: Color(0xFFB8AFA2),
    separator: Color(0xFF453F38),
    outline: Color(0xFF8C8377),
    primary: Color(0xFFE8D9B8),
    onPrimary: Color(0xFF211E1B),
    fab: Color(0xFFC23B2C),
    onFab: Color(0xFFFFFFFF),
    checkFill: Color(0xFFE8D9B8),
    checkMark: Color(0xFF211E1B),
    complete: Color(0xFFF0C66E),
    progressStops: [(0.0, Color(0xFFC9BFAE)), (1.0, Color(0xFFF0C66E))],
    cardRadius: 6,
    labelRadius: 4,
    dialogRadius: 10,
    menuRadius: 6,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(4)),
    ),
    fabShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    buttonRadius: 6,
  ),
  AppDesignId.chocolate: AppDesign(
    isDark: true,
    background: Color(0xFF2A1710),
    card: Color(0xFF3D251B),
    ink: Color(0xFFFBEDE0),
    secondary: Color(0xFFCDB2A0),
    separator: Color(0xFF5A3B2E),
    outline: Color(0xFF9C7B69),
    primary: Color(0xFFF2B6A0),
    onPrimary: Color(0xFF2A1710),
    fab: Color(0xFFF2B6A0),
    onFab: Color(0xFF2A1710),
    checkFill: Color(0xFFF2B6A0),
    checkMark: Color(0xFF2A1710),
    complete: Color(0xFFF7D9A0),
    progressStops: [(0.0, Color(0xFFF2B6A0)), (1.0, Color(0xFFF7D9A0))],
    cardRadius: 14,
    labelRadius: 10,
    dialogRadius: 18,
    menuRadius: 12,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(6)),
    ),
    fabShape: CircleBorder(),
  ),
  AppDesignId.rose: AppDesign(
    background: Color(0xFFEBD0D2),
    card: Color(0xFFFFF9F8),
    ink: Color(0xFF4D2A30),
    secondary: Color(0xFF75505A),
    separator: Color(0xFFEBD8D8),
    track: Color(0xFFD6B0B5),
    outline: Color(0xFFBF929A),
    primary: Color(0xFF8F4553),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFF8F4553),
    onFab: Color(0xFFFFFFFF),
    checkFill: Color(0xFF8F4553),
    checkMark: Color(0xFFFFFFFF),
    complete: Color(0xFF5A4A2E),
    progressStops: [(0.0, Color(0xFF8F3F50)), (1.0, Color(0xFF5A4A2E))],
    cardRadius: 14,
    labelRadius: 10,
    dialogRadius: 18,
    menuRadius: 12,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(6)),
    ),
    fabShape: CircleBorder(),
  ),
  AppDesignId.magenta: AppDesign(
    background: Color(0xFFFFB0D3),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF4F0E32),
    secondary: Color(0xFF7A2C57),
    separator: Color(0xFFF8D3E5),
    track: Color(0xFFF288B9),
    outline: Color(0xFFE07BAE),
    primary: Color(0xFFB3126B),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFFC81473),
    onFab: Color(0xFFFFFFFF),
    checkFill: Color(0xFFC81473),
    checkMark: Color(0xFFFFFFFF),
    complete: Color(0xFF5B2A8C),
    progressStops: [(0.0, Color(0xFF8F0F55)), (1.0, Color(0xFF5B2A8C))],
    cardRadius: 20,
    labelRadius: 16,
    dialogRadius: 24,
    menuRadius: 16,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
  ),
  AppDesignId.strawberry: AppDesign(
    background: Color(0xFFFDE3E1),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF541A1A),
    secondary: Color(0xFF864642),
    separator: Color(0xFFF6D4D1),
    track: Color(0xFFF2BDB8),
    outline: Color(0xFFDE9791),
    primary: Color(0xFFB3261E),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFFCC2F29),
    onFab: Color(0xFFFFFFFF),
    checkFill: Color(0xFFCC2F29),
    checkMark: Color(0xFFFFFFFF),
    complete: Color(0xFF3E6B2F),
    progressStops: [(0.0, Color(0xFFB3261E)), (1.0, Color(0xFF3E6B2F))],
    cardRadius: 20,
    labelRadius: 16,
    dialogRadius: 24,
    menuRadius: 16,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
    rowStyle: RowStyle.separate,
  ),
  AppDesignId.tomato: AppDesign(
    background: Color(0xFFC02424),
    card: Color(0xFFFFF6F2),
    ink: Color(0xFFFFFFFF),
    cardInk: Color(0xFF4A1310),
    secondary: Color(0xFFFFE3DE),
    cardSecondary: Color(0xFF855048),
    separator: Color(0xFFF2D9D2),
    track: Color(0xFF8F1818),
    outline: Color(0xFFC98F86),
    primary: Color(0xFFB71C1C),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFFFFD84D),
    onFab: Color(0xFF4A1310),
    checkFill: Color(0xFFB71C1C),
    checkMark: Color(0xFFFFFFFF),
    complete: Color(0xFFFFE680),
    progressStops: [(0.0, Color(0xFFFFFFFF)), (1.0, Color(0xFFFFE680))],
    cardRadius: 14,
    labelRadius: 10,
    dialogRadius: 18,
    menuRadius: 12,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(6)),
    ),
    fabShape: CircleBorder(),
  ),
  AppDesignId.ruby: AppDesign(
    isDark: true,
    background: Color(0xFF1F0A0D),
    card: Color(0xFF35141A),
    ink: Color(0xFFFFECEC),
    secondary: Color(0xFFD3A5A8),
    separator: Color(0xFF552830),
    outline: Color(0xFF9E6A70),
    primary: Color(0xFFFF9A97),
    onPrimary: Color(0xFF3A0A10),
    fab: Color(0xFFF0585C),
    onFab: Color(0xFF1F0A0D),
    checkFill: Color(0xFFF0585C),
    checkMark: Color(0xFF1F0A0D),
    complete: Color(0xFFFFD08A),
    progressStops: [(0.0, Color(0xFFFF9A97)), (1.0, Color(0xFFFFD08A))],
    cardRadius: 6,
    labelRadius: 4,
    dialogRadius: 10,
    menuRadius: 6,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(4)),
    ),
    fabShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    buttonRadius: 6,
  ),
  AppDesignId.mikan: AppDesign(
    background: Color(0xFFFFDDB0),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF4D2600),
    secondary: Color(0xFF7D4A14),
    separator: Color(0xFFFBE0BF),
    track: Color(0xFFF5BE7C),
    outline: Color(0xFFE29A4A),
    primary: Color(0xFFA84300),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFFFF8C1A),
    onFab: Color(0xFF3D1D00),
    checkFill: Color(0xFFFF8C1A),
    checkMark: Color(0xFF3D1D00),
    complete: Color(0xFF3F6420),
    progressStops: [(0.0, Color(0xFFA33C00)), (1.0, Color(0xFF3F6420))],
    cardRadius: 20,
    labelRadius: 16,
    dialogRadius: 24,
    menuRadius: 16,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
  ),
  AppDesignId.carrot: AppDesign(
    background: Color(0xFFF28C28),
    card: Color(0xFFFFF9F0),
    ink: Color(0xFF341700),
    cardInk: Color(0xFF3A1A00),
    secondary: Color(0xFF4A2200),
    cardSecondary: Color(0xFF7D5230),
    separator: Color(0xFFF5E0C8),
    track: Color(0xFFC96A0E),
    outline: Color(0xFFCF9A60),
    primary: Color(0xFFA84300),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFF3A1A00),
    onFab: Color(0xFFFFE2BD),
    checkFill: Color(0xFFA84300),
    checkMark: Color(0xFFFFFFFF),
    complete: Color(0xFF17381A),
    progressStops: [(0.0, Color(0xFF5A1E00)), (1.0, Color(0xFF17381A))],
    cardRadius: 14,
    labelRadius: 10,
    dialogRadius: 18,
    menuRadius: 12,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(6)),
    ),
    fabShape: CircleBorder(),
  ),
  AppDesignId.custard: AppDesign(
    background: Color(0xFFFBEFB9),
    card: Color(0xFFFFFDF3),
    ink: Color(0xFF4A3C14),
    secondary: Color(0xFF6F5E2C),
    separator: Color(0xFFF0E4B4),
    track: Color(0xFFE5D38A),
    outline: Color(0xFFC4AE5E),
    primary: Color(0xFF7B5F10),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFFF2C94C),
    onFab: Color(0xFF4A3C14),
    checkFill: Color(0xFFF2C94C),
    checkMark: Color(0xFF4A3C14),
    complete: Color(0xFF55662A),
    progressStops: [(0.0, Color(0xFF8A5200)), (1.0, Color(0xFF55662A))],
    cardRadius: 20,
    labelRadius: 16,
    dialogRadius: 24,
    menuRadius: 16,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
    rowStyle: RowStyle.separate,
  ),
  AppDesignId.sunflower: AppDesign(
    background: Color(0xFFFFD83D),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF3B2A00),
    secondary: Color(0xFF5E4700),
    separator: Color(0xFFF7E7A8),
    track: Color(0xFFD9AE0E),
    outline: Color(0xFFC79A12),
    primary: Color(0xFF7A5600),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFF5A3A12),
    onFab: Color(0xFFFFFFFF),
    checkFill: Color(0xFF7A5600),
    checkMark: Color(0xFFFFFFFF),
    complete: Color(0xFF2B5A26),
    progressStops: [(0.0, Color(0xFF7A3A00)), (1.0, Color(0xFF2B5A26))],
    cardRadius: 14,
    labelRadius: 10,
    dialogRadius: 18,
    menuRadius: 12,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(6)),
    ),
    fabShape: CircleBorder(),
  ),
  AppDesignId.gold: AppDesign(
    isDark: true,
    background: Color(0xFF1D1A10),
    card: Color(0xFF2C2819),
    ink: Color(0xFFFBF3D5),
    secondary: Color(0xFFC9BC8C),
    separator: Color(0xFF4A4329),
    outline: Color(0xFF93875A),
    primary: Color(0xFFF2CC4D),
    onPrimary: Color(0xFF1D1A10),
    fab: Color(0xFFF2CC4D),
    onFab: Color(0xFF1D1A10),
    checkFill: Color(0xFFF2CC4D),
    checkMark: Color(0xFF1D1A10),
    complete: Color(0xFFFFE89A),
    progressStops: [(0.0, Color(0xFFD9B13B)), (1.0, Color(0xFFFFE89A))],
    cardRadius: 6,
    labelRadius: 4,
    dialogRadius: 10,
    menuRadius: 6,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(4)),
    ),
    fabShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    buttonRadius: 6,
    frame: Color(0xFF7A6B34),
    frameWidth: 1,
  ),
  AppDesignId.clover: AppDesign(
    background: Color(0xFFBFE8B0),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF17401A),
    secondary: Color(0xFF3D6438),
    separator: Color(0xFFD3EDCA),
    track: Color(0xFF8FCB7E),
    outline: Color(0xFF74B066),
    primary: Color(0xFF1E7A2E),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFF1E7A2E),
    onFab: Color(0xFFFFFFFF),
    checkFill: Color(0xFF1E7A2E),
    checkMark: Color(0xFFFFFFFF),
    complete: Color(0xFF17602A),
    progressStops: [(0.0, Color(0xFF6B4A00)), (1.0, Color(0xFF17602A))],
    cardRadius: 20,
    labelRadius: 16,
    dialogRadius: 24,
    menuRadius: 16,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
  ),
  AppDesignId.wisteria: AppDesign(
    background: Color(0xFFD9C8F0),
    card: Color(0xFFFFFDFF),
    ink: Color(0xFF3A2363),
    secondary: Color(0xFF5F4789),
    separator: Color(0xFFE4D9F3),
    track: Color(0xFFBBA2DF),
    outline: Color(0xFFA58CCB),
    primary: Color(0xFF6B3FA8),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFF6B3FA8),
    onFab: Color(0xFFFFFFFF),
    checkFill: Color(0xFF6B3FA8),
    checkMark: Color(0xFFFFFFFF),
    complete: Color(0xFF7A2368),
    progressStops: [(0.0, Color(0xFF4A3FA0)), (1.0, Color(0xFF7A2368))],
    cardRadius: 14,
    labelRadius: 10,
    dialogRadius: 18,
    menuRadius: 12,
    checkboxShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(6)),
    ),
    fabShape: CircleBorder(),
    rowStyle: RowStyle.separate,
  ),
  AppDesignId.grape: AppDesign(
    background: Color(0xFF3B1F57),
    card: Color(0xFFF6F0FB),
    ink: Color(0xFFF6EEFF),
    cardInk: Color(0xFF331A4C),
    secondary: Color(0xFFC9B4E0),
    cardSecondary: Color(0xFF6C5884),
    separator: Color(0xFFE2D6EE),
    track: Color(0xFF5B3B7C),
    outline: Color(0xFFA48FBD),
    primary: Color(0xFF5E3288),
    onPrimary: Color(0xFFFFFFFF),
    fab: Color(0xFFC5E06B),
    onFab: Color(0xFF2B1542),
    checkFill: Color(0xFF5E3288),
    checkMark: Color(0xFFFFFFFF),
    complete: Color(0xFFD9EE94),
    progressStops: [(0.0, Color(0xFFD9B3FF)), (1.0, Color(0xFFD9EE94))],
    cardRadius: 20,
    labelRadius: 16,
    dialogRadius: 24,
    menuRadius: 16,
    checkboxShape: CircleBorder(),
    fabShape: CircleBorder(),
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
