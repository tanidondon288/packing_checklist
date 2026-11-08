/// [all] の一部である [visible] の中で、[oldIndex] の要素を [newIndex] へ動かす。
///
/// [visible] は [all] から一部だけを同じ順番で取り出したもの（例：あるカテゴリの持ち物や、
/// 未チェックの持ち物だけ）。[visible] に入っていない要素の位置は変えない。
///
/// [newIndex] は ReorderableListView の onReorder が渡す値で、
/// 動かす前の並びで数えた挿入位置を表す。
void reorderSubset<T>(
  List<T> all,
  List<T> visible,
  int oldIndex,
  int newIndex,
) {
  if (newIndex > oldIndex) {
    newIndex -= 1;
  }
  final reordered = List<T>.of(visible);
  final moved = reordered.removeAt(oldIndex);
  reordered.insert(newIndex, moved);

  // all の中で visible の要素がある位置へ、新しい順番で入れ直す。
  final visibleSet = visible.toSet();
  var next = 0;
  for (var i = 0; i < all.length; i++) {
    if (visibleSet.contains(all[i])) {
      all[i] = reordered[next];
      next++;
    }
  }
}
