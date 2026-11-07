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

  test('JSONに変換して復元しても内容が変わらない', () {
    final original = PackingItem(name: '財布', isChecked: true);

    final restored = PackingItem.fromJson(original.toJson());

    expect(restored.id, original.id);
    expect(restored.name, '財布');
    expect(restored.isChecked, isTrue);
  });
}
