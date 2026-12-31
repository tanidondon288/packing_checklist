import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/item_category.dart';
import '../theme/app_design.dart';
import '../theme/app_theme.dart';
import '../theme/category_colors.dart';
import '../widgets/category_color_picker.dart';
import '../widgets/grouped_item_list.dart';
import '../widgets/inline_name_editor.dart';
import '../widgets/name_dialog.dart';
import '../widgets/selection_mode.dart';

/// カテゴリの追加、名前変更、削除、並び替えをする画面。
///
/// ここでの並び順が、チェックリストとテンプレートの見出しの順番になる。
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  AppStore get _store => widget.store;

  /// 選択モード中なら true。
  bool _isSelecting = false;

  /// 選択モードで選んだカテゴリのID。
  final Set<String> _selectedIds = {};

  /// 同じ名前のカテゴリがあればエラーメッセージを返す。
  String? Function(String) _nameValidator({ItemCategory? except}) {
    return (name) => _store.isCategoryNameTaken(name, except: except)
        ? '同じ名前のカテゴリがあります'
        : null;
  }

  Future<void> _addCategory() async {
    final result = await showDialog<CategoryDialogResult>(
      context: context,
      builder: (context) => CategoryDialog(
        // まだ使われていない色を、最初から選んでおく。
        initialColorKey: suggestedColorKey(
          categories: _store.categories,
          defaultCategoryId: _store.defaultCategoryId,
        ),
        validate: _nameValidator(),
      ),
    );
    if (result == null) return;

    _store.addCategory(
      result.name,
      colorKey: result.colorKey,
      hasOutline: result.hasOutline,
    );
  }

  Future<void> _changeColor(ItemCategory category, String currentKey) async {
    final choice = await showCategoryColorDialog(
      context,
      categoryName: category.name,
      current: (colorKey: currentKey, hasOutline: category.hasOutline),
    );
    if (choice == null) return;

    // 線だけを変えたときは、自動で決まる色のままにしておく。
    if (choice.colorKey != currentKey) {
      _store.setCategoryColor(category, choice.colorKey);
    }
    if (choice.hasOutline != category.hasOutline) {
      _store.setCategoryOutline(category, choice.hasOutline);
    }
  }

  /// 名前をタップして直接変更したときの処理。同じ名前があれば変更せず知らせる。
  void _renameInline(ItemCategory category, String name) {
    if (_store.isCategoryNameTaken(name, except: category)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('「$name」というカテゴリはすでにあります')));
      return;
    }
    _store.renameCategory(category, name);
  }

  // ---------- 選択モード ----------

  void _startSelecting() {
    setState(() {
      _isSelecting = true;
      _selectedIds.clear();
    });
  }

  void _stopSelecting() {
    setState(() {
      _isSelecting = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelected(ItemCategory category, bool selected) {
    setState(() {
      if (selected) {
        _selectedIds.add(category.id);
      } else {
        _selectedIds.remove(category.id);
      }
    });
  }

  Future<void> _deleteSelected() async {
    final selected = _store.categories
        .where((category) => _selectedIds.contains(category.id))
        .toList();
    final itemCount = selected.fold<int>(
      0,
      (sum, category) => sum + _store.countItemsInCategory(category),
    );
    final defaultName = _store.categories
        .firstWhere((category) => category.id == _store.defaultCategoryId)
        .name;
    final confirmed = await confirmAction(
      context,
      title: 'カテゴリの削除',
      message: itemCount == 0
          ? '選んだ ${selected.length} 個のカテゴリを削除します。よろしいですか？'
          : '選んだ ${selected.length} 個のカテゴリを削除します。'
                '中の持ち物 $itemCount 個（チェックリストとテンプレートの合計）は'
                '「$defaultName」に移ります。よろしいですか？',
      confirmLabel: '削除する',
    );
    if (!confirmed) return;

    _store.deleteCategories(selected);
    _stopSelecting();
  }

  // ---------- 画面 ----------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final categories = _store.categories;
        // 「未分類」は削除できないので、選べない。
        final selectable = categories.where(_store.canDeleteCategory).toList();

        return PopScope(
          // 選択モード中の戻る操作では、画面を閉じずに選択モードを終える。
          canPop: !_isSelecting,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _stopSelecting();
          },
          child: Scaffold(
            appBar: _isSelecting
                ? selectionAppBar(
                    context,
                    selectedCount: _selectedIds.length,
                    selectableCount: selectable.length,
                    onClose: _stopSelecting,
                    onSelectAll: () => setState(() {
                      _selectedIds.addAll(selectable.map((c) => c.id));
                    }),
                    onClearAll: () => setState(_selectedIds.clear),
                  )
                : AppBar(
                    title: const Text('カテゴリの編集'),
                    actions: [
                      PopupMenuButton<String>(
                        tooltip: 'その他の操作',
                        onSelected: (_) => _startSelecting(),
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'select',
                            enabled: selectable.isNotEmpty,
                            child: const Text('選択（削除）'),
                          ),
                        ],
                      ),
                    ],
                  ),
            body: DesignBackground(
              child: ReorderableListView.builder(
                // 最後の行が＋ボタンに隠れないよう、下に余白を取る。
                padding: const EdgeInsets.only(bottom: 88),
                // 並び替えは行の長押しで行う。標準のつまみは出さない。
                buildDefaultDragHandles: false,
                header: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    _isSelecting
                        ? '削除するカテゴリを選んでください。「未分類」は削除できません。'
                        : '名前をタップすると変更、長押しすると並び替えができます。'
                              'この順番で見出しが並びます。',
                  ),
                ),
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final category = categories[index];
                  final tile = CardSegment(
                    isFirst: index == 0,
                    isLast: index == categories.length - 1,
                    child: _buildTile(category),
                  );
                  return _isSelecting
                      ? KeyedSubtree(key: ValueKey(category.id), child: tile)
                      : QuickLongPressDragListener(
                          key: ValueKey(category.id),
                          index: index,
                          child: tile,
                        );
                },
                onReorder: _store.reorderCategories,
              ),
            ),
            floatingActionButton: _isSelecting
                ? null
                : FloatingActionButton(
                    onPressed: _addCategory,
                    tooltip: 'カテゴリを追加',
                    child: const Icon(Icons.add),
                  ),
            bottomNavigationBar: _isSelecting
                ? selectionBottomBar(
                    actions: [
                      selectionDeleteButton(
                        context,
                        enabled: _selectedIds.isNotEmpty,
                        onPressed: _deleteSelected,
                      ),
                    ],
                  )
                : null,
          ),
        );
      },
    );
  }

  Widget _buildTile(ItemCategory category) {
    final isDefault = category.id == _store.defaultCategoryId;
    final count = _store.countItemsInCategory(category);
    final subtitle = Text(isDefault ? '$count 個・追加するときの初期カテゴリ' : '$count 個');

    if (_isSelecting) {
      final selected = _selectedIds.contains(category.id);
      return ListTile(
        leading: SelectionCheckbox(
          selected: selected,
          onChanged: isDefault
              ? null
              : (value) => _toggleSelected(category, value),
        ),
        title: Text(category.name),
        subtitle: subtitle,
        enabled: !isDefault,
        onTap: () => _toggleSelected(category, !selected),
      );
    }

    final colorKey = categoryColorKeyOf(
      category,
      categories: _store.categories,
      defaultCategoryId: _store.defaultCategoryId,
    );
    return ListTile(
      // チェックリストの見出しと同じ色の丸。タップすると色を変えられる。
      leading: IconButton(
        tooltip: '色を変更',
        onPressed: () => _changeColor(category, colorKey),
        icon: CategoryColorDot(
          colors: categoryPaletteOf(AppDesign.of(context))[colorKey]!,
          hasOutline: category.hasOutline,
        ),
      ),
      title: InlineNameEditor(
        name: category.name,
        hintText: 'カテゴリ名',
        onChanged: (name) => _renameInline(category, name),
      ),
      subtitle: subtitle,
    );
  }
}
