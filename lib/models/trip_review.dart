import 'categorized_item.dart';
import 'id.dart';

/// 振り返りに記録した物1件。
class ReviewItem implements CategorizedItem {
  ReviewItem({required this.name, required this.categoryId})
    : id = generateId();

  ReviewItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      categoryId = json['categoryId'] as String;

  @override
  final String id;
  @override
  String name;
  @override
  String categoryId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'categoryId': categoryId,
  };
}

/// 旅行の振り返り1件。1つのチェックリストにつき1件まで作る。
///
/// 名前を写して持つので、元のチェックリストを削除しても記録は残る。
class TripReview {
  TripReview({
    required this.checklistId,
    required this.name,
    required this.unused,
    required this.missing,
    this.uncheckedNames = const [],
    this.templateIds,
    this.ownItems,
  }) : id = generateId();

  TripReview.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      checklistId = json['checklistId'] as String,
      name = json['name'] as String,
      unused = _parseItems(json['unused']),
      missing = _parseItems(json['missing']),
      // この項目がない古い保存データでは、チェックの有無が分からないので空にする。
      uncheckedNames =
          (json['uncheckedNames'] as List<dynamic>?)?.cast<String>() ??
          const [],
      templateIds = (json['templateIds'] as List<dynamic>?)?.cast<String>(),
      ownItems = json['ownItems'] == null
          ? null
          : _parseItems(json['ownItems']);

  static List<ReviewItem> _parseItems(dynamic json) => (json as List<dynamic>)
      .map((entry) => ReviewItem.fromJson(entry as Map<String, dynamic>))
      .toList();

  final String id;

  /// 振り返ったチェックリストのID。削除済みのチェックリストを指すこともある。
  final String checklistId;

  /// チェックリストの名前（例：2026/12/19 国内旅行）。
  String name;

  /// 使わなかった物。
  List<ReviewItem> unused;

  /// 足りなかった物。
  List<ReviewItem> missing;

  /// 振り返ったとき、チェックリストにあるのにチェックがなかった物の名前。
  ///
  /// 使わなかった物も含む。忘れやすい物を数えるために使う。
  List<String> uncheckedNames;

  /// 旅行に使ったテンプレートのID。記録がなかった頃の振り返りでは null。
  List<String>? templateIds;

  /// テンプレートからではなく、自分でリストに追加した物。
  /// 記録がなかった頃の振り返りでは null。
  List<ReviewItem>? ownItems;

  Map<String, dynamic> toJson() => {
    'id': id,
    'checklistId': checklistId,
    'name': name,
    'unused': unused.map((item) => item.toJson()).toList(),
    'missing': missing.map((item) => item.toJson()).toList(),
    if (uncheckedNames.isNotEmpty) 'uncheckedNames': uncheckedNames,
    'templateIds': ?templateIds,
    'ownItems': ?ownItems?.map((item) => item.toJson()).toList(),
  };
}
