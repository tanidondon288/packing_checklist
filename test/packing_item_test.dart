import 'package:flutter_test/flutter_test.dart';

import 'package:packing_checklist/models/packing_item.dart';

void main() {
  test('一括で作ってもIDが重複しない', () {
    final ids = List.generate(1000, (_) => PackingItem(name: 'テスト').id);

    expect(ids.toSet().length, 1000);
  });

  test('チェックの初期値は未チェック', () {
    expect(PackingItem(name: 'テスト').isChecked, isFalse);
  });
}
