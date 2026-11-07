import 'dart:math';

import 'package:flutter/material.dart';

import '../data/domestic_template.dart';
import '../data/item_storage.dart';
import '../models/packing_item.dart';

/// 持ち物の一覧画面。
class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key});

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  final ItemStorage _storage = ItemStorage();
  List<PackingItem> _items = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    List<PackingItem> items = [];
    try {
      items = await _storage.load();
    } catch (error) {
      debugPrint('保存データを読み込めませんでした: $error');
    }
    if (!mounted) return;
    setState(() {
      _items = items;
      _isLoading = false;
    });
  }

  Future<void> _saveItems() async {
    try {
      await _storage.save(_items);
    } catch (error) {
      debugPrint('保存できませんでした: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('保存できませんでした')));
    }
  }

  void _setChecked(PackingItem item, bool isChecked) {
    setState(() {
      item.isChecked = isChecked;
    });
    _saveItems();
  }

  Future<void> _addItem() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _AddItemDialog(),
    );
    if (name == null) return;

    setState(() {
      _items.add(PackingItem(name: name));
    });
    _saveItems();
  }

  void _deleteItem(PackingItem item) {
    final index = _items.indexOf(item);
    setState(() {
      _items.removeAt(index);
    });
    _saveItems();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('「${item.name}」を削除しました'),
          persist: false,
          action: SnackBarAction(
            label: '元に戻す',
            onPressed: () => _restoreItem(item, index),
          ),
        ),
      );
  }

  void _restoreItem(PackingItem item, int index) {
    setState(() {
      _items.insert(min(index, _items.length), item);
    });
    _saveItems();
  }

  Future<void> _uncheckAll(int checkedCount) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('チェックの一括解除'),
        content: Text('$checkedCount 個のチェックをすべて外します。よろしいですか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('解除する'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      for (final item in _items) {
        item.isChecked = false;
      }
    });
    _saveItems();
  }

  Future<void> _addFromTemplate() async {
    // 同じ名前の持ち物がすでにあれば、追加しない。
    final existingNames = _items.map((item) => item.name).toSet();
    final newNames = domesticTemplateNames
        .where((name) => !existingNames.contains(name))
        .toList();

    if (newNames.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('テンプレートの持ち物はすべて追加済みです')));
      return;
    }

    final skippedCount = domesticTemplateNames.length - newNames.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('国内旅行テンプレート'),
        scrollable: true,
        content: Text(
          '次の ${newNames.length} 個を追加します。\n'
          '${skippedCount > 0 ? '（すでにある $skippedCount 個は追加しません）\n' : ''}'
          '\n${newNames.join('、')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('追加する'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _items.addAll(newNames.map((name) => PackingItem(name: name)));
    });
    _saveItems();
  }

  @override
  Widget build(BuildContext context) {
    final checkedCount = _items.where((item) => item.isChecked).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('持ち物チェック'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _addFromTemplate,
            child: const Text('テンプレート'),
          ),
          TextButton(
            onPressed: checkedCount == 0
                ? null
                : () => _uncheckAll(checkedCount),
            child: const Text('一括解除'),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildBody(checkedCount),
      floatingActionButton: _isLoading
          ? null
          : FloatingActionButton(
              onPressed: _addItem,
              tooltip: '持ち物を追加',
              child: const Icon(Icons.add),
            ),
    );
  }

  Widget _buildBody(int checkedCount) {
    if (_items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            '持ち物はまだありません。\n＋ボタン、または右上の「テンプレート」から追加してください。',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text('$checkedCount / ${_items.length} 個 完了'),
        ),
        Expanded(
          child: ListView.builder(
            // 最後の行が＋ボタンに隠れないよう、下に余白を取る。
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: _items.length,
            itemBuilder: (context, index) {
              final item = _items[index];
              return CheckboxListTile(
                key: ValueKey(item.id),
                title: Text(item.name),
                value: item.isChecked,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (value) => _setChecked(item, value ?? false),
                secondary: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: '削除',
                  onPressed: () => _deleteItem(item),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 持ち物の名前を入力するダイアログ。追加時は入力した名前を返す。
class _AddItemDialog extends StatefulWidget {
  const _AddItemDialog();

  @override
  State<_AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<_AddItemDialog> {
  final TextEditingController _controller = TextEditingController();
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
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('持ち物を追加'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(labelText: '持ち物の名前', errorText: _errorText),
        onSubmitted: (_) => _submit(),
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
