import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/app_data.dart';
import '../models/categorized_item.dart';
import '../models/checklist.dart';
import '../models/item_category.dart';
import '../models/packing_item.dart';
import '../models/packing_template.dart';
import 'app_storage.dart';
import 'reorder.dart';

/// アプリのデータを持ち、変更と保存を受け持つ。
///
/// 画面はこのクラスの変更通知を受けて表示し直す。変更するたびに自動で保存する。
class AppStore extends ChangeNotifier {
  AppStore({AppStorage? storage}) : _storage = storage ?? AppStorage();

  final AppStorage _storage;
  AppData _data = AppData.initial();
  bool _isLoading = true;
  bool _isDisposed = false;

  /// 保存に失敗したときに呼ばれる。画面がメッセージを出すために使う。
  void Function(Object error)? onSaveError;

  bool get isLoading => _isLoading;
  List<ItemCategory> get categories => _data.categories;
  List<Checklist> get checklists => _data.checklists;
  List<PackingTemplate> get templates => _data.templates;
  Checklist get currentChecklist => _data.currentChecklist;

  /// 「未分類」カテゴリのID。持ち物の追加時に最初から選ばれる。
  String get defaultCategoryId => _data.defaultCategoryId;

  /// true のとき、チェックリストでは未チェックの持ち物だけを表示する。
  bool get showUncheckedOnly => _data.showUncheckedOnly;

