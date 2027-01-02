import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/app_data.dart';
import '../models/app_design_id.dart';
import '../models/app_shape_id.dart';
import '../models/categorized_item.dart';
import '../models/checklist.dart';
import '../models/item_category.dart';
import '../models/packing_item.dart';
import '../models/packing_template.dart';
import '../models/todo_item.dart';
import '../models/trip_review.dart';
import '../models/weekdays.dart';
import 'app_storage.dart';
import 'forgotten_ranking.dart';
import 'packing_suggestions.dart';
import 'reorder.dart';
import 'template_improvements.dart';

/// アプリのデータを持ち、変更と保存を受け持つ。
///
/// 画面はこのクラスの変更通知を受けて表示し直す。変更するたびに自動で保存する。
class AppStore extends ChangeNotifier {
  AppStore({AppStorage? storage, DateTime Function()? clock})
    : _storage = storage ?? AppStorage(),
      _clock = clock ?? DateTime.now;

  /// 今日の日付を知るための時計。テストでは決まった日付を返すものに差し替える。
  final DateTime Function() _clock;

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

  /// 種類が [kind] のテンプレート。
  List<PackingTemplate> templatesOf(ChecklistKind kind) =>
      templates.where((template) => template.kind == kind).toList();

  List<TripReview> get reviews => _data.reviews;
  Checklist get currentChecklist => _data.currentChecklist;

  /// 「未分類」カテゴリのID。持ち物の追加時に最初から選ばれる。
  String get defaultCategoryId => _data.defaultCategoryId;

  /// true のとき、チェックリストでは未チェックの持ち物だけを表示する。
  bool get showUncheckedOnly => _data.showUncheckedOnly;

  /// アプリ全体のデザイン。
  AppDesignId get designId => _data.designId;

