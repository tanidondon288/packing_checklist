import 'package:flutter/material.dart';

import '../models/item_category.dart';
import '../theme/app_design.dart';

/// 選択モードのときの上のバー。「×」で終了し、件数と「すべて選択」を表示する。
AppBar selectionAppBar(
  BuildContext context, {
  required int selectedCount,
  required int selectableCount,
  required VoidCallback onClose,
  required VoidCallback onSelectAll,
  required VoidCallback onClearAll,
}) {
  final allSelected = selectableCount > 0 && selectedCount == selectableCount;
  return AppBar(
    leading: IconButton(
      icon: const Icon(Icons.close),
      tooltip: '選択を終了',
      onPressed: onClose,
    ),
    title: Text('$selectedCount 件選択'),
    backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
    foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
    actions: [
      TextButton(
        onPressed: selectableCount == 0
            ? null
            : (allSelected ? onClearAll : onSelectAll),
        child: Text(allSelected ? 'すべて解除' : 'すべて選択'),
      ),
    ],
  );
}

/// 選択モードのときの下のバー。[actions] のボタンを横に均等に並べる。
///
/// ボタンの幅は画面幅から割り当てる（文字の幅に合わせると、Web 版で文字が切れることがあるため）。
Widget selectionBottomBar({required List<Widget> actions}) {
  return SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: actions[i]),
          ],
        ],
      ),
    ),
  );
}

/// 選択モードの「削除」ボタン。1件も選んでいないときは押せない。
Widget selectionDeleteButton(
  BuildContext context, {
  required bool enabled,
  required VoidCallback onPressed,
}) {
  final colors = Theme.of(context).colorScheme;
  return FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: colors.error,
      foregroundColor: colors.onError,
    ),
    onPressed: enabled ? onPressed : null,
    child: const Text('削除'),
  );
}

/// 選択モードで行の左に出す選択ボックス。形を選んでいなければ丸にする。
class SelectionCheckbox extends StatelessWidget {
  const SelectionCheckbox({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final bool selected;

  /// null のときは選べない（例：「未分類」カテゴリ）。
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Checkbox(
      value: selected,
      shape: AppDesign.of(context).selectionShape,
      onChanged: onChanged == null
          ? null
          : (value) => onChanged!(value ?? false),
    );
  }
}

/// カテゴリの一覧を出して1つ選ばせる。選ばずに閉じたときは null を返す。
Future<ItemCategory?> pickCategory(
  BuildContext context,
  List<ItemCategory> categories, {
  required String title,
}) {
  return showDialog<ItemCategory>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title),
      children: [
        for (final category in categories)
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(category),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(category.name),
            ),
          ),
      ],
    ),
  );
}
