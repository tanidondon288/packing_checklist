import '../models/trip_review.dart';

/// 忘れた旅行1回分。
class ForgottenTrip {
  const ForgottenTrip({required this.tripName, required this.wasMissing});

  /// 旅行の名前（例：2026/12/19 国内旅行）。
  final String tripName;

  /// 「足りなかった」と記録したら true。リストにあったのにチェックがなければ false。
  final bool wasMissing;
}

/// 忘れやすい物1件。
class ForgottenItem {
  const ForgottenItem({
    required this.name,
    required this.rank,
    required this.trips,
  });

  final String name;

  /// 順位。忘れた回数が同じ物は、同じ順位になる（1位、2位、2位、4位）。
  final int rank;

  /// 忘れた旅行。新しい順。
  final List<ForgottenTrip> trips;

  int get count => trips.length;
  int get missingCount => trips.where((trip) => trip.wasMissing).length;
  int get uncheckedCount => count - missingCount;
}

/// [reviews]（新しい順）の記録から、忘れた回数の多い順に並べる。持ち物は名前で見分ける。
///
/// 1つの旅行につき1回だけ数える。チェックがなくても、「使わなかった」と記録した物は、
/// わざと置いていったと考えて数えない。
/// 同じ回数のときは、「足りなかった」の多い物、新しく忘れた物の順にする。
List<ForgottenItem> forgottenItemsOf(List<TripReview> reviews) {
  final tripsByName = <String, List<ForgottenTrip>>{};
  void add(String name, TripReview review, {required bool wasMissing}) {
    tripsByName
        .putIfAbsent(name, () => [])
        .add(ForgottenTrip(tripName: review.name, wasMissing: wasMissing));
  }

  for (final review in reviews) {
    final missing = review.missing.map((item) => item.name).toSet();
    final unused = review.unused.map((item) => item.name).toSet();
    for (final name in missing) {
      add(name, review, wasMissing: true);
    }
    for (final name in review.uncheckedNames.toSet()) {
      if (missing.contains(name) || unused.contains(name)) continue;
      add(name, review, wasMissing: false);
    }
  }

  int missingCountOf(List<ForgottenTrip> trips) =>
      trips.where((trip) => trip.wasMissing).length;
  // List.sort は同じ順位の順番を保たないので、元の順番（新しい順）も比べる。
  final sorted = tripsByName.entries.indexed.toList()
    ..sort((a, b) {
      final (indexA, entryA) = a;
      final (indexB, entryB) = b;
      final byCount = entryB.value.length.compareTo(entryA.value.length);
      if (byCount != 0) return byCount;
      final byMissing = missingCountOf(
        entryB.value,
      ).compareTo(missingCountOf(entryA.value));
      return byMissing != 0 ? byMissing : indexA.compareTo(indexB);
    });

  final result = <ForgottenItem>[];
  for (final (index, (_, entry)) in sorted.indexed) {
    final isTie = result.isNotEmpty && result.last.count == entry.value.length;
    result.add(
      ForgottenItem(
        name: entry.key,
        rank: isTie ? result.last.rank : index + 1,
        trips: entry.value,
      ),
    );
  }
  return result;
}