  /// チェックボックスやカードなどの形。
  AppShapeId get shapeId => _data.shapeId;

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
    _seenDate = _today;
    if (_resetOutdatedChecks()) {
      _changed();
    } else {
      notifyListeners();
    }
  }

  // ---------- 日付 ----------

  /// 最後に確かめた日付。
  String? _seenDate;

  /// 今日の日付（例：2027-01-02）。文字のまま比べて、前か後かが分かる形にする。
  String get _today {
    final now = _clock();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${now.year}-${twoDigits(now.month)}-${twoDigits(now.day)}';
  }

  /// 今日の曜日。月曜が1、日曜が7。
  int get todayWeekday => _clock().weekday;

  /// 日付が変わっていたら、チェックを自動で外すリストのチェックを外し、画面に知らせる。
  ///
  /// アプリを開いたままでも日付が変わるので、画面に戻ったときと、一定の時間ごとに呼ぶ。
  void checkDate() {
    if (_isLoading || _seenDate == _today) return;
    _seenDate = _today;
    if (_resetOutdatedChecks()) {
      _changed();
    } else {
      notifyListeners();
    }
  }

  /// 前の日のチェックを外す。変えたリストがあれば true を返す。
  bool _resetOutdatedChecks() {
    final today = _today;
    var changed = false;
    for (final checklist in checklists) {
      final last = checklist.resetDate;
      if (last == null || last == today) continue;
      checklist.resetDate = today;
      changed = true;
      // 時差のある所へ行って日付が戻ったときは、まだ同じ日とみなして外さない。
      if (today.compareTo(last) > 0) _clearChecks(checklist);
    }
    return changed;
  }

  void _clearChecks(Checklist checklist) {
    for (final item in checklist.items) {
      item.isChecked = false;
    }
    for (final todo in checklist.todos) {
      todo.isDone = false;
    }
  }

  /// 日付が変わったときに、[checklist] のチェックを自動で外すかどうかを変える。
  ///
  /// 変えた日のチェックは外さない。次に日付が変わったときから働く。
  void setResetsDaily(Checklist checklist, bool value) {
    checklist.resetDate = value ? _today : null;
    _changed();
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

  void setDesign(AppDesignId id) {
    _data.designId = id;
    _changed();
  }

  void setShape(AppShapeId id) {
    _data.shapeId = id;
    _changed();
  }

  // ---------- チェックリスト ----------

  void selectChecklist(Checklist checklist) {
    _data.currentChecklistId = checklist.id;
    _changed();
  }

  /// チェックリストを作り、表示を切り替える。
  Checklist addChecklist(
    String name, {
    ChecklistKind kind = ChecklistKind.packing,
    bool resetsDaily = false,
  }) {
    final checklist = Checklist(
      name: name,
      kind: kind,
      resetDate: resetsDaily ? _today : null,
    );
    checklists.add(checklist);
    _data.currentChecklistId = checklist.id;
    _changed();
    return checklist;
  }

  /// [template] の中身が入った、同じ種類のリストを作り、表示を切り替える。
  Checklist addChecklistFromTemplate(
    String name,
    PackingTemplate template, {
    bool resetsDaily = false,
  }) {
    final checklist = Checklist(
      name: name,
      kind: template.kind,
      resetDate: resetsDaily ? _today : null,
    );
    checklist.todos.addAll(template.todos.map((todo) => todo.copy()));
    checklist.items.addAll(template.items.map(_itemFromTemplate));
    checklist.templateIds.add(template.id);
    checklists.add(checklist);
    _data.currentChecklistId = checklist.id;
    _changed();
    return checklist;
  }

  void renameChecklist(Checklist checklist, String name) {
    checklist.name = name;
    reviewOf(checklist)?.name = name;
    _changed();
  }

  void reorderChecklists(int oldIndex, int newIndex) {
    reorderSubset(checklists, checklists, oldIndex, newIndex);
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

  /// 持ち物の名前だけを変える。並び順とカテゴリは変わらない。
  void renameItem(PackingItem item, String name) {
    item.name = name;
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

  /// 選んだ持ち物をまとめて削除する。
  void deleteItems(Iterable<PackingItem> items) {
    final targets = items.toSet();
    currentChecklist.items.removeWhere(targets.contains);
    _changed();
  }

  /// 選んだ持ち物のカテゴリをまとめて変える。移動先のカテゴリの最後に、今の順番のまま並べる。
  void changeItemsCategory(Iterable<PackingItem> items, String categoryId) {
    _moveAllToCategory(currentChecklist.items, items, categoryId);
    _changed();
  }

  /// 削除した持ち物を元の位置に戻す。[checklist] を省略すると、表示中のリストに戻す。
  void restoreItem(PackingItem item, int index, {Checklist? checklist}) {
    _insertInto((checklist ?? currentChecklist).items, item, index);
    _changed();
  }

  /// 持ち物を、[categoryId] のカテゴリの [after] の後ろ（または [before] の前）へ動かす。
  ///
  /// 別のカテゴリへ動かしたときは、持ち物のカテゴリも変わる。
  /// 詳しくは [_moveIn] を参照。
  void moveItem(
    PackingItem item,
    String categoryId, {
    PackingItem? after,
    PackingItem? before,
  }) {
    _moveIn(currentChecklist.items, item, categoryId, after, before);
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

  /// [template] から持ち物を追加するときに勧める、チェックリストの名前。
  ///
  /// テンプレートから追加した持ち物がまだ1つもなければ（初めてテンプレートを使うとき）、
  /// 「2026/12/19 国内旅行」のように今日の日付とテンプレート名にする。
  /// すでにあれば名前は変えないので null を返す。
  String? suggestedChecklistName(PackingTemplate template) {
    if (currentChecklist.items.any((item) => item.fromTemplate)) return null;
    return datedNameOf(template);
  }

  /// 「2026/12/19 国内旅行」のように、今日の日付とテンプレート名をつなげた名前。
  String datedNameOf(PackingTemplate template) {
    final today = _clock();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${today.year}/${twoDigits(today.month)}/${twoDigits(today.day)}'
        ' ${template.name}';
  }

  /// [template] の持ち物のうち [templateItems] を、表示中のチェックリストに追加する。
  /// [checklistName] を渡すと、チェックリストの名前も変える。
  void addTemplateItems(
    PackingTemplate template,
    List<TemplateItem> templateItems, {
    String? checklistName,
  }) {
    if (checklistName != null) {
      currentChecklist.name = checklistName;
      reviewOf(currentChecklist)?.name = checklistName;
    }
    currentChecklist.items.addAll(templateItems.map(_itemFromTemplate));
    final templateIds = currentChecklist.templateIds;
    if (!templateIds.contains(template.id)) templateIds.add(template.id);
    _changed();
  }

  /// テンプレートの持ち物から、チェックリスト用の持ち物を作る。
  PackingItem _itemFromTemplate(TemplateItem item) => PackingItem(
    name: item.name,
    categoryId: item.categoryId,
    fromTemplate: true,
  );

  // ---------- TODO ----------

  void addTodo(
    TodoHolder holder, {
    required String name,
    int? startMinute,
    int? endMinute,
    int? durationMinutes,
    Set<int>? weekdays,
    String? categoryId,
  }) {
    holder.todos.add(
      TodoItem(
        name: name,
        startMinute: startMinute,
        endMinute: endMinute,
        durationMinutes: durationMinutes,
        weekdays: weekdays,
        categoryId: categoryId ?? defaultCategoryId,
      ),
    );
    _changed();
  }

  /// TODO の内容をまとめて変える。時刻や目安時間は、null を渡すと「なし」になる。
  void updateTodo(
    TodoItem todo, {
    required String name,
    required int? startMinute,
    required int? endMinute,
    required int? durationMinutes,
    required Set<int> weekdays,
    required String categoryId,
  }) {
    todo
      ..name = name
      ..startMinute = startMinute
      ..endMinute = endMinute
      ..durationMinutes = durationMinutes
      ..weekdays = weekdays
      ..categoryId = categoryId;
    _changed();
  }

  /// TODO を、[categoryId] のカテゴリの [after] の後ろ（または [before] の前）へ動かす。
  ///
  /// 時刻順は変わらないので、順番を変えられるのは、時刻が同じものどうしと、
  /// 時刻のないものどうしの中だけ。時刻順のために、落とした位置と違う所に
  /// 並んだときは false を返す。
  bool moveTodo(
    TodoHolder holder,
    TodoItem todo,
    String categoryId, {
    TodoItem? after,
    TodoItem? before,
  }) {
    final dropped = holder.sortedTodos
        .where((other) => other.categoryId == categoryId && other != todo)
        .toList();
    final index = before != null
        ? dropped.indexOf(before)
        : after != null
        ? dropped.indexOf(after) + 1
        : dropped.length;
    dropped.insert(index, todo);

    // カテゴリの中を落としたとおりの順番で持ち、表示するときに時刻順に並べ直す。
    todo.categoryId = categoryId;
    holder.todos
      ..removeWhere((other) => other.categoryId == categoryId)
      ..addAll(dropped);
    _changed();

    final shown = holder.sortedTodos
        .where((other) => other.categoryId == categoryId)
        .toList();
    return listEquals(shown, dropped);
  }

  void renameTodo(TodoItem todo, String name) {
    todo.name = name;
    _changed();
  }

  void setTodoDone(TodoItem todo, bool isDone) {
    todo.isDone = isDone;
    _changed();
  }

  /// TODO を削除し、元に戻すときのために削除前の位置を返す。
  int deleteTodo(TodoHolder holder, TodoItem todo) {
    final index = _removeFrom(holder.todos, todo);
    _changed();
    return index;
  }

  void restoreTodo(TodoHolder holder, TodoItem todo, int index) {
    // 戻すまでの間にカテゴリが削除されていたら、「未分類」に入れる。
    if (!categories.any((category) => category.id == todo.categoryId)) {
      todo.categoryId = defaultCategoryId;
    }
    _insertInto(holder.todos, todo, index);
    _changed();
  }

  /// 選んだ TODO をまとめて削除する。
  void deleteTodos(TodoHolder holder, Iterable<TodoItem> todos) {
    final targets = todos.toSet();
    holder.todos.removeWhere(targets.contains);
    _changed();
  }

  /// 選んだ TODO のカテゴリをまとめて変える。
  void changeTodosCategory(
    TodoHolder holder,
    Iterable<TodoItem> todos,
    String categoryId,
  ) {
    _moveAllToCategory(holder.todos, todos, categoryId);
    _changed();
  }

  /// テンプレートの TODO のうち、名前と時刻と曜日が同じものがまだ [checklist] にないもの。
  ///
  /// 「薬を飲む」を朝と夜に入れるように、時刻が違えば別の TODO とみなす。
  List<TodoItem> newTodosFromTemplate(
    Checklist checklist,
    PackingTemplate template,
  ) {
    (String, int?, int?, String) keyOf(TodoItem todo) => (
      todo.name,
      todo.startMinute,
      todo.endMinute,
      weekdaysLabel(todo.weekdays),
    );
    final existing = checklist.todos.map(keyOf).toSet();
    return template.sortedTodos
        .where((todo) => !existing.contains(keyOf(todo)))
        .toList();
  }

  /// テンプレートの TODO [todos] を、[checklist] に写す。
  void addTemplateTodos(Checklist checklist, Iterable<TodoItem> todos) {
    checklist.todos.addAll(todos.map((todo) => todo.copy()).toList());
    _changed();
  }

  void uncheckAllTodos(Checklist checklist) {
    for (final todo in checklist.todos) {
      todo.isDone = false;
    }
    _changed();
  }

  // ---------- カテゴリ ----------

  /// カテゴリを作る。「未分類」が最後にあるときは、その手前に入れる。
  ItemCategory addCategory(
    String name, {
    String? colorKey,
    bool hasOutline = true,
  }) {
    final category = ItemCategory(
      name: name,
      colorKey: colorKey,
      hasOutline: hasOutline,
    );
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

  /// カテゴリのラベルの色を変える。
  void setCategoryColor(ItemCategory category, String colorKey) {
    category.colorKey = colorKey;
    _changed();
  }

  /// 色の丸に線を付けるかどうかを変える。
  void setCategoryOutline(ItemCategory category, bool hasOutline) {
    category.hasOutline = hasOutline;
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
  void deleteCategory(ItemCategory category) => deleteCategories([category]);

  /// 選んだカテゴリをまとめて削除する。中の持ち物は「未分類」に移す。
  /// 「未分類」が含まれていても、それは削除しない。
  void deleteCategories(Iterable<ItemCategory> targets) {
    final ids = {
      for (final category in targets)
        if (canDeleteCategory(category)) category.id,
    };
    final allItems = <CategorizedItem>[
      for (final checklist in checklists) ...[
        ...checklist.items,
        ...checklist.todos,
      ],
      for (final template in templates) ...[
        ...template.items,
        ...template.todos,
      ],
      for (final review in reviews) ...[
        ...review.unused,
        ...review.missing,
        ...?review.ownItems,
      ],
    ];
    for (final item in allItems) {
      if (ids.contains(item.categoryId)) {
        item.categoryId = defaultCategoryId;
      }
    }
    categories.removeWhere((category) => ids.contains(category.id));
    _changed();
  }

  void reorderCategories(int oldIndex, int newIndex) {
    reorderSubset(categories, categories, oldIndex, newIndex);
    _changed();
  }

  // ---------- テンプレート ----------

  PackingTemplate addTemplate(
    String name, {
    ChecklistKind kind = ChecklistKind.packing,
  }) {
    final template = PackingTemplate(name: name, kind: kind);
    templates.add(template);
    _changed();
    return template;
  }

  /// 表示中のチェックリストの中身から、同じ種類のテンプレートを作る。
  /// チェックの状態は写さない。
  PackingTemplate addTemplateFromChecklist(String name) {
    final template = PackingTemplate(
      name: name,
      kind: currentChecklist.kind,
      items: [
        for (final item in currentChecklist.items)
          TemplateItem(name: item.name, categoryId: item.categoryId),
      ],
      todos: [for (final todo in currentChecklist.todos) todo.copy()],
    );
    templates.add(template);
    _changed();
    return template;
  }

  /// 同じ名前のテンプレートがあるかどうか。
  bool isTemplateNameTaken(String name) =>
      templates.any((template) => template.name == name);

  void renameTemplate(PackingTemplate template, String name) {
    template.name = name;
    _changed();
  }

  void deleteTemplate(PackingTemplate template) => deleteTemplates([template]);

  /// 選んだテンプレートをまとめて削除する。チェックリストの持ち物は消えない。
  void deleteTemplates(Iterable<PackingTemplate> targets) {
    final set = targets.toSet();
    templates.removeWhere(set.contains);
    _changed();
  }

  void reorderTemplates(int oldIndex, int newIndex) {
    reorderSubset(templates, templates, oldIndex, newIndex);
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

  /// テンプレートの持ち物の名前だけを変える。並び順とカテゴリは変わらない。
  void renameTemplateItem(TemplateItem item, String name) {
    item.name = name;
    _changed();
  }

  /// テンプレートの持ち物を削除し、元に戻すときのために削除前の位置を返す。
  /// テンプレートの、選んだ持ち物をまとめて削除する。
  void deleteTemplateItems(
    PackingTemplate template,
    Iterable<TemplateItem> items,
  ) {
    final targets = items.toSet();
    template.items.removeWhere(targets.contains);
    _changed();
  }

  /// テンプレートの、選んだ持ち物のカテゴリをまとめて変える。
  void changeTemplateItemsCategory(
    PackingTemplate template,
    Iterable<TemplateItem> items,
    String categoryId,
  ) {
    _moveAllToCategory(template.items, items, categoryId);
    _changed();
  }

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

  /// テンプレートの持ち物を動かす。動かし方は [moveItem] と同じ。
  void moveTemplateItem(
    PackingTemplate template,
    TemplateItem item,
    String categoryId, {
    TemplateItem? after,
    TemplateItem? before,
  }) {
    _moveIn(template.items, item, categoryId, after, before);
    _changed();
  }

  // ---------- 旅行の振り返り ----------

  /// [checklist] の振り返り。まだなければ null を返す。
  TripReview? reviewOf(Checklist checklist) =>
      reviews.where((review) => review.checklistId == checklist.id).firstOrNull;

  /// [checklist] の振り返りを保存する。すでにあれば、その内容を置き換える。
  ///
  /// 忘れやすい物を数えるために、チェックのない物の名前も一緒に残す。
  /// テンプレートの見直しのために、使ったテンプレートと自分で追加した物も残す。
  TripReview saveReview(
    Checklist checklist, {
    required List<ReviewItem> unused,
    required List<ReviewItem> missing,
  }) {
    final existing = reviewOf(checklist);
    final uncheckedNames = _uncheckedNamesOf(checklist);
    if (existing != null) {
      existing
        ..templateIds = _templateIdsOf(checklist)
        ..ownItems = _ownItemsOf(checklist);
      if (uncheckedNames != null) existing.uncheckedNames = uncheckedNames;
      updateReview(existing, unused: unused, missing: missing);
      return existing;
    }
    final review = TripReview(
      checklistId: checklist.id,
      name: checklist.name,
      unused: unused,
      missing: missing,
      uncheckedNames: uncheckedNames ?? const [],
      templateIds: _templateIdsOf(checklist),
      ownItems: _ownItemsOf(checklist),
    );
    reviews.insert(0, review);
    _changed();
    return review;
  }

  /// [checklist] の、チェックのない物の名前。
  ///
  /// チェックが1つもないときは、チェックを使わなかったか一括解除したあとで、
  /// 忘れたかどうかが分からないので null を返す。
  List<String>? _uncheckedNamesOf(Checklist checklist) {
    final checked = {
      for (final item in checklist.items)
        if (item.isChecked) item.name,
    };
    if (checked.isEmpty) return null;
    return {
      for (final item in checklist.items)
        if (!checked.contains(item.name)) item.name,
    }.toList();
  }

  /// 振り返りの内容を置き換える。元のチェックリストが削除されていても使える。
  void updateReview(
    TripReview review, {
    required List<ReviewItem> unused,
    required List<ReviewItem> missing,
  }) {
    review.unused = unused;
    review.missing = missing;
    _changed();
  }

  void deleteReview(TripReview review) {
    reviews.remove(review);
    _changed();
  }

  /// 足りなかった物のうち、同じ名前がまだ [template] にないもの。
  List<ReviewItem> itemsToAdd(TripReview review, PackingTemplate template) {
    final names = template.items.map((item) => item.name).toSet();
    return review.missing.where((item) => !names.contains(item.name)).toList();
  }

  /// 使わなかった物のうち、同じ名前が [template] にあるもの。
  List<ReviewItem> itemsToRemove(TripReview review, PackingTemplate template) {
    final names = template.items.map((item) => item.name).toSet();
    return review.unused.where((item) => names.contains(item.name)).toList();
  }

  /// [review] の旅行で使ったと思われるテンプレート。
  ///
  /// 元のチェックリストと持ち物の名前が最もよく重なるものを選ぶ。
  /// チェックリストが削除済みのときや、重なりがないときは null を返す。
  PackingTemplate? suggestedTemplateFor(TripReview review) {
    final checklist = checklists
        .where((checklist) => checklist.id == review.checklistId)
        .firstOrNull;
    return checklist == null ? null : _closestTemplateTo(checklist);
  }

  /// [checklist] と持ち物の名前が最もよく重なるテンプレート。重なりがなければ null を返す。
  PackingTemplate? _closestTemplateTo(Checklist checklist) {
    final names = checklist.items.map((item) => item.name).toSet();
    PackingTemplate? best;
    var bestScore = 0.0;
    for (final template in templates) {
      final templateNames = template.items.map((item) => item.name).toSet();
      final common = names.intersection(templateNames).length;
      if (common == 0) continue;
      final score = common / names.union(templateNames).length;
      if (score > bestScore) {
        best = template;
        bestScore = score;
      }
    }
    return best;
  }

  /// 選んだ物を [template] に反映する。[remove] と同じ名前の持ち物を削除し、[add] を追加する。
  ///
  /// [restoreTemplateContents] で元に戻せるように、反映する前の持ち物を返す。
  List<TemplateItem> applyToTemplate(
    PackingTemplate template, {
    required Iterable<ReviewItem> add,
    required Iterable<ReviewItem> remove,
  }) {
    final before = List.of(template.items);
    final removedNames = remove.map((item) => item.name).toSet();
    template.items
      ..removeWhere((item) => removedNames.contains(item.name))
      ..addAll(
        add.map(
          (item) => TemplateItem(name: item.name, categoryId: item.categoryId),
        ),
      );
    _changed();
    return before;
  }

  /// テンプレートの持ち物を [items] に戻す。
  void restoreTemplateContents(
    PackingTemplate template,
    List<TemplateItem> items,
  ) {
    template.items
      ..clear()
      ..addAll(items);
    // 戻すまでの間にカテゴリが削除されていたら、「未分類」に入れる。
    final categoryIds = categories.map((category) => category.id).toSet();
    for (final item in template.items) {
      if (!categoryIds.contains(item.categoryId)) {
        item.categoryId = defaultCategoryId;
      }
    }
    _changed();
  }

  // ---------- 振り返りからの提案 ----------

  /// 旅行の準備中のリストなら true。
  ///
  /// テンプレートの持ち物があり、まだ振り返っていないリストを、準備中とみなす。
  bool _isPreparing(Checklist checklist) =>
      checklist.items.any((item) => item.fromTemplate) &&
      reviewOf(checklist) == null;

  /// 準備中の [checklist] に出す提案。反映したか見送ったあとは出さない。
  PackingSuggestions suggestionsOf(Checklist checklist) {
    if (checklist.suggestionsDone || !_isPreparing(checklist)) {
      return PackingSuggestions.none;
    }
    return suggestionsFor(checklist.items, reviews);
  }

  /// 準備中の [checklist] で「忘れやすい」の印を付ける物の名前。2回以上忘れた物に限る。
  Set<String> forgettableNamesFor(Checklist checklist) {
    if (!_isPreparing(checklist)) return const {};
    return {
      for (final item in forgottenItemsOf(reviews))
        if (item.count >= 2) item.name,
    };
  }

  /// 提案のお知らせを出すかどうかを変える。
  void setSuggestionsDone(Checklist checklist, bool value) {
    checklist.suggestionsDone = value;
    _changed();
  }

  /// 選んだ提案を [checklist] に反映する。テンプレートは変えない。
  ///
  /// 元に戻す処理を返す。反映したあとに変えたほかの持ち物は、元に戻してもそのまま残る。
  VoidCallback applySuggestions(
    Checklist checklist, {
    required Iterable<PackingSuggestion> remove,
    required Iterable<PackingSuggestion> add,
  }) {
    final items = checklist.items;
    final removedNames = remove.map((suggestion) => suggestion.name).toSet();
    final removed = items.indexed
        .where((entry) => removedNames.contains(entry.$2.name))
        .toList();
    final added = [
      for (final suggestion in add)
        PackingItem(name: suggestion.name, categoryId: suggestion.categoryId),
    ];
    items
      ..removeWhere((item) => removedNames.contains(item.name))
      ..addAll(added);
    checklist.suggestionsDone = true;
    _changed();

    return () {
      items.removeWhere(added.contains);
      // 戻すまでの間にカテゴリが削除されていたら、「未分類」に入れる。
      final categoryIds = categories.map((category) => category.id).toSet();
      for (final (index, item) in removed) {
        if (!categoryIds.contains(item.categoryId)) {
          item.categoryId = defaultCategoryId;
        }
        _insertInto(items, item, index);
      }
      checklist.suggestionsDone = false;
      _changed();
    };
  }

  // ---------- テンプレートの見直し ----------

  /// [checklist] に使ったテンプレートのID。
  ///
  /// 記録がなかった頃のリストでは、持ち物の重なりから推測する。
  List<String> _templateIdsOf(Checklist checklist) {
    if (checklist.templateIds.isNotEmpty) return List.of(checklist.templateIds);
    if (!checklist.items.any((item) => item.fromTemplate)) return const [];
    return [?_closestTemplateTo(checklist)?.id];
  }

  /// [checklist] に、テンプレートからではなく自分で追加した物。
  List<ReviewItem> _ownItemsOf(Checklist checklist) => [
    for (final item in checklist.items)
      if (!item.fromTemplate)
        ReviewItem(name: item.name, categoryId: item.categoryId),
  ];

  /// [template] の見直し。このテンプレートを使った旅行の振り返りから作る。
  ///
  /// 使ったテンプレートの記録がない古い振り返りは、元のチェックリストが
  /// 残っているときだけ、そこから推測して使う。
  TemplateImprovements improvementsOf(PackingTemplate template) {
    final trips = <TemplateTrip>[];
    for (final review in reviews) {
      final checklist = checklists
          .where((checklist) => checklist.id == review.checklistId)
          .firstOrNull;
      final templateIds =
          review.templateIds ??
          (checklist == null ? const <String>[] : _templateIdsOf(checklist));
      if (!templateIds.contains(template.id)) continue;
      trips.add(
        TemplateTrip(
          review: review,
          ownItems:
              review.ownItems ??
              (checklist == null ? const [] : _ownItemsOf(checklist)),
        ),
      );
    }
    return improvementsFor(template, trips);
  }

  /// 見直しで選んだ答えを [template] に反映する。
  ///
  /// [keep] は外さない物、[skip] は足さない物で、どちらも次から提案しない。
  /// 元に戻す処理を返す。反映したあとに変えたほかの持ち物は、元に戻してもそのまま残る。
  VoidCallback applyImprovements(
    PackingTemplate template, {
    required Iterable<TemplateImprovement> remove,
    required Iterable<TemplateImprovement> add,
    required Iterable<TemplateImprovement> keep,
    required Iterable<TemplateImprovement> skip,
  }) {
    final items = template.items;
    final removedNames = remove.map((improvement) => improvement.name).toSet();
    final removed = items.indexed
        .where((entry) => removedNames.contains(entry.$2.name))
        .toList();
    final added = [
      for (final improvement in add)
        TemplateItem(
          name: improvement.name,
          categoryId: improvement.categoryId,
        ),
    ];
    final kept = keep.map((improvement) => improvement.name).toSet();
    final skipped = skip.map((improvement) => improvement.name).toSet();
    items
      ..removeWhere((item) => removedNames.contains(item.name))
      ..addAll(added);
    template.keptNames.addAll(kept);
    template.skippedNames.addAll(skipped);
    _changed();

    return () {
      items.removeWhere(added.contains);
      // 戻すまでの間にカテゴリが削除されていたら、「未分類」に入れる。
      final categoryIds = categories.map((category) => category.id).toSet();
      for (final (index, item) in removed) {
        if (!categoryIds.contains(item.categoryId)) {
          item.categoryId = defaultCategoryId;
        }
        _insertInto(items, item, index);
      }
      template.keptNames.removeAll(kept);
      template.skippedNames.removeAll(skipped);
      _changed();
    };
  }

  // ---------- 共通の処理 ----------

  /// [list] の中の [targets] のカテゴリを [categoryId] にし、今の順番のまま最後へ並べる。
  void _moveAllToCategory<T extends CategorizedItem>(
    List<T> list,
    Iterable<T> targets,
    String categoryId,
  ) {
    final set = targets.toSet();
    final moving = list.where(set.contains).toList();
    list.removeWhere(set.contains);
    for (final item in moving) {
      item.categoryId = categoryId;
    }
    list.addAll(moving);
  }

  /// [items] の中で [item] を動かし、カテゴリを [categoryId] にする。
  ///
  /// 画面で落とした位置のすぐ上の持ち物が [after]、すぐ下の持ち物が [before]。
  /// [before] があればその前に、なければ [after] の後ろに入れる。どちらもなければ
  /// （そのカテゴリに表示中の持ち物がほかにないとき）リストの最後に入れる。
  /// 「未チェック」の表示で隠れている持ち物の位置は変わらない。
  void _moveIn<T extends CategorizedItem>(
    List<T> items,
    T item,
    String categoryId,
    T? after,
    T? before,
  ) {
    items.remove(item);
    item.categoryId = categoryId;
    if (before != null && items.contains(before)) {
      items.insert(items.indexOf(before), item);
    } else if (after != null && items.contains(after)) {
      items.insert(items.indexOf(after) + 1, item);
    } else {
      items.add(item);
    }
  }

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
