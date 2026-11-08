import 'package:flutter/material.dart';

import '../models/item_category.dart';

/// 名前を表示し、タップするとその場で編集できる部品。
///
/// Enter を押すか、ほかの場所をタップすると確定する。空欄で確定したときと、
/// 名前が変わっていないときは [onChanged] を呼ばない（元の名前のまま）。
///
/// [categories] を渡すと、編集中は入力欄の右にカテゴリのボタンを出す。
/// ボタンからカテゴリを選ぶと、入力中の名前と一緒に確定する。
class InlineNameEditor extends StatefulWidget {
  const InlineNameEditor({
    super.key,
    required this.name,
    required this.onChanged,
    this.style,
    this.hintText = '持ち物の名前',
    this.categories,
    this.categoryId,
    this.onCategoryChanged,
  });

  final String name;
  final ValueChanged<String> onChanged;

  /// 編集していないときの文字の見た目（取り消し線など）。
  final TextStyle? style;

  /// 入力欄が空のときに薄く表示する説明。
  final String hintText;

  /// 選べるカテゴリ。null のときはカテゴリのボタンを出さない。
  final List<ItemCategory>? categories;

  /// 今のカテゴリのID。
  final String? categoryId;

  /// 別のカテゴリを選んだときに、そのIDで呼ばれる。
  final ValueChanged<String>? onCategoryChanged;

  @override
  State<InlineNameEditor> createState() => _InlineNameEditorState();
}

class _InlineNameEditorState extends State<InlineNameEditor> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isEditing = false;

  /// カテゴリの一覧を開いている間は true。入力欄からフォーカスが外れても確定しない。
  bool _isPickingCategory = false;

  /// 入力欄とカテゴリのボタンを「同じ場所」として扱うための目印。
  /// これがあると、カテゴリのボタンを押しても「ほかの場所のタップ」にならない。
  final Object _tapGroup = Object();

  /// 編集を始めた時刻。始めた直後の全選択を打ち消すために使う。
  DateTime? _editStartedAt;

  /// 編集を始めてから、全選択を打ち消す時間。
  static const _fixSelectionWindow = Duration(milliseconds: 800);

  @override
  void initState() {
    super.initState();
    // 入力欄からフォーカスが外れたら（ほかの場所をタップしたら）確定する。
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && _isEditing && !_isPickingCategory) {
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

  /// 編集を終え、名前が変わっていれば知らせる。[categoryId] があれば、カテゴリも知らせる。
  void _finishEditing({String? categoryId}) {
    final newName = _controller.text.trim();
    setState(() {
      _isEditing = false;
    });
    if (newName.isNotEmpty && newName != widget.name) {
      widget.onChanged(newName);
    }
    if (categoryId != null && categoryId != widget.categoryId) {
      widget.onCategoryChanged?.call(categoryId);
    }
  }

  /// カテゴリの一覧をボタンの下に出し、選んだら名前と一緒に確定する。
  Future<void> _pickCategory(BuildContext buttonContext) async {
    final categories = widget.categories!;
    final button = buttonContext.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(buttonContext).context.findRenderObject()! as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(
          button.size.bottomRight(Offset.zero),
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );

    _isPickingCategory = true;
    final selected = await showMenu<String>(
      context: buttonContext,
      position: position,
      items: [
        for (final category in categories)
          CheckedPopupMenuItem(
            value: category.id,
            checked: category.id == widget.categoryId,
            child: Text(category.name),
          ),
      ],
    );
    _isPickingCategory = false;
    if (!mounted || !_isEditing) return;

    if (selected == null) {
      // 選ばずに閉じたときは、名前の入力を続ける。
      _focusNode.requestFocus();
      return;
    }
    _finishEditing(categoryId: selected);
  }

  @override
  Widget build(BuildContext context) {
    if (!_isEditing) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _startEditing,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(widget.name, style: widget.style),
        ),
      );
    }

    final textField = TextField(
      controller: _controller,
      focusNode: _focusNode,
      groupId: _tapGroup,
      decoration: InputDecoration(isDense: true, hintText: widget.hintText),
      onSubmitted: (_) => _focusNode.unfocus(),
      // PC のブラウザでも、ほかの場所をクリックしたら確定する。
      onTapOutside: (_) => _focusNode.unfocus(),
    );

    final categories = widget.categories;
    if (categories == null || categories.isEmpty) return textField;

    final current = categories
        .where((category) => category.id == widget.categoryId)
        .firstOrNull;
    return Row(
      children: [
        Expanded(child: textField),
        const SizedBox(width: 8),
        TapRegion(
          groupId: _tapGroup,
          // 幅は固定にする。文字に合わせると、Web 版では日本語フォントの読み込み前に
          // 測った狭い幅になり、文字が切れることがあるため。
          child: SizedBox(
            width: 112,
            child: Builder(
              builder: (buttonContext) => OutlinedButton(
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  padding: WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 6),
                  ),
                ),
                onPressed: () => _pickCategory(buttonContext),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        current?.name ?? 'カテゴリ',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
