import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/app_storage.dart';
import 'package:packing_checklist/models/app_data.dart';
import 'package:packing_checklist/models/packing_item.dart';

void main() {
  test('保存データがなければ null を返す', () async {
    SharedPreferences.setMockInitialValues({});

    expect(await AppStorage().load(), isNull);
  });

  test('保存したデータを読み込める', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = AppStorage();
    final data = AppData.initial();
    data.currentChecklist.items.add(
      PackingItem(name: '財布', categoryId: data.categories.first.id),
    );

    await storage.save(data);
    final loaded = await storage.load();

    expect(jsonEncode(loaded!.toJson()), jsonEncode(data.toJson()));
  });

  for (final brokenData in [
    'JSONではない文字列',
    '["オブジェクトではない"]',
    '{"categories": []}',
  ]) {
    test('壊れたデータは null として扱う: $brokenData', () async {
      SharedPreferences.setMockInitialValues({'app_data_v2': brokenData});

      expect(await AppStorage().load(), isNull);
    });
  }
}
