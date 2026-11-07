import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:packing_checklist/data/domestic_template.dart';
import 'package:packing_checklist/models/app_data.dart';
import 'package:packing_checklist/models/checklist.dart';
import 'package:packing_checklist/models/item_category.dart';
import 'package:packing_checklist/models/packing_item.dart';
import 'package:packing_checklist/models/packing_template.dart';

void main() {
  group('初期データ', () {
    final data = AppData.initial();

    test('テンプレートと同じ順番でカテゴリを作る', () {
      expect(
        data.categories.map((category) => category.name),
        domesticTemplateItems.keys,
      );
    });

    test('空のチェックリストが1つあり、それを表示する', () {
      expect(data.checklists, hasLength(1));
      expect(data.currentChecklist.items, isEmpty);
    });

    test('国内旅行テンプレートの持ち物にカテゴリが付いている', () {
      final template = data.templates.single;
      final nameById = {
        for (final category in data.categories) category.id: category.name,
      };

      expect(template.name, domesticTemplateName);
      for (final entry in domesticTemplateItems.entries) {
        final names = template.items
            .where((item) => nameById[item.categoryId] == entry.key)
            .map((item) => item.name);
        expect(names, entry.value);
      }
    });

    test('テンプレートの中に同じ名前が重複していない', () {
      final names = domesticTemplateItems.values.expand((names) => names);
      expect(names.toSet().length, names.length);
    });
  });

  test('JSONに変換して復元しても内容が変わらない', () {
    final original = AppData.initial();
    original.currentChecklist.items.add(
      PackingItem(
        name: '財布',
        categoryId: original.categories.first.id,
        isChecked: true,
      ),
    );

    final restored = AppData.fromJson(
      jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
    );

    expect(jsonEncode(restored.toJson()), jsonEncode(original.toJson()));
  });

  group('食い違ったデータを直す', () {
    test('存在しないカテゴリの持ち物は先頭のカテゴリに入れる', () {
      final category = ItemCategory(name: '貴重品');
      final checklist = Checklist(
        name: 'テスト',
        items: [PackingItem(name: '財布', categoryId: 'deleted')],
      );
      final template = PackingTemplate(
        name: 'テスト',
        items: [TemplateItem(name: '現金', categoryId: 'deleted')],
      );

      final data = AppData(
        categories: [category],
        checklists: [checklist],
        templates: [template],
        currentChecklistId: checklist.id,
      );

      expect(data.currentChecklist.items.single.categoryId, category.id);
      expect(data.templates.single.items.single.categoryId, category.id);
    });

    test('カテゴリやチェックリストが空なら1つ作る', () {
      final data = AppData(
        categories: [],
        checklists: [],
        templates: [],
        currentChecklistId: 'missing',
      );

      expect(data.categories, hasLength(1));
      expect(data.checklists, hasLength(1));
      expect(data.currentChecklist, same(data.checklists.single));
    });
  });
}
