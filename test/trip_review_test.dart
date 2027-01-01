import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/app_store.dart';
import 'package:packing_checklist/data/domestic_template.dart';
import 'package:packing_checklist/models/app_data.dart';
import 'package:packing_checklist/models/packing_template.dart';
import 'package:packing_checklist/models/trip_review.dart';
import 'package:packing_checklist/screens/checklist_screen.dart';
import 'package:packing_checklist/theme/app_theme.dart';

/// 「国内旅行」から作ったチェックリストを表示中の、読み込み済みのストアを作る。
Future<AppStore> tripStore() async {
  SharedPreferences.setMockInitialValues({});
  final store = AppStore();
  await store.load();
  store.addChecklistFromTemplate('北海道旅行', domestic(store));
  return store;
}

PackingTemplate domestic(AppStore store) => store.templates.firstWhere(
  (template) => template.name == domesticTemplateName,
);

List<String> namesOf(PackingTemplate template) =>
    template.items.map((item) => item.name).toList();

void main() {
  group('振り返りのデータ', () {
    ReviewItem item(AppStore store, String name, {String? categoryId}) =>
        ReviewItem(
          name: name,
          categoryId: categoryId ?? store.defaultCategoryId,
        );

    TripReview save(AppStore store) => store.saveReview(
      store.currentChecklist,
      unused: [item(store, 'パジャマ'), item(store, '水着')],
      missing: [item(store, '延長コード'), item(store, '財布')],
    );

    test('1つのチェックリストに1件だけ作り、2回目は置き換える', () async {
      final store = await tripStore();
      final review = save(store);
      final again = store.saveReview(
        store.currentChecklist,
        unused: [],
        missing: [],
      );
      expect(again, same(review));
      expect(store.reviews, [review]);
      expect(review.unused, isEmpty);
    });

    test('保存して読み込んでも残り、古い保存データでは空になる', () async {
      final store = await tripStore();
      save(store);
      await pumpEventQueue();
      final reloaded = AppStore();
      await reloaded.load();
      final review = reloaded.reviews.single;
      expect(review.name, '北海道旅行');
      expect(review.unused.map((item) => item.name), ['パジャマ', '水着']);
      expect(review.missing.map((item) => item.name), ['延長コード', '財布']);

      final old =
          jsonDecode(jsonEncode(AppData.initial().toJson()))
              as Map<String, dynamic>;
      old.remove('reviews');
      expect(AppData.fromJson(old).reviews, isEmpty);
    });

    test('チェックリストの名前の変更に合わせ、削除しても記録は残る', () async {
      final store = await tripStore();
      final review = save(store);
      store.renameChecklist(store.currentChecklist, '札幌旅行');
      expect(review.name, '札幌旅行');

      store.deleteChecklist(store.currentChecklist);
      expect(store.reviews, [review]);
      expect(store.suggestedTemplateFor(review), isNull);
    });

    test('カテゴリを削除すると、記録した物も「未分類」に移る', () async {
      final store = await tripStore();
      final category = store.addCategory('釣り');
      final review = store.saveReview(
        store.currentChecklist,
        unused: [],
        missing: [item(store, '釣り竿', categoryId: category.id)],
      );
      store.deleteCategory(category);
      expect(review.missing.single.categoryId, store.defaultCategoryId);
    });

    test('持ち物が最もよく重なるテンプレートを勧める', () async {
      final store = await tripStore();
      expect(store.suggestedTemplateFor(save(store)), same(domestic(store)));
    });

    test('選んだ物だけをテンプレートに反映し、元に戻せる', () async {
      final store = await tripStore();
      final template = domestic(store);
      final original = namesOf(template);
      final review = save(store);

      final toAdd = store.itemsToAdd(review, template);
      final toRemove = store.itemsToRemove(review, template);
      expect(toAdd.map((item) => item.name), ['延長コード']);
      expect(toRemove.map((item) => item.name), ['パジャマ']);

      final before = store.applyToTemplate(
        template,
        add: toAdd,
        remove: toRemove,
      );
      expect(namesOf(template), [
        ...original.where((name) => name != 'パジャマ'),
        '延長コード',
      ]);
      // チェックリストの持ち物は変わらない。
      expect(store.currentChecklist.items.map((i) => i.name), original);

      store.restoreTemplateContents(template, before);
      expect(namesOf(template), original);
    });
  });

  group('振り返りの画面', () {
    Future<AppStore> openReview(WidgetTester tester) async {
      // 縦に長い画面にして、すべての行を一度に表示する。
      tester.view.physicalSize = const Size(400, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = await tripStore();
      for (final item in store.currentChecklist.items) {
        item.isChecked = item.name == 'パジャマ' || item.name == '折りたたみ傘';
      }
      await tester.pumpWidget(
        MaterialApp(
          theme: appThemeOf(store.designId),
          home: ChecklistScreen(store: store),
        ),
      );
      await tester.tap(find.byTooltip('その他の操作'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('旅行を振り返る'));
      await tester.pumpAndSettle();
      return store;
    }

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    testWidgets('入力して保存し、選んだ物だけを反映して、元に戻せる', (tester) async {
      final store = await openReview(tester);
      final original = namesOf(domestic(store));
      // チェックの有無が分かる（付けたのはパジャマと折りたたみ傘の2つ）。
      expect(find.byIcon(Icons.check), findsNWidgets(2));
      expect(
        find.text('チェックなし'),
        findsNWidgets(store.currentChecklist.items.length - 2),
      );
      // チェックしていない物も選べる。
      expect(find.text('財布'), findsOneWidget);
      await tapText(tester, '財布');

      await tapText(tester, 'パジャマ');
      await tapText(tester, '折りたたみ傘');
      await tester.enterText(find.byType(TextField), '延長コード');
      await tapText(tester, '追加');
      // 「追加」を押さずに残した物も保存する。
      await tester.enterText(find.byType(TextField), 'サンダル');
      await tapText(tester, '振り返りを保存');

      final review = store.reviews.single;
      expect(review.unused.map((item) => item.name), ['財布', 'パジャマ', '折りたたみ傘']);
      expect(review.missing.map((item) => item.name), ['延長コード', 'サンダル']);

      // 追加は最初から選んであり、削除は選んでいない。
      expect(find.text('テンプレートに反映'), findsOneWidget);
      expect(find.text(domesticTemplateName), findsOneWidget);
      CheckboxListTile tile(String name) => tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, name),
      );
      expect(tile('延長コード').value, isTrue);
      expect(tile('パジャマ').value, isFalse);

      await tapText(tester, 'サンダル');
      await tapText(tester, 'パジャマ');
      await tapText(tester, '反映する');
      expect(namesOf(domestic(store)), [
        ...original.where((name) => name != 'パジャマ'),
        '延長コード',
      ]);

      await tapText(tester, '元に戻す');
      expect(namesOf(domestic(store)), original);
    });

    testWidgets('空欄と同じ名前は追加できない', (tester) async {
      await openReview(tester);
      await tapText(tester, '追加');
      expect(find.text('名前を入力してください'), findsOneWidget);
      for (var i = 0; i < 2; i++) {
        await tester.enterText(find.byType(TextField), 'サンダル');
        await tapText(tester, '追加');
      }
      expect(find.text('同じ物がすでにあります'), findsOneWidget);
    });

    testWidgets('保存せずに戻ろうとすると確認する', (tester) async {
      final store = await openReview(tester);
      await tapText(tester, 'パジャマ');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapText(tester, '保存せずに戻る');
      expect(find.text('旅行の振り返り'), findsNothing);
      expect(store.reviews, isEmpty);
    });

    testWidgets('記録の一覧から直せて、削除できる', (tester) async {
      final store = await openReview(tester);
      await tapText(tester, 'パジャマ');
      await tapText(tester, '振り返りを保存');
      await tapText(tester, 'あとで');

      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tapText(tester, '振り返りの記録');
      await tapText(tester, 'パジャマ');
      // 保存した内容が選ばれた状態で開くので、もう一度押すと外れる。
      await tapText(tester, 'パジャマ');
      await tapText(tester, '振り返りを保存');
      expect(store.reviews.single.unused, isEmpty);

      await tester.tap(find.byTooltip('記録のメニュー'));
      await tester.pumpAndSettle();
      await tapText(tester, '削除');
      await tapText(tester, '削除する');
      expect(store.reviews, isEmpty);
    });
  });
}
