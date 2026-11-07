import '../data/domestic_template.dart';
import 'checklist.dart';
import 'item_category.dart';
import 'packing_template.dart';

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
  }) {
    _normalize();
  }

  /// 初めて起動したときのデータ。
  ///
  /// 「国内旅行」テンプレートと、そのカテゴリ、「未分類」、
  /// 空のチェックリストを1つ用意する。
  factory AppData.initial() {
    final categories = <ItemCategory>[];
    final templateItems = <TemplateItem>[];
    for (final entry in domesticTemplateItems.entries) {
      final category = ItemCategory(name: entry.key);
      categories.add(category);
      for (final name in entry.value) {
        templateItems.add(TemplateItem(name: name, categoryId: category.id));
      }
    }
    final uncategorized = ItemCategory(name: uncategorizedName);
    categories.add(uncategorized);
    final checklist = Checklist(name: '持ち物リスト');

    return AppData(
      categories: categories,
      checklists: [checklist],
      templates: [
        PackingTemplate(name: domesticTemplateName, items: templateItems),
      ],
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
    );
  }

  /// カテゴリ。チェックリストの見出しは、このリストの順番で並ぶ。
  final List<ItemCategory> categories;
  final List<Checklist> checklists;
  final List<PackingTemplate> templates;
  String currentChecklistId;

  /// 「未分類」カテゴリのID。持ち物の追加時に最初から選ばれ、
  /// 存在しないカテゴリを指す持ち物の移し先にもなる。名前を変えても役割は変わらない。
  String defaultCategoryId;

  /// true のとき、チェックリストでは未チェックの持ち物だけを表示する。
  bool showUncheckedOnly;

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
  };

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
      for (final item in checklist.items) {
        if (!categoryIds.contains(item.categoryId)) {
          item.categoryId = fallbackId;
        }
      }
    }
    for (final template in templates) {
      for (final item in template.items) {
        if (!categoryIds.contains(item.categoryId)) {
          item.categoryId = fallbackId;
        }
      }
    }
  }
}
