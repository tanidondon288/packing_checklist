import 'package:flutter/material.dart';

import '../models/packing_item.dart';

/// 持ち物の一覧画面。
class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key});

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  // 手順2の仮データ。手順4で保存データの読み込みに置き換える。
  final List<PackingItem> _items = [
    PackingItem(name: '財布', isChecked: true),
    PackingItem(name: 'スマートフォン'),
    PackingItem(name: '充電器'),
    PackingItem(name: '着替え'),
    PackingItem(name: '歯ブラシ'),
  ];

  void _setChecked(PackingItem item, bool isChecked) {
    setState(() {
      item.isChecked = isChecked;
    });
  }

  @override
  Widget build(BuildContext context) {
    final checkedCount = _items.where((item) => item.isChecked).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('持ち物チェック'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('$checkedCount / ${_items.length} 個 完了'),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                return CheckboxListTile(
                  key: ValueKey(item.id),
                  title: Text(item.name),
                  value: item.isChecked,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (value) => _setChecked(item, value ?? false),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
