import 'package:flutter/material.dart';

/// 名前を表示し、タップするとその場で編集できる部品。
///
/// Enter を押すか、ほかの場所をタップすると確定する。空欄で確定したときと、
/// 名前が変わっていないときは [onChanged] を呼ばない（元の名前のまま）。
/// カテゴリは変えられない（持ち物のカテゴリは、行の左スワイプで変える）。
class InlineNameEditor extends StatefulWidget {
  const InlineNameEditor({
    super.key,
    required this.name,
    required this.onChanged,
    this.style,
    this.hintText = '持ち物の名前',
    this.fillsWidth = true,
  });

  final String name;
  final ValueChanged<String> onChanged;

  /// 編集していないときの文字の見た目（取り消し線など）。
  final TextStyle? style;

  /// 入力欄が空のときに薄く表示する説明。
  final String hintText;

  /// 名前の右の余白も、タップで編集を始める場所にするかどうか。
  ///
  /// false にすると文字の所だけになり、余白のタップは行のほうで使える。
  final bool fillsWidth;

  @override
  State<InlineNameEditor> createState() => _InlineNameEditorState();
}

class _InlineNameEditorState extends State<InlineNameEditor> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isEditing = false;

  /// 編集を始めた時刻。始めた直後の全選択を打ち消すために使う。
  DateTime? _editStartedAt;

  /// 編集を始めてから、全選択を打ち消す時間。
  static const _fixSelectionWindow = Duration(milliseconds: 800);

  @override
  void initState() {
    super.initState();
    // 入力欄からフォーカスが外れたら（ほかの場所をタップしたら）確定する。
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && _isEditing) {
        _finishEditing();
      }
    });
    _controller.addListener(_keepCursorAtEndAfterStart);
  }

  /// iPhone の Safari は、入力欄を開いた直後に名前全体を選択し直すことがある。
  /// 編集を始めた直後に全選択になったら、カーソルを名前の最後に戻す。
  /// 少し時間がたってからの選択は、利用者の操作なのでそのままにする。
  void _keepCursorAtEndAfterStart() {
    final startedAt = _editStartedAt;
    if (!_isEditing || startedAt == null) return;
    if (DateTime.now().difference(startedAt) > _fixSelectionWindow) return;

    final text = _controller.text;
    final selection = _controller.selection;
    final selectsAll =
        text.isNotEmpty &&
        selection.start == 0 &&
        selection.end == text.length &&
        !selection.isCollapsed;
    if (selectsAll) {
      _controller.selection = TextSelection.collapsed(offset: text.length);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startEditing() {
    _controller.text = widget.name;
    // カーソルを名前の最後に置く（全体は選択しない）。
    _controller.selection = TextSelection.collapsed(offset: widget.name.length);
    _editStartedAt = DateTime.now();
    setState(() {
      _isEditing = true;
    });
    _focusNode.requestFocus();
  }

  /// 編集を終え、名前が変わっていれば知らせる。
  void _finishEditing() {
    final newName = _controller.text.trim();
    setState(() {
      _isEditing = false;
    });
    if (newName.isNotEmpty && newName != widget.name) {
      widget.onChanged(newName);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isEditing) {
      final name = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _startEditing,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(widget.name, style: widget.style),
        ),
      );
      if (widget.fillsWidth) return name;
      return Align(
        alignment: Alignment.centerLeft,
        heightFactor: 1,
        // 1文字の名前でも、指で押せる幅にする。
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48),
          child: name,
        ),
      );
    }

    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      decoration: InputDecoration(isDense: true, hintText: widget.hintText),
      onSubmitted: (_) => _focusNode.unfocus(),
      // PC のブラウザでも、ほかの場所をクリックしたら確定する。
      onTapOutside: (_) => _focusNode.unfocus(),
    );
  }
}
