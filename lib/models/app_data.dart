import 'categorized_item.dart';
import '../data/domestic_template.dart';
import 'app_design_id.dart';
import 'app_shape_id.dart';
import 'checklist.dart';
import 'item_category.dart';
import 'packing_template.dart';
import 'trip_review.dart';

/// 持ち物を追加するときに最初から選ばれているカテゴリの、初期の名前。
const String uncategorizedName = '未分類';

/// アプリが保存するデータ全体。
class AppData {
  AppData({
    required this.categories,
    required this.checklists,
    required this.templates,
    required this.currentChecklistId,
    required this.defaultCategoryId,
    this.showUncheckedOnly = false,
    this.designId = AppDesignId.simple,
    this.shapeId = AppShapeId.auto,
    this.sampleTemplatesVersion = 0,
    List<TripReview>? reviews,
  }) : reviews = reviews ?? [] {
    _normalize();
    if (sampleTemplatesVersion < currentSampleTemplatesVersion) {
      _addSampleTemplates();
    }
  }

  /// 用意するテンプレート（[sampleTemplates]）の版。テンプレートを増やしたら上げる。
  ///
  /// 保存データの版がこれより古ければ、まだないテンプレートを1度だけ追加する。
  /// 追加したあとに削除したテンプレートが、また増えることはない。
  static const int currentSampleTemplatesVersion = 2;

  /// 初めて起動したときのデータ。
  ///
  /// 「未分類」と空のチェックリストを1つ作る。テンプレート（[sampleTemplates]）と
  /// そのカテゴリは、コンストラクタが追加する。
  factory AppData.initial() {
    final uncategorized = ItemCategory(name: uncategorizedName);
    final checklist = Checklist(name: '持ち物リスト');

    return AppData(
      categories: [uncategorized],
      checklists: [checklist],
      templates: [],
      currentChecklistId: checklist.id,
      defaultCategoryId: uncategorized.id,
    );
  }

  /// 保存データ（JSON）から復元する。
  factory AppData.fromJson(Map<String, dynamic> json) {
    List<T> parseList<T>(String key, T Function(Map<String, dynamic>) parse) {
      return (json[key] as List<dynamic>)
          .map((entry) => parse(entry as Map<String, dynamic>))
          .toList();
    }

    return AppData(
      categories: parseList('categories', ItemCategory.fromJson),
      checklists: parseList('checklists', Checklist.fromJson),
      templates: parseList('templates', PackingTemplate.fromJson),
      currentChecklistId: json['currentChecklistId'] as String,
      // この項目がない古い保存データでは、_normalize が「未分類」を作る。
      defaultCategoryId: json['defaultCategoryId'] as String? ?? '',
      showUncheckedOnly: json['showUncheckedOnly'] as bool? ?? false,
      designId: AppDesignId.fromName(json['design'] as String?),
      shapeId: AppShapeId.fromName(json['shape'] as String?),
      // この項目がない古い保存データでは 0 になり、テンプレートが追加される。
      sampleTemplatesVersion: json['sampleTemplatesVersion'] as int? ?? 0,
      // この項目がない古い保存データでは、振り返りの記録なしとして扱う。
      reviews: json['reviews'] == null
          ? null
          : parseList('reviews', TripReview.fromJson),
    );
  }

  /// カテゴリ。チェックリストの見出しは、このリストの順番で並ぶ。
  final List<ItemCategory> categories;
  final List<Checklist> checklists;
  final List<PackingTemplate> templates;

  /// 旅行の振り返りの記録。新しいものから順に並ぶ。
  final List<TripReview> reviews;
  String currentChecklistId;

  /// 「未分類」カテゴリのID。持ち物の追加時に最初から選ばれ、
  /// 存在しないカテゴリを指す持ち物の移し先にもなる。名前を変えても役割は変わらない。
  String defaultCategoryId;

  /// true のとき、チェックリストでは未チェックの持ち物だけを表示する。
  bool showUncheckedOnly;

  /// アプリ全体のデザイン。
  AppDesignId designId;

