import 'package:flutter/material.dart';

import '../theme/app_design.dart';
import '../theme/category_colors.dart';

/// カテゴリの色を丸で並べ、1つ選ばせる部品。選んでいる色にはチェックを付ける。
class CategoryColorPicker extends StatelessWidget {
  const CategoryColorPicker({
    super.key,
    required this.selectedKey,
    required this.onSelected,
  });

  final String selectedKey;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      // スマホの幅で6個ずつ並ぶ大きさにして、縦に長くなりすぎないようにする。
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final MapEntry(key: key, value: colors) in categoryPaletteOf(
          AppDesign.of(context),
        ).entries)
          Semantics(
            label: '色 ${categoryColorTable[key]!.label}',
            selected: key == selectedKey,
            button: true,
            child: InkResponse(
              onTap: () => onSelected(key),
              radius: 21,
              child: CategoryColorDot(
                colors: colors,
                size: 34,
                selected: key == selectedKey,
              ),
            ),
          ),
      ],
    );
  }
}

/// カテゴリの色を表す丸。[selected] のときは中にチェックを表示する。
class CategoryColorDot extends StatelessWidget {
  const CategoryColorDot({
    super.key,
    required this.colors,
    this.size = 24,
    this.selected = false,
  });

  final CategoryColors colors;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final outline = colors.outline;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.background,
        shape: BoxShape.circle,
        border: outline == null ? null : Border.all(color: outline, width: 1.5),
      ),
      child: selected
          ? Icon(Icons.check, size: size * 0.55, color: colors.foreground)
          : null,
    );
  }
}

/// 色だけを選ぶダイアログ。選んだ色のキーを返し、閉じたときは null を返す。
Future<String?> showCategoryColorDialog(
  BuildContext context, {
  required String categoryName,
  required String currentKey,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('「$categoryName」の色'),
      // 画面を横向きにしたときなど、高さが足りなければスクロールできるようにする。
      scrollable: true,
      content: CategoryColorPicker(
        selectedKey: currentKey,
        onSelected: (key) => Navigator.of(context).pop(key),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
      ],
    ),
  );
}

/// カテゴリを追加するときの入力結果。
typedef CategoryDialogResult = ({String name, String colorKey});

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
    Navigator.of(context).pop((name: name, colorKey: _colorKey));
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
          const SizedBox(height: 20),
          Text(
            '色',
            style: TextStyle(color: AppDesign.of(context).cardSecondary),
          ),
          const SizedBox(height: 8),
          CategoryColorPicker(
            selectedKey: _colorKey,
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
