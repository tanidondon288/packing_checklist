import '../models/packing_item.dart';
import '../models/trip_review.dart';

/// 振り返りの記録から出す提案1件。
class PackingSuggestion {
  const PackingSuggestion({
    required this.name,
    required this.categoryId,
    required this.count,
    required this.latestTripName,
  });

  /// 持ち物の名前。
  final String name;

  /// 最後に記録したときのカテゴリ。
  final String categoryId;

  /// 同じ記録をした旅行の数。
  final int count;

  /// 最後に記録した旅行の名前（例：2026/12/19 国内旅行）。
  final String latestTripName;
}

/// 準備中のチェックリストに出す提案。どちらも回数の多い順、同じ回数なら新しい順に並ぶ。
class PackingSuggestions {
  const PackingSuggestions({required this.toRemove, required this.toAdd});

  static const PackingSuggestions none = PackingSuggestions(
    toRemove: [],
    toAdd: [],
  );

  /// 「外す？」：前に使わなかった物で、チェックリストにある物。
  final List<PackingSuggestion> toRemove;

  /// 「足す？」：前に足りなかった物で、チェックリストにない物。
  final List<PackingSuggestion> toAdd;

  int get length => toRemove.length + toAdd.length;
  bool get isEmpty => length == 0;
}

/// [reviews]（新しい順）の記録から、[items] への提案を作る。持ち物は名前で見分ける。
///
/// 同じ物に「使わなかった」と「足りなかった」の両方の記録があるときは、新しいほうに合わせる。
PackingSuggestions suggestionsFor(
  List<PackingItem> items,
  List<TripReview> reviews,
) {
  final namesInList = items.map((item) => item.name).toSet();

  // 名前ごとの、最後の記録が「足りなかった」かどうか。
  final isMissingLatest = <String, bool>{};
  for (final review in reviews) {
    // 1つの旅行に両方あるときは、持って行くほう（足りなかった）を優先する。
    for (final item in review.missing) {
      isMissingLatest.putIfAbsent(item.name, () => true);
    }
    for (final item in review.unused) {
      isMissingLatest.putIfAbsent(item.name, () => false);
    }
  }

  return PackingSuggestions(
    toRemove: _collect(
      reviews,
      (review) => review.unused,
      (name) => namesInList.contains(name) && isMissingLatest[name] == false,
    ),
    toAdd: _collect(
      reviews,
      (review) => review.missing,
      (name) => !namesInList.contains(name) && isMissingLatest[name] == true,
    ),
  );
}

List<PackingSuggestion> _collect(
  List<TripReview> reviews,
  List<ReviewItem> Function(TripReview review) itemsOf,
  bool Function(String name) test,
) {
  final latest = <String, (ReviewItem, TripReview)>{};
  final counts = <String, int>{};
  for (final review in reviews) {
    // 1つの旅行に同じ名前が重なっていても、1回と数える。
    final counted = <String>{};
    for (final item in itemsOf(review)) {
      if (!test(item.name) || !counted.add(item.name)) continue;
      latest.putIfAbsent(item.name, () => (item, review));
      counts.update(item.name, (count) => count + 1, ifAbsent: () => 1);
    }
  }
  final found = [
    for (final MapEntry(key: name, value: (item, review)) in latest.entries)
      PackingSuggestion(
        name: name,
        categoryId: item.categoryId,
        count: counts[name]!,
        latestTripName: review.name,
      ),
  ];
  // List.sort は同じ回数の順番を保たないので、元の順番（新しい順）も比べる。
  final sorted = found.indexed.toList()
    ..sort((a, b) {
      final byCount = b.$2.count.compareTo(a.$2.count);
      return byCount != 0 ? byCount : a.$1.compareTo(b.$1);
    });
  return [for (final (_, suggestion) in sorted) suggestion];
}