  /// チェックボックスやカードなどの形。
  AppShapeId shapeId;

  /// 追加済みのテンプレートの版。[currentSampleTemplatesVersion] を参照。
  int sampleTemplatesVersion;

  /// 今表示しているチェックリスト。
  Checklist get currentChecklist =>
      checklists.firstWhere((checklist) => checklist.id == currentChecklistId);

  Map<String, dynamic> toJson() => {
    'categories': categories.map((category) => category.toJson()).toList(),
    'checklists': checklists.map((checklist) => checklist.toJson()).toList(),
    'templates': templates.map((template) => template.toJson()).toList(),
    'currentChecklistId': currentChecklistId,
    'defaultCategoryId': defaultCategoryId,
    'showUncheckedOnly': showUncheckedOnly,
    'design': designId.name,
    'shape': shapeId.name,
    'sampleTemplatesVersion': sampleTemplatesVersion,
    'reviews': reviews.map((review) => review.toJson()).toList(),
  };

  /// [sampleTemplates] のうち、保存データの版より新しく、同じ名前がまだないものを追加する。
  ///
  /// 持ち物のカテゴリは名前が同じものを使い、なければ「未分類」の手前に作る。
  void _addSampleTemplates() {
    ItemCategory categoryNamed(String name) {
      for (final category in categories) {
        if (category.name == name) return category;
      }
      final category = ItemCategory(name: name);
      final defaultIndex = categories.indexWhere(
        (category) => category.id == defaultCategoryId,
      );
      categories.insert(
        defaultIndex == categories.length - 1
            ? defaultIndex
            : categories.length,
        category,
      );
      return category;
    }

    final savedVersion = sampleTemplatesVersion;
    final existingNames = templates.map((template) => template.name).toSet();
    for (final sample in sampleTemplates) {
      if (existingNames.contains(sample.name)) continue;
      // 保存データの版の時点ですでにあったテンプレートは、削除されていても足さない。
      if ((sampleTemplateAddedIn[sample.name] ?? 1) <= savedVersion) continue;
      templates.add(
        PackingTemplate(
          name: sample.name,
          items: [
            for (final MapEntry(key: categoryName, value: names)
                in sample.items.entries)
              for (final name in names)
                TemplateItem(
                  name: name,
                  categoryId: categoryNamed(categoryName).id,
                ),
          ],
        ),
      );
    }
    sampleTemplatesVersion = currentSampleTemplatesVersion;
  }

  /// データの食い違いを直し、画面が必ず表示できる状態にする。
  void _normalize() {
    if (!categories.any((category) => category.id == defaultCategoryId)) {
      final uncategorized = ItemCategory(name: uncategorizedName);
      categories.add(uncategorized);
      defaultCategoryId = uncategorized.id;
    }
    if (checklists.isEmpty) {
      checklists.add(Checklist(name: '持ち物リスト'));
    }
    if (!checklists.any((checklist) => checklist.id == currentChecklistId)) {
      currentChecklistId = checklists.first.id;
    }

    // 存在しないカテゴリを指す持ち物は、「未分類」に入れる。
    final categoryIds = categories.map((category) => category.id).toSet();
    final fallbackId = defaultCategoryId;
    for (final checklist in checklists) {
      for (final CategorizedItem item in [
        ...checklist.items,
        ...checklist.todos,
      ]) {
        if (!categoryIds.contains(item.categoryId)) {
          item.categoryId = fallbackId;
        }
      }
    }
    for (final review in reviews) {
      for (final item in [
        ...review.unused,
        ...review.missing,
        ...?review.ownItems,
      ]) {
        if (!categoryIds.contains(item.categoryId)) {
          item.categoryId = fallbackId;
        }
      }
    }
    for (final template in templates) {
      for (final CategorizedItem item in [
        ...template.items,
        ...template.todos,
      ]) {
        if (!categoryIds.contains(item.categoryId)) {
          item.categoryId = fallbackId;
        }
      }
    }
  }
}
