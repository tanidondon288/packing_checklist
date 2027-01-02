import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/app_store.dart';
import 'package:packing_checklist/data/domestic_template.dart';
import 'package:packing_checklist/models/app_data.dart';
import 'package:packing_checklist/models/item_category.dart';
import 'package:packing_checklist/models/packing_template.dart';
import 'package:packing_checklist/theme/app_theme.dart';
import 'package:packing_checklist/theme/category_colors.dart';

/// 保存データのない状態で読み込みまで済ませたストアを作る。
Future<AppStore> loadedStore() async {
  SharedPreferences.setMockInitialValues({});
  final store = AppStore();
  await store.load();
  return store;
}

ItemCategory categoryNamed(AppStore store, String name) =>
    store.categories.firstWhere((category) => category.name == name);

/// 「国内旅行」テンプレート。
PackingTemplate domestic(AppStore store) => store.templates.firstWhere(
  (template) => template.name == domesticTemplateName,
);

List<String> itemNames(AppStore store) =>
    store.currentChecklist.items.map((item) => item.name).toList();

void main() {
  group('チェックリスト', () {
    test('作ると、そのリストに切り替わる', () async {
      final store = await loadedStore();
      store.addItem('財布', store.defaultCategoryId);

      final trip = store.addChecklist('北海道旅行');

      expect(store.checklists, hasLength(2));
      expect(store.currentChecklist, same(trip));
      expect(store.currentChecklist.items, isEmpty);
    });

    test('切り替えると、そのリストの持ち物を表示する', () async {
      final store = await loadedStore();
      final first = store.currentChecklist;
      store.addItem('財布', store.defaultCategoryId);
      store.addChecklist('出張');

      store.selectChecklist(first);

      expect(itemNames(store), ['財布']);
    });

    test('表示中のリストを削除すると先頭のリストに切り替わり、最後の1つは削除できない', () async {
      final store = await loadedStore();
      final first = store.currentChecklist;
      final trip = store.addChecklist('北海道旅行');

      store.deleteChecklist(trip);
      expect(store.checklists, [first]);
      expect(store.currentChecklist, same(first));

      expect(store.canDeleteChecklist, isFalse);
      store.deleteChecklist(first);
      expect(store.checklists, [first]);
    });

    test('削除を元に戻すと、別のリストに切り替えていても元のリストに戻る', () async {
      final store = await loadedStore();
      final first = store.currentChecklist;
      store.addItem('財布', store.defaultCategoryId);
      final wallet = first.items.single;
      final index = store.deleteItem(wallet);
      store.addChecklist('出張');

      store.restoreItem(wallet, index, checklist: first);

      expect(first.items, [wallet]);
      expect(store.currentChecklist.items, isEmpty);
    });
  });

  group('カテゴリ', () {
    test('追加したカテゴリは「未分類」の手前に入る', () async {
      final store = await loadedStore();

      store.addCategory('書類');

      final names = store.categories.map((category) => category.name).toList();
      expect(names.sublist(names.length - 2), ['書類', uncategorizedName]);
    });

    test('選んだ色を保存し、選んでいないカテゴリは並び順で色が決まる', () async {
      final store = await loadedStore();
      final clothes = categoryNamed(store, '衣類');
      String colorOf(ItemCategory category) => categoryColorKeyOf(
        category,
        categories: store.categories,
        defaultCategoryId: store.defaultCategoryId,
      );

      // 初期状態では、2番目のカテゴリ（衣類）は自動で2番目の色、未分類はグレー。
      expect(colorOf(clothes), 'blue');
      expect(colorOf(categoryNamed(store, uncategorizedName)), 'gray');

      store.setCategoryColor(clothes, 'red');
      final restored = ItemCategory.fromJson(clothes.toJson());

      expect(colorOf(clothes), 'red');
      expect(restored.colorKey, 'red');
    });

    test('新しいカテゴリには、まだ使われていない色を勧める', () async {
      final store = await loadedStore();

      // 国内旅行のカテゴリ4つだけにすると、自動で最初の4色を使うので、5番目の色になる。
      store.deleteCategories([
        for (final category in List.of(store.categories))
          if (!domesticTemplateItems.containsKey(category.name)) category,
      ]);
      final suggested = suggestedColorKey(
        categories: store.categories,
        defaultCategoryId: store.defaultCategoryId,
      );

      expect(suggested, 'amber');
    });

    test('自動の色を使い切ったら、残りの色からまだ使われていない色を勧める', () async {
      final store = await loadedStore();
      String suggested() => suggestedColorKey(
        categories: store.categories,
        defaultCategoryId: store.defaultCategoryId,
      );

      // グレー以外の色がすべて使われるまで、勧められた色で追加し続ける。
      for (var i = 0; i < categoryColorTable.length; i++) {
        store.addCategory('追加$i', colorKey: suggested());
      }
      final used = {
        for (final category in store.categories)
          categoryColorKeyOf(
            category,
            categories: store.categories,
            defaultCategoryId: store.defaultCategoryId,
          ),
      };

      expect(used, categoryColorTable.keys.toSet());
    });

    test('カテゴリの色は9系統に8色ずつで、以前のキーも今の色に置き換わる', () {
      expect(categoryColorTable, hasLength(72));
      for (final group in CategoryColorGroup.values) {
        expect(
          categoryColorTable.values.where((value) => value.group == group),
          hasLength(8),
          reason: group.label,
        );
      }

      // 以前の25色で使っていたキー。保存データに残っていても色が決まる。
      const oldKeys = [
        ...['red', 'coral', 'amber', 'yellow', 'brown'],
        ...['green', 'teal', 'cyan', 'blue', 'navy'],
        ...['purple', 'violet', 'pink', 'gray', 'black'],
        ...['deepRed', 'deepOrange', 'deepYellow', 'deepLime'],
        ...['deepGreen', 'deepTeal', 'deepBlue', 'deepIndigo'],
        ...['deepPurple', 'deepPink'],
      ];
      expect(oldKeys, hasLength(25));
      for (final key in oldKeys) {
        expect(currentCategoryColorKey(key), isNotNull, reason: key);
      }
      expect(currentCategoryColorKey('deepBlue'), 'cyan');
      // 整理してなくした色も、近い色に置き換わる。
      for (final key in [
        ...['fuchsia', 'skyBlue', 'lime', 'olive', 'mint', 'aqua'],
        ...['turquoise', 'dustyTeal', 'darkTeal', 'brightGreen'],
        ...['orange', 'royalBlue'],
      ]) {
        expect(currentCategoryColorKey(key), isNotNull, reason: key);
      }
      expect(currentCategoryColorKey('unknown'), isNull);
      expect(currentCategoryColorKey(null), isNull);
    });

    test('丸の線の有無を保存し、保存していない古いデータでは線を付ける', () async {
      final store = await loadedStore();
      final clothes = categoryNamed(store, '衣類');
      expect(clothes.hasOutline, isTrue);

      store.setCategoryOutline(clothes, false);
      expect(ItemCategory.fromJson(clothes.toJson()).hasOutline, isFalse);
      // 線を変えても、自動で決まる色は固定しない。
      expect(clothes.colorKey, isNull);

      final oldJson = clothes.toJson()..remove('outline');
      expect(ItemCategory.fromJson(oldJson).hasOutline, isTrue);
    });

    test('同じ名前は使用済みと判定し、自分自身の名前は除く', () async {
      final store = await loadedStore();
      final clothes = categoryNamed(store, '衣類');

      expect(store.isCategoryNameTaken('衣類'), isTrue);
      expect(store.isCategoryNameTaken('衣類', except: clothes), isFalse);
      expect(store.isCategoryNameTaken('書類'), isFalse);
    });

    test('削除すると、チェックリストとテンプレートの持ち物は「未分類」に移る', () async {
      final store = await loadedStore();
      final clothes = categoryNamed(store, '衣類');
      store.addItem('着替え', clothes.id);
      final templateClothes = store.templates
          .expand((template) => template.items)
          .where((item) => item.categoryId == clothes.id)
          .length;

      expect(store.countItemsInCategory(clothes), 1 + templateClothes);
      store.deleteCategory(clothes);

      expect(store.categories, isNot(contains(clothes)));
      expect(
        store.currentChecklist.items.single.categoryId,
        store.defaultCategoryId,
      );
      expect(
        store.templates
            .expand((template) => template.items)
            .where((item) => item.categoryId == clothes.id),
        isEmpty,
      );
    });

    test('「未分類」は削除できない', () async {
      final store = await loadedStore();
      final uncategorized = categoryNamed(store, uncategorizedName);

      expect(store.canDeleteCategory(uncategorized), isFalse);
      store.deleteCategory(uncategorized);

      expect(store.categories, contains(uncategorized));
    });

    test('並び替えられる', () async {
      final store = await loadedStore();
      final before = store.categories.map((category) => category.name).toList();

      // 先頭（貴重品）を2番目の後ろへ。
      store.reorderCategories(0, 2);

      final after = store.categories.map((category) => category.name).toList();
      expect(after, [before[1], before[0], ...before.sublist(2)]);
    });
  });

  group('持ち物の移動', () {
    test('同じカテゴリの中で、指定した持ち物の前へ動かせる', () async {
      final store = await loadedStore();
      final valuables = categoryNamed(store, '貴重品').id;
      final clothes = categoryNamed(store, '衣類').id;
      store.addItem('財布', valuables);
      store.addItem('着替え', clothes);
      store.addItem('現金', valuables);
      final items = store.currentChecklist.items;

      // 現金を財布の上へ。
      store.moveItem(items[2], valuables, before: items[0]);

      expect(itemNames(store), ['現金', '財布', '着替え']);
    });

    test('別のカテゴリへ動かすと、カテゴリも変わる', () async {
      final store = await loadedStore();
      final valuables = categoryNamed(store, '貴重品').id;
      final clothes = categoryNamed(store, '衣類').id;
      store.addItem('現金', valuables);
      store.addItem('着替え', clothes);
      store.addItem('下着', clothes);
      final [cash, change, underwear] = List.of(store.currentChecklist.items);

      // 現金を衣類の2番目（着替えの後ろ、下着の前）へ。
      store.moveItem(cash, clothes, after: change, before: underwear);

      expect(cash.categoryId, clothes);
      expect(itemNames(store), ['着替え', '現金', '下着']);
    });

    test('前後の持ち物がなければ（移動先に表示中の持ち物がなければ）最後に入れる', () async {
      final store = await loadedStore();
      final valuables = categoryNamed(store, '貴重品').id;
      final clothes = categoryNamed(store, '衣類').id;
      store.addItem('現金', valuables);
      store.addItem('財布', valuables);

      store.moveItem(store.currentChecklist.items.first, clothes);

      expect(itemNames(store), ['財布', '現金']);
      expect(store.currentChecklist.items.last.categoryId, clothes);
    });
  });

  group('テンプレート', () {
    test('作成、名前変更、持ち物の追加と並び替え、削除ができる', () async {
      final store = await loadedStore();
      final misc = store.defaultCategoryId;

      final template = store.addTemplate('海外旅行');
      store.renameTemplate(template, '海外出張');
      store.addTemplateItem(template, 'パスポート', misc);
      store.addTemplateItem(template, '変換プラグ', misc);
      store.moveTemplateItem(
        template,
        template.items[1],
        misc,
        before: template.items[0],
      );

      expect(template.name, '海外出張');
      expect(template.items.map((item) => item.name), ['変換プラグ', 'パスポート']);

      store.deleteTemplate(template);
      expect(store.templates, isNot(contains(template)));
    });

    test('初めてテンプレートを使うときは「日付 テンプレート名」を勧め、指定した名前に変える', () async {
      SharedPreferences.setMockInitialValues({});
      final store = AppStore(clock: () => DateTime(2026, 1, 5));
      await store.load();
      store.addItem('自分で足したもの', store.defaultCategoryId);
      final ski = store.templates.firstWhere((t) => t.name == '長野スキー');

      expect(store.suggestedChecklistName(ski), '2026/01/05 長野スキー');
      store.addTemplateItems(
        ski,
        store.newItemsFromTemplate(ski),
        checklistName: '家族でスキー',
      );

      expect(store.currentChecklist.name, '家族でスキー');
    });

    test('テンプレートから追加済みの持ち物があれば、名前を勧めず、リスト名も変えない', () async {
      final store = await loadedStore();
      store.addTemplateItems(
        domestic(store),
        domestic(store).items.take(2).toList(),
        checklistName: '冬の旅行',
      );

      final ski = store.templates.firstWhere((t) => t.name == '長野スキー');
      expect(store.suggestedChecklistName(ski), isNull);
      store.addTemplateItems(ski, store.newItemsFromTemplate(ski));

      expect(store.currentChecklist.name, '冬の旅行');
    });

    test('チェックリストの並び順を変えて保存でき、表示中のリストは変わらない', () async {
      final store = await loadedStore();
      final first = store.currentChecklist;
      final second = store.addChecklist('2番目');
      final third = store.addChecklist('3番目');
      store.reorderChecklists(2, 0);
      expect(store.checklists, [third, first, second]);
      expect(store.currentChecklist, third);

      await pumpEventQueue();
      final reloaded = AppStore();
      await reloaded.load();
      expect(reloaded.checklists.map((c) => c.id), [
        third.id,
        first.id,
        second.id,
      ]);
      expect(reloaded.currentChecklist.id, third.id);
    });

    test('テンプレートから作ったチェックリストは、保存後も持ち物が残る', () async {
      final store = await loadedStore();
      final original = store.currentChecklist;
      final template = domestic(store);

      final trip = store.addChecklistFromTemplate('冬の旅行', template);
      trip.items.first.name = '変えた名前';

      expect(store.currentChecklist, trip);
      expect(original.items, isEmpty);
      expect(trip.items.length, template.items.length);
      expect(trip.items.every((item) => item.fromTemplate), isTrue);
      // チェックリスト側を変えても、テンプレートは変わらない。
      expect(template.items.first.name, isNot('変えた名前'));

      store.setChecked(trip.items.first, true);
      await pumpEventQueue();
      final reloaded = AppStore();
      await reloaded.load();
      expect(reloaded.currentChecklist.name, '冬の旅行');
      expect(reloaded.currentChecklist.items.length, template.items.length);
    });

    test('チェックリストから、名前とカテゴリだけを写したテンプレートを作る', () async {
      final store = await loadedStore();
      final valuables = categoryNamed(store, '貴重品').id;
      store.addItem('財布', valuables);
      store.addItem('メモ', store.defaultCategoryId);
      store.setChecked(store.currentChecklist.items.first, true);

      expect(store.isTemplateNameTaken('週末'), isFalse);
      final template = store.addTemplateFromChecklist('週末');

      expect(store.templates.last, template);
      expect(store.isTemplateNameTaken('週末'), isTrue);
      expect(template.items.map((item) => item.name), ['財布', 'メモ']);
      expect(template.items.first.categoryId, valuables);
      // あとからチェックリストを変えても、テンプレートは変わらない。
      store.renameItem(store.currentChecklist.items.first, '長財布');
      expect(template.items.first.name, '財布');
    });

    test('テンプレートを並び替えられる', () async {
      final store = await loadedStore();
      final original = List.of(store.templates);
      final added = store.addTemplate('温泉旅行');

      // 最後に作ったテンプレートを先頭へ。
      store.reorderTemplates(original.length, 0);

      expect(store.templates, [added, ...original]);
    });

    test('持ち物を削除して元に戻せる', () async {
      final store = await loadedStore();
      final template = domestic(store);
      final first = template.items.first;

      final index = store.deleteTemplateItem(template, first);
      expect(template.items, isNot(contains(first)));

      store.restoreTemplateItem(template, first, index);
      expect(template.items.first, same(first));
    });
  });
}
