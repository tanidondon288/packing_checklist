import 'package:flutter/material.dart';

import '../models/item_category.dart';

/// [ItemDialog] で入力された内容。名前とカテゴリのIDの組。
typedef ItemDialogResult = ({String name, String categoryId});

/// 持ち物の名前とカテゴリを入力するダイアログ。追加と編集の両方で使う。
class ItemDialog extends StatefulWidget {
  const ItemDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    required this.categories,
    required this.initialCategoryId,
    this.initialName = '',
  });

  final String title;
  final String confirmLabel;
  final List<ItemCategory> categories;
  final String initialCategoryId;
  final String initialName;

  @override
  State<ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<ItemDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  late String _categoryId =
      widget.categories.any(
        (category) => category.id == widget.initialCategoryId,
      )
      ? widget.initialCategoryId
      : widget.categories.first.id;
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorText = '名前を入力してください';
      });
      return;
    }
    Navigator.of(context).pop((name: name, categoryId: _categoryId));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: '持ち物の名前',
              errorText: _errorText,
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 16),
          Text('カテゴリ', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final category in widget.categories)
                ChoiceChip(
                  label: Text(category.name),
                  selected: category.id == _categoryId,
                  onSelected: (_) {
                    setState(() {
                      _categoryId = category.id;
                    });
                  },
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        TextButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