  /// 保存済みのデータを読み込む。なければ初期データを使う。
  Future<void> load() async {
    try {
      final loaded = await _storage.load();
      if (loaded != null) {
        _data = loaded;
      }
    } catch (error) {
      debugPrint('保存データを読み込めませんでした: $error');
    }
    if (_isDisposed) return;
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  /// 画面に変更を知らせ、保存する。
  void _changed() {
    notifyListeners();
    _save();
  }

  Future<void> _save() async {
    try {
      await _storage.save(_data);
    } catch (error) {
      debugPrint('保存できませんでした: $error');
      onSaveError?.call(error);
    }
  }

  void setShowUncheckedOnly(bool value) {
    _data.showUncheckedOnly = value;
    _changed();
  }

  // ---------- チェックリスト ----------

  void selectChecklist(Checklist checklist) {
    _data.currentChecklistId = checklist.id;
    _changed();
  }

  /// チェックリストを作り、表示を切り替える。
  Checklist addChecklist(String name) {
    final checklist = Checklist(name: name);
    checklists.add(checklist);
    _data.currentChecklistId = checklist.id;
    _changed();
    return checklist;
  }

  void renameChecklist(Checklist checklist, String name) {
    checklist.name = name;
    _changed();
  }

  /// チェックリストが2つ以上あるときだけ削除できる。
  bool get canDeleteChecklist => checklists.length > 1;

  /// チェックリストを削除する。表示中のものを消したときは、先頭のリストを表示する。
  void deleteChecklist(Checklist checklist) {
    if (!canDeleteChecklist) return;
    checklists.remove(checklist);
    if (_data.currentChecklistId == checklist.id) {
      _data.currentChecklistId = checklists.first.id;
    }
    _changed();
  }

  // ---------- チェックリストの持ち物 ----------

  void addItem(String name, String categoryId) {
    currentChecklist.items.add(PackingItem(name: name, categoryId: categoryId));
    _changed();
  }

  /// 持ち物の名前とカテゴリを変える。
  ///
  /// カテゴリを変えた持ち物は、移動先のカテゴリの最後に並べる。
  void updateItem(
    PackingItem item, {
    required String name,
    required String categoryId,
  }) {
    _updateIn(currentChecklist.items, item, name, categoryId);
    _changed();
  }

  void setChecked(PackingItem item, bool isChecked) {
    item.isChecked = isChecked;
    _changed();
  }

  /// 持ち物を削除し、元に戻すときのために削除前の位置を返す。
  int deleteItem(PackingItem item) {
    final index = _removeFrom(currentChecklist.items, item);
    _changed();
    return index;
  }

  /// 削除した持ち物を元の位置に戻す。[checklist] を省略すると、表示中のリストに戻す。
  void restoreItem(PackingItem item, int index, {Checklist? checklist}) {
    _insertInto((checklist ?? currentChecklist).items, item, index);
    _changed();
  }

  /// カテゴリの中で持ち物を並び替える。
  ///
  /// [itemsInCategory] は画面に表示している並び。未チェックのみの表示でも使える。
  void reorderItems(
    List<PackingItem> itemsInCategory,
    int oldIndex,
    int newIndex,
  ) {
    reorderSubset(currentChecklist.items, itemsInCategory, oldIndex, newIndex);
    _changed();
  }

  void uncheckAll() {
    for (final item in currentChecklist.items) {
      item.isChecked = false;
    }
    _changed();
  }

  /// テンプレートの持ち物のうち、同じ名前がまだチェックリストにないものを返す。
  List<TemplateItem> newItemsFromTemplate(PackingTemplate template) {
    final existingNames = currentChecklist.items
        .map((item) => item.name)
        .toSet();
    return template.items
        .where((item) => !existingNames.contains(item.name))
        .toList();
  }

  void addTemplateItems(List<TemplateItem> templateItems) {
    currentChecklist.items.addAll(
      templateItems.map(
        (item) => PackingItem(name: item.name, categoryId: item.categoryId),
      ),
    );
    _changed();
  }

  // ---------- カテゴリ ----------

  /// カテゴリを作る。「未分類」が最後にあるときは、その手前に入れる。
  ItemCategory addCategory(String name) {
    final category = ItemCategory(name: name);
    final defaultIndex = categories.indexWhere(
      (category) => category.id == defaultCategoryId,
    );
    final insertAt = defaultIndex == categories.length - 1
        ? defaultIndex
        : categories.length;
    categories.insert(insertAt, category);
    _changed();
    return category;
  }

  void renameCategory(ItemCategory category, String name) {
    category.name = name;
    _changed();
  }

  /// 同じ名前のカテゴリが、[except] 以外にあるかどうか。
  bool isCategoryNameTaken(String name, {ItemCategory? except}) {
    return categories.any(
      (category) => !identical(category, except) && category.name == name,
    );
  }

  /// すべてのチェックリストとテンプレートで、このカテゴリに入っている持ち物の数。
  int countItemsInCategory(ItemCategory category) {
    final allItems = <CategorizedItem>[
      for (final checklist in checklists) ...checklist.items,
      for (final template in templates) ...template.items,
    ];
    return allItems.where((item) => item.categoryId == category.id).length;
  }

  /// 「未分類」以外のカテゴリは削除できる。
  bool canDeleteCategory(ItemCategory category) =>
      category.id != defaultCategoryId;

  /// カテゴリを削除する。中の持ち物は「未分類」に移す。
  void deleteCategory(ItemCategory category) {
    if (!canDeleteCategory(category)) return;
    final allItems = <CategorizedItem>[
      for (final checklist in checklists) ...checklist.items,
      for (final template in templates) ...template.items,
    ];
    for (final item in allItems) {
      if (item.categoryId == category.id) {
        item.categoryId = defaultCategoryId;
      }
    }
    categories.remove(category);
    _changed();
  }

  void reorderCategories(int oldIndex, int newIndex) {
    reorderSubset(categories, categories, oldIndex, newIndex);
    _changed();
  }

  // ---------- テンプレート ----------

  PackingTemplate addTemplate(String name) {
    final template = PackingTemplate(name: name);
    templates.add(template);
    _changed();
    return template;
  }

  void renameTemplate(PackingTemplate template, String name) {
    template.name = name;
    _changed();
  }

  void deleteTemplate(PackingTemplate template) {
    templates.remove(template);
    _changed();
  }

  void addTemplateItem(
    PackingTemplate template,
    String name,
    String categoryId,
  ) {
    template.items.add(TemplateItem(name: name, categoryId: categoryId));
    _changed();
  }

  /// テンプレートの持ち物の名前とカテゴリを変える。
  ///
  /// カテゴリを変えた持ち物は、移動先のカテゴリの最後に並べる。
  void updateTemplateItem(
    PackingTemplate template,
    TemplateItem item, {
    required String name,
    required String categoryId,
  }) {
    _updateIn(template.items, item, name, categoryId);
    _changed();
  }

  /// テンプレートの持ち物を削除し、元に戻すときのために削除前の位置を返す。
  int deleteTemplateItem(PackingTemplate template, TemplateItem item) {
    final index = _removeFrom(template.items, item);
    _changed();
    return index;
  }

  void restoreTemplateItem(
    PackingTemplate template,
    TemplateItem item,
    int index,
  ) {
    _insertInto(template.items, item, index);
    _changed();
  }

  void reorderTemplateItems(
    PackingTemplate template,
    List<TemplateItem> itemsInCategory,
    int oldIndex,
    int newIndex,
  ) {
    reorderSubset(template.items, itemsInCategory, oldIndex, newIndex);
    _changed();
  }

  // ---------- 共通の処理 ----------

  /// [items] の中の [item] の名前とカテゴリを変える。
  /// カテゴリが変わったときは、リストの最後（＝移動先カテゴリの最後）へ動かす。
  void _updateIn<T extends CategorizedItem>(
    List<T> items,
    T item,
    String name,
    String categoryId,
  ) {
    item.name = name;
    if (item.categoryId != categoryId) {
      item.categoryId = categoryId;
      items.remove(item);
      items.add(item);
    }
  }

  int _removeFrom<T>(List<T> items, T item) {
    final index = items.indexOf(item);
    items.removeAt(index);
    return index;
  }

  void _insertInto<T>(List<T> items, T item, int index) {
    items.insert(min(index, items.length), item);
  }
}
