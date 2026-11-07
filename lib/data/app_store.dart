import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/app_data.dart';
import '../models/checklist.dart';
import '../models/item_category.dart';
import '../models/packing_item.dart';
import '../models/packing_template.dart';
import 'app_storage.dart';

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

  /// 「未分類」カテゴリのID。持ち物の追加時に最初から選ばれる。
  String get defaultCategoryId => _data.defaultCategoryId;

  /// true のとき、チェックリストでは未チェックの持ち物だけを表示する。
  bool get showUncheckedOnly => _data.showUncheckedOnly;

  void setShowUncheckedOnly(bool value) {
    _data.showUncheckedOnly = value;
    _changed();
  }

  List<PackingTemplate> get templates => _data.templates;
  Checklist get currentChecklist => _data.currentChecklist;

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
    item.name = name;
    if (item.categoryId != categoryId) {
      item.categoryId = categoryId;
      final items = currentChecklist.items;
      items.remove(item);
      items.add(item);
    }
    _changed();
  }

  void setChecked(PackingItem item, bool isChecked) {
    item.isChecked = isChecked;
    _changed();
  }

  /// 持ち物を削除し、元に戻すときのために削除前の位置を返す。
  int deleteItem(PackingItem item) {
    final items = currentChecklist.items;
    final index = items.indexOf(item);
    items.removeAt(index);
    _changed();
    return index;
  }

  void restoreItem(PackingItem item, int index) {
    final items = currentChecklist.items;
    items.insert(min(index, items.length), item);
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
}
