import '../models/categorized_item.dart';
import '../models/packing_template.dart';
import '../models/trip_review.dart';

/// テンプレートの見直しに出すまでに必要な、同じ記録の回数。
///
/// テンプレートは次の旅行からずっと使うので、1回だけの記録では出さない。
const int minImprovementCount = 2;

/// テンプレートを使った旅行1回分の記録。
class TemplateTrip {
  const TemplateTrip({required this.review, required this.ownItems});

  final TripReview review;

  /// テンプレートからではなく、自分でリストに追加した物。
  final List<ReviewItem> ownItems;
}

/// テンプレートの見直しの提案1件。
class TemplateImprovement {
  const TemplateImprovement({
    required this.name,
    required this.categoryId,
    this.unusedCount = 0,
    this.missingCount = 0,
    this.ownCount = 0,
  });

  final String name;

  /// 最後に記録したときのカテゴリ。
  final String categoryId;

  /// 使わなかった旅行の数。
  final int unusedCount;

  /// 足りなかった旅行の数。
  final int missingCount;

  /// 自分でリストに追加した旅行の数。
  final int ownCount;
}

/// テンプレート1つ分の見直し。どちらも回数の多い順、同じ回数なら新しい順に並ぶ。
class TemplateImprovements {
  const TemplateImprovements({
    required this.tripCount,
    required this.toRemove,
    required this.toAdd,
  });

  /// もとにした旅行の数。
  final int tripCount;

  /// 「外す？」：テンプレートにあって、使わなかった物。
  final List<TemplateImprovement> toRemove;

  /// 「足す？」：テンプレートになくて、足りなかったか、自分で追加した物。
  final List<TemplateImprovement> toAdd;

  int get length => toRemove.length + toAdd.length;
  bool get isEmpty => length == 0;
}

/// [trips]（新しい順）の記録から、[template] の見直しを作る。持ち物は名前で見分ける。
///
/// 「使わなかった」と「足りなかった・自分で追加した」の両方の記録がある物は、
/// 新しいほうに合わせる。「今のまま」を選んだ物は出さない。
TemplateImprovements improvementsFor(
  PackingTemplate template,
  List<TemplateTrip> trips,
) {
  final latest = <String, ({CategorizedItem item, bool isNeeded})>{};
  final unused = <String, int>{};
  final missing = <String, int>{};
  final own = <String, int>{};

  // 1つの旅行に同じ名前が重なっていても、1回と数える。
  void count(Map<String, int> counts, Iterable<String> names) {
    for (final name in names.toSet()) {
      counts.update(name, (count) => count + 1, ifAbsent: () => 1);
    }
  }

  for (final TemplateTrip(:review, :ownItems) in trips) {
    final missingNames = review.missing.map((item) => item.name).toSet();
    final unusedNames = review.unused.map((item) => item.name).toSet();
    // 自分で追加しても使わなかった物は、必要だったとは数えない。
    final usedOwnItems = ownItems.where(
      (item) => !unusedNames.contains(item.name),
    );
    // 1つの旅行に両方あるときは、持って行くほう（足りなかった）を優先する。
    for (final item in [...review.missing, ...usedOwnItems]) {
      latest.putIfAbsent(item.name, () => (item: item, isNeeded: true));
    }
    for (final item in review.unused) {
      latest.putIfAbsent(item.name, () => (item: item, isNeeded: false));
    }
    count(missing, missingNames);
    count(unused, unusedNames.difference(missingNames));
    count(own, usedOwnItems.map((item) => item.name));
  }

  final namesInTemplate = template.items.map((item) => item.name).toSet();
  final toRemove = <TemplateImprovement>[];
  final toAdd = <TemplateImprovement>[];
  for (final MapEntry(key: name, value: (:item, :isNeeded)) in latest.entries) {
    final improvement = TemplateImprovement(
      name: name,
      categoryId: item.categoryId,
      unusedCount: unused[name] ?? 0,
      missingCount: missing[name] ?? 0,
      ownCount: own[name] ?? 0,
    );
    if (namesInTemplate.contains(name)) {
      if (!isNeeded &&
          improvement.unusedCount >= minImprovementCount &&
          !template.keptNames.contains(name)) {
        toRemove.add(improvement);
      }
    } else if (isNeeded &&
        _neededCount(improvement) >= minImprovementCount &&
        !template.skippedNames.contains(name)) {
      toAdd.add(improvement);
    }
  }
  return TemplateImprovements(
    tripCount: trips.length,
    toRemove: _sorted(toRemove, (improvement) => improvement.unusedCount),
    toAdd: _sorted(toAdd, _neededCount),
  );
}

/// 「足りなかった」と「自分で追加した」の、多いほうの回数。
int _neededCount(TemplateImprovement improvement) =>
    improvement.missingCount > improvement.ownCount
    ? improvement.missingCount
    : improvement.ownCount;

/// 回数の多い順に並べる。List.sort は同じ回数の順番を保たないので、元の順番も比べる。
List<TemplateImprovement> _sorted(
  List<TemplateImprovement> improvements,
  int Function(TemplateImprovement improvement) countOf,
) {
  final sorted = improvements.indexed.toList()
    ..sort((a, b) {
      final byCount = countOf(b.$2).compareTo(countOf(a.$2));
      return byCount != 0 ? byCount : a.$1.compareTo(b.$1);
    });
  return [for (final (_, improvement) in sorted) improvement];
}
