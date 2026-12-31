import 'package:flutter/material.dart';

import '../theme/app_design.dart';

/// スワイプで出てくるボタン1つ分の設定。
class SwipeAction {
  const SwipeAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;

  /// ボタンの背景色。文字とアイコンは、背景が暗ければ白、明るければ黒にする。
  final Color color;
  final VoidCallback onPressed;
}

/// 開いている行。別の行を開いたら、前に開いていた行を閉じるのに使う。
final ValueNotifier<Object?> _openRow = ValueNotifier(null);

/// 左にスワイプすると、右側から [actions] のボタンが出てくる行。
///
/// iPhone の「メール」アプリのように、指を左へ動かすと行がずれてボタンが見える。
/// 半分以上ずらすか、素早く払うと開いたままになる。開いているときに行をタップするか、
/// 右へスワイプすると閉じる。ボタンを押すと、閉じてから処理を呼ぶ。
/// [enabled] が false のとき（選択モード中など）は、スワイプしても何も起きない。
class SwipeActionRow extends StatefulWidget {
  const SwipeActionRow({
    super.key,
    required this.child,
    required this.actions,
    this.enabled = true,
  });

  final Widget child;
  final List<SwipeAction> actions;
  final bool enabled;

  /// ボタン1つの幅。
  static const double actionWidth = 76;

  @override
  State<SwipeActionRow> createState() => _SwipeActionRowState();
}

class _SwipeActionRowState extends State<SwipeActionRow>
    with SingleTickerProviderStateMixin {
  /// 0 で閉じている、1 で全部開いている。
  late final AnimationController _controller;

  /// ボタンが全部見えるまでにずらす幅。
  double get _maxOffset => SwipeActionRow.actionWidth * widget.actions.length;

  bool get _isOpen => _controller.value > 0;

  @override
  void initState() {
    super.initState();
    // initState で作っておく（使われないまま閉じたときに、dispose で作られるのを防ぐ）。
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _openRow.addListener(_closeIfOtherOpened);
  }

  @override
  void didUpdateWidget(SwipeActionRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _controller.value = 0;
  }

  @override
  void dispose() {
    _openRow.removeListener(_closeIfOtherOpened);
    if (_openRow.value == this) _openRow.value = null;
    _controller.dispose();
    super.dispose();
  }

  void _closeIfOtherOpened() {
    if (_openRow.value != this && _isOpen) _animateTo(0);
  }

  void _animateTo(double value) {
    _controller.animateTo(value, curve: Curves.easeOut);
  }

  void _open() {
    _openRow.value = this;
    _animateTo(1);
  }

  void _close() {
    if (_openRow.value == this) _openRow.value = null;
    _animateTo(0);
  }

  void _onDragStart(DragStartDetails details) {
    // 動かし始めたら、ほかに開いている行は閉じる。
    _openRow.value = this;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    // 左へ動かすと delta はマイナスになるので、引くと開く方向に進む。
    _controller.value -= (details.primaryDelta ?? 0) / _maxOffset;
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity < -300) {
      _open(); // 左へ素早く払った。
    } else if (velocity > 300) {
      _close(); // 右へ素早く払った。
    } else if (_controller.value > 0.5) {
      _open();
    } else {
      _close();
    }
  }

  Widget _buildButton(SwipeAction action) {
    final isDarkColor =
        ThemeData.estimateBrightnessForColor(action.color) == Brightness.dark;
    final foreground = isDarkColor ? Colors.white : Colors.black;
    return SizedBox(
      width: SwipeActionRow.actionWidth,
      child: Material(
        color: action.color,
        child: InkWell(
          onTap: () {
            _close();
            action.onPressed();
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(action.icon, color: foreground, size: 20),
              const SizedBox(height: 2),
              Text(
                action.label,
                style: TextStyle(color: foreground, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || widget.actions.isEmpty) return widget.child;

    // 行の中身。後ろのボタンが透けないよう、カードと同じ色で塗る。
    final content = ColoredBox(
      color: AppDesign.of(context).card,
      child: widget.child,
    );

    return Stack(
      children: [
        // 後ろに隠れているボタン。行がずれた分だけ見える。
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          child: AnimatedBuilder(
            animation: _controller,
            // 閉じている間は表示しない（行の境目から、ボタンの色がにじんで見えるため）。
            builder: (context, buttons) =>
                Visibility(visible: _isOpen, child: buttons!),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final action in widget.actions) _buildButton(action),
              ],
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _controller,
          child: content,
          builder: (context, content) {
            final isOpen = _isOpen;
            return Transform.translate(
              offset: Offset(-_controller.value * _maxOffset, 0),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: _onDragStart,
                onHorizontalDragUpdate: _onDragUpdate,
                onHorizontalDragEnd: _onDragEnd,
                // 開いているときは、行をタップすると閉じるだけにする（チェックや編集はしない）。
                onTap: isOpen ? _close : null,
                child: IgnorePointer(ignoring: isOpen, child: content),
              ),
            );
          },
        ),
      ],
    );
  }
}
