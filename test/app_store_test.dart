import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/app_store.dart';
import 'package:packing_checklist/models/app_data.dart';
import 'package:packing_checklist/models/item_category.dart';

/// 保存データのない状態で読み込みまで済ませたストアを作る。
Future<AppStore> loadedStore() async {
  SharedPreferences.setMockInitialValues({});
  final store = AppStore();
  await store.load();
  return store;
}

ItemCategory categoryNamed(AppStore store, String name) =>
    store.categories.firstWhere((category) => category.name == name);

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
      final templateClothes = store.templates.single.items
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
        store.templates.single.items.where(
          (item) => item.categoryId == clothes.id,
        ),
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

  group('一括操作', () {
    test('すべてにチェックを付けられる', () async {
      final store = await loadedStore();
      store.addItem('財布', store.defaultCategoryId);
      store.addItem('現金', store.defaultCategoryId);

      store.checkAll();

      expect(
        store.currentChecklist.items.every((item) => item.isChecked),
        isTrue,
      );
    });

    test('全削除は表示中のリストだけを空にし、ほかのリストとテンプレートは残す', () async {
      final store = await loadedStore();
      final first = store.currentChecklist;
      store.addItem('財布', store.defaultCategoryId);
      final trip = store.addChecklist('出張');
      store.addItem('名刺', store.defaultCategoryId);
      final templateCount = store.templates.single.items.length;

      store.deleteAllItems();

      expect(trip.items, isEmpty);
      expect(store.checklists, [first, trip]);
      expect(first.items.map((item) => item.name), ['財布']);
      expect(store.templates.single.items, hasLength(templateCount));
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

    test('テンプレートを並び替えられる', () async {
      final store = await loadedStore();
      final domestic = store.templates.single;
      final overseas = store.addTemplate('海外旅行');

      store.reorderTemplates(1, 0);

      expect(store.templates, [overseas, domestic]);
    });

    test('持ち物を削除して元に戻せる', () async {
      final store = await loadedStore();
      final template = store.templates.single;
      final first = template.items.first;

      final index = store.deleteTemplateItem(template, first);
      expect(template.items, isNot(contains(first)));

      store.restoreTemplateItem(template, first, index);
      expect(template.items.first, same(first));
    });
  });
}
