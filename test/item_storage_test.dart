import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/item_storage.dart';
import 'package:packing_checklist/models/packing_item.dart';

void main() {
  test('保存データがなければ空のリストを返す', () async {
    SharedPreferences.setMockInitialValues({});

    expect(await ItemStorage().load(), isEmpty);
  });

  test('保存したリストを同じ順番で読み込める', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = ItemStorage();
    final wallet = PackingItem(name: '財布', isChecked: true);
    final charger = PackingItem(name: '充電器');

    await storage.save([wallet, charger]);
    final loaded = await storage.load();

    expect(loaded.map((item) => item.id), [wallet.id, charger.id]);
    expect(loaded.map((item) => item.name), ['財布', '充電器']);
    expect(loaded.map((item) => item.isChecked), [true, false]);
  });

  for (final brokenData in [
    'JSONではない文字列',
    '{"name": "配列ではない"}',
    '[{"name": "項目不足"}]',
  ]) {
    test('壊れたデータは空のリストとして扱う: $brokenData', () async {
      SharedPreferences.setMockInitialValues({'packing_items_v1': brokenData});

      expect(await ItemStorage().load(), isEmpty);
    });
  }
}
