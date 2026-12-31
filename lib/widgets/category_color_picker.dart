import 'package:flutter/material.dart';

import '../theme/app_design.dart';
import '../theme/category_colors.dart';

/// カテゴリの色を丸で並べて1つ選ばせ、線を付けるかどうかも選ばせる部品。
///
/// 選んでいる色にはチェックを付ける。線の有無は、並べた丸すべてに反映して見せる。
class CategoryColorPicker extends StatelessWidget {
  const CategoryColorPicker({
    super.key,
    required this.selectedKey,
    required this.hasOutline,
    required this.onSelected,
    required this.onOutlineChanged,
  });

  final String selectedKey;
  final bool hasOutline;
  final ValueChanged<String> onSelected;
  final ValueChanged<bool> onOutlineChanged;

  @override
  Widget build(BuildContext context) {
    final palette = categoryPaletteOf(AppDesign.of(context));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          value: hasOutline,
          onChanged: (value) => onOutlineChanged(value ?? false),
          title: const Text('丸に線を付ける'),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        const SizedBox(height: 8),
        Wrap(
          // スマホの幅で6個ずつ並ぶ大きさにして、縦に長くなりすぎないようにする。
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final MapEntry(key: key, value: colors) in palette.entries)
              Semantics(
                label: '色 ${categoryColorTable[key]!.label}',
                selected: key == selectedKey,
                button: true,
                child: InkResponse(
                  onTap: () => onSelected(key),
                  radius: 21,
                  child: CategoryColorDot(
                    colors: colors,
                    hasOutline: hasOutline,
                    size: 34,
                    selected: key == selectedKey,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// カテゴリの色を表す丸。[selected] のときは中にチェックを表示する。
///
/// [hasOutline] なら同系色の線を付ける。false でも、背景に溶け込む色には細い線を残す。
class CategoryColorDot extends StatelessWidget {
  const CategoryColorDot({
    super.key,
    required this.colors,
    required this.hasOutline,
    this.size = 24,
    this.selected = false,
  });

  final CategoryColors colors;
  final bool hasOutline;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final outline = hasOutline
        ? categoryOutlineColor(colors.background)
        : colors.outline;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.background,
        shape: BoxShape.circle,
        border: outline == null
            ? null
            : Border.all(color: outline, width: hasOutline ? 2 : 1.5),
      ),
      child: selected
          ? Icon(Icons.check, size: size * 0.55, color: colors.foreground)
          : null,
    );
  }
}

/// 色と、線を付けるかどうかの選択結果。
typedef CategoryColorChoice = ({String colorKey, bool hasOutline});

/// 色と線の有無を選ぶダイアログ。「決定」で選んだ内容を返し、閉じたときは null を返す。
Future<CategoryColorChoice?> showCategoryColorDialog(
  BuildContext context, {
  required String categoryName,
  required CategoryColorChoice current,
}) {
  var choice = current;
  return showDialog<CategoryColorChoice>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text('「$categoryName」の色'),
        // 画面を横向きにしたときなど、高さが足りなければスクロールできるようにする。
        scrollable: true,
        content: CategoryColorPicker(
          selectedKey: choice.colorKey,
          hasOutline: choice.hasOutline,
          onSelected: (key) => setState(
            () => choice = (colorKey: key, hasOutline: choice.hasOutline),
          ),
          onOutlineChanged: (value) => setState(
            () => choice = (colorKey: choice.colorKey, hasOutline: value),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(choice),
            child: const Text('決定'),
          ),
        ],
      ),
    ),
  );
}

/// カテゴリを追加するときの入力結果。
typedef CategoryDialogResult = ({
  String name,
  String colorKey,
  bool hasOutline,
});

/// カテゴリの名前と色を入力するダイアログ。キャンセルしたときは null を返す。
class CategoryDialog extends StatefulWidget {
  const CategoryDialog({
    super.key,
    required this.initialColorKey,
    this.validate,
  });

  final String initialColorKey;

  /// 名前に問題があればエラーメッセージを返す。問題がなければ null を返す。
  final String? Function(String name)? validate;

  @override
  State<CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<CategoryDialog> {
  final TextEditingController _controller = TextEditingController();
  late String _colorKey = widget.initialColorKey;
  bool _hasOutline = true;
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    final error = name.isEmpty ? '名前を入力してください' : widget.validate?.call(name);
    if (error != null) {
      setState(() => _errorText = error);
      return;
    }
    Navigator.of(
      context,
    ).pop((name: name, colorKey: _colorKey, hasOutline: _hasOutline));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('カテゴリを追加'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'カテゴリ名',
              errorText: _errorText,
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 16),
          Text(
            '色',
            style: TextStyle(color: AppDesign.of(context).cardSecondary),
          ),
          CategoryColorPicker(
            selectedKey: _colorKey,
            hasOutline: _hasOutline,
            onOutlineChanged: (value) => setState(() => _hasOutline = value),
            onSelected: (key) => setState(() => _colorKey = key),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        TextButton(onPressed: _submit, child: const Text('追加')),
      ],
    );
  }
}
