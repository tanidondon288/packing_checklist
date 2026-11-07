import 'package:flutter_test/flutter_test.dart';

import 'package:packing_checklist/data/reorder.dart';

void main() {
  test('下へ動かす（onReorder は動かす前の位置で数えた値を渡す）', () {
    final all = ['A', 'B', 'C', 'D'];

    // A を C の後ろへ。onReorder は newIndex = 3 を渡す。
    reorderSubset(all, List.of(all), 0, 3);

    expect(all, ['B', 'C', 'A', 'D']);
  });

  test('上へ動かす', () {
    final all = ['A', 'B', 'C', 'D'];

    reorderSubset(all, List.of(all), 3, 1);

    expect(all, ['A', 'D', 'B', 'C']);
  });

  test('一部だけを並び替えても、それ以外の位置は変わらない', () {
    // 小文字が別カテゴリの持ち物、大文字が並び替えるカテゴリの持ち物。
    final all = ['A', 'x', 'B', 'y', 'C'];
    final visible = ['A', 'B', 'C'];

    // C を先頭へ。
    reorderSubset(all, visible, 2, 0);

    expect(all, ['C', 'x', 'A', 'y', 'B']);
  });
}
