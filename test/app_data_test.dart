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

    test('テンプレートに出てくる順番でカテゴリを作り、最後に「未分類」を置く', () {
      final expected = <String>{
        for (final sample in sampleTemplates) ...sample.items.keys,
      };
      expect(data.categories.map((category) => category.name), [
        ...expected,
        uncategorizedName,
      ]);
      expect(data.defaultCategoryId, data.categories.last.id);
    });

    test('空のチェックリストが1つあり、それを表示する', () {
      expect(data.checklists, hasLength(1));
      expect(data.currentChecklist.items, isEmpty);
    });

    test('用意したテンプレートが、この順番で並ぶ', () {
      expect(data.templates.map((template) => template.name), [
        for (final sample in sampleTemplates) sample.name,
      ]);
      expect(
        data.templates.map((template) => template.name),
        contains('長野スキー'),
      );
    });

    test('テンプレートの持ち物にカテゴリが付いている', () {
      final nameById = {
        for (final category in data.categories) category.id: category.name,
      };

      for (final sample in sampleTemplates) {
        final template = data.templates.firstWhere(
          (t) => t.name == sample.name,
        );
        for (final entry in sample.items.entries) {
          final names = template.items
              .where((item) => nameById[item.categoryId] == entry.key)
              .map((item) => item.name);
          expect(names, entry.value, reason: '${sample.name}の${entry.key}');
        }
      }
    });

    test('テンプレートの中に同じ名前が重複していない', () {
      for (final sample in sampleTemplates) {
        final names = sample.items.values.expand((names) => names);
        expect(names.toSet().length, names.length, reason: sample.name);
      }
    });
  });

  group('テンプレートの追加（古い保存データ）', () {
    /// テンプレートを追加する前の保存形式を再現する。
    Map<String, dynamic> oldJsonOf(AppData data) =>
        jsonDecode(jsonEncode(data.toJson()..remove('sampleTemplatesVersion')))
            as Map<String, dynamic>;

    test('まだないテンプレートだけを追加し、既存のカテゴリを使う', () {
      final current = AppData.initial();
      current.templates.removeWhere((t) => t.name != domesticTemplateName);
      final json = oldJsonOf(current);

      final data = AppData.fromJson(json);

      expect(data.templates, hasLength(sampleTemplates.length));
      expect(data.templates.first.name, domesticTemplateName);
      // 「貴重品」は同じものを使い、増やさない。
      expect(data.categories.where((c) => c.name == '貴重品'), hasLength(1));
      expect(data.categories.last.name, uncategorizedName);
    });

    test('一度追加したあとに削除したテンプレートは、また追加しない', () {
      final current = AppData.initial();
      current.templates.removeWhere((t) => t.name == '長野スキー');

      final data = AppData.fromJson(
        jsonDecode(jsonEncode(current.toJson())) as Map<String, dynamic>,
      );

      expect(data.templates.map((t) => t.name), isNot(contains('長野スキー')));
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
    test('存在しないカテゴリの持ち物は「未分類」に入れる', () {
      final valuables = ItemCategory(name: '貴重品');
      final uncategorized = ItemCategory(name: uncategorizedName);
      final checklist = Checklist(
        name: 'テスト',
        items: [PackingItem(name: '財布', categoryId: 'deleted')],
      );
      final template = PackingTemplate(
        name: 'テスト',
        items: [TemplateItem(name: '現金', categoryId: 'deleted')],
      );

      final data = AppData(
        categories: [valuables, uncategorized],
        checklists: [checklist],
        templates: [template],
        currentChecklistId: checklist.id,
        defaultCategoryId: uncategorized.id,
        sampleTemplatesVersion: AppData.currentSampleTemplatesVersion,
      );

      expect(data.currentChecklist.items.single.categoryId, uncategorized.id);
      expect(data.templates.single.items.single.categoryId, uncategorized.id);
    });

    test('カテゴリやチェックリストが空なら「未分類」とリストを1つ作る', () {
      final data = AppData(
        categories: [],
        checklists: [],
        templates: [],
        currentChecklistId: 'missing',
        defaultCategoryId: 'missing',
        sampleTemplatesVersion: AppData.currentSampleTemplatesVersion,
      );

      expect(data.categories.single.name, uncategorizedName);
      expect(data.defaultCategoryId, data.categories.single.id);
      expect(data.checklists, hasLength(1));
      expect(data.currentChecklist, same(data.checklists.single));
    });

    test('「未分類」のない古い保存データには、持ち物を残したまま「未分類」を足す', () {
      final current = AppData.initial();
      final valuablesId = current.categories.first.id;
      current.currentChecklist.items.add(
        PackingItem(name: '財布', categoryId: valuablesId, isChecked: true),
      );
      // 1つ前のコミットの保存形式を再現する（defaultCategoryId と「未分類」がない）。
      final oldJson = current.toJson()
        ..remove('defaultCategoryId')
        ..['categories'] = (current.toJson()['categories'] as List)
            .where((category) => category['name'] != uncategorizedName)
            .toList();

      final data = AppData.fromJson(
        jsonDecode(jsonEncode(oldJson)) as Map<String, dynamic>,
      );

      expect(data.categories.last.name, uncategorizedName);
      expect(data.defaultCategoryId, data.categories.last.id);
      final wallet = data.currentChecklist.items.single;
      expect(wallet.name, '財布');
      expect(wallet.categoryId, valuablesId);
      expect(wallet.isChecked, isTrue);
    });
  });
  group('あとから増やしたテンプレート', () {
    /// 版 1 で保存されたデータを再現する。[keep] 以外のテンプレートは削除済みにする。
    AppData savedAtVersion1({required Set<String> keep}) {
      final json = AppData.initial().toJson();
      json['sampleTemplatesVersion'] = 1;
      json['templates'] = (json['templates'] as List)
          .where((template) => keep.contains(template['name']))
          .toList();
      return AppData.fromJson(
        jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
      );
    }

    test('古い版のデータには「スキー」だけを最後に足し、削除済みのものは戻さない', () {
      final data = savedAtVersion1(keep: {'長野スキー', '出張'});

      expect(data.templates.map((template) => template.name), [
        '長野スキー',
        '出張',
        'スキー',
      ]);
      expect(
        data.sampleTemplatesVersion,
        AppData.currentSampleTemplatesVersion,
      );
    });

    test('今の版で「スキー」を削除しても、開き直して戻ることはない', () {
      final data = AppData.initial();
      data.templates.removeWhere((template) => template.name == 'スキー');

      final reloaded = AppData.fromJson(
        jsonDecode(jsonEncode(data.toJson())) as Map<String, dynamic>,
      );
      expect(
        reloaded.templates.map((template) => template.name),
        isNot(contains('スキー')),
      );
    });
  });
}
