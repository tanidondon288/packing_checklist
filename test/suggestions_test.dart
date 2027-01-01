import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/app_store.dart';
import 'package:packing_checklist/data/domestic_template.dart';
import 'package:packing_checklist/data/packing_suggestions.dart';
import 'package:packing_checklist/models/packing_template.dart';
import 'package:packing_checklist/models/trip_review.dart';
import 'package:packing_checklist/screens/checklist_screen.dart';
import 'package:packing_checklist/theme/app_theme.dart';

PackingTemplate domestic(AppStore store) => store.templates.firstWhere(
  (template) => template.name == domesticTemplateName,
);

/// 振り返りを [trips]（古い順）のとおりに記録したあと、「国内旅行」から準備中のリストを作る。
Future<AppStore> preparingStore(
  List<({String name, List<String> unused, List<String> missing})> trips,
) async {
  SharedPreferences.setMockInitialValues({});
  final store = AppStore();
  await store.load();
  List<ReviewItem> items(List<String> names) => [
    for (final name in names)
      ReviewItem(name: name, categoryId: store.defaultCategoryId),
  ];
  for (final trip in trips) {
    store.saveReview(
      store.addChecklistFromTemplate(trip.name, domestic(store)),
      unused: items(trip.unused),
      missing: items(trip.missing),
    );
  }
  store.addChecklistFromTemplate('次の旅行', domestic(store));
  return store;
}

Future<AppStore> sampleStore() => preparingStore([
  (name: '温泉旅行', unused: ['パジャマ', '財布'], missing: ['延長コード', 'サンダル']),
  (name: '北海道旅行', unused: ['折りたたみ傘', 'パジャマ'], missing: ['延長コード', '財布']),
]);

List<String> summaryOf(List<PackingSuggestion> suggestions) => [
  for (final s in suggestions) '${s.name} ${s.count} ${s.latestTripName}',
];

List<String> itemNames(AppStore store) =>
    store.currentChecklist.items.map((item) => item.name).toList();

void main() {
  group('提案のデータ', () {
    test('回数の多い順に、リストにある物は「外す」、ない物は「足す」に出す', () async {
      final store = await sampleStore();
      final suggestions = store.suggestionsOf(store.currentChecklist);
      // 財布は、新しいほうの記録が「足りなかった」なので「外す」に出さない。
      expect(summaryOf(suggestions.toRemove), [
        'パジャマ 2 北海道旅行',
        '折りたたみ傘 1 北海道旅行',
      ]);
      expect(summaryOf(suggestions.toAdd), ['延長コード 2 北海道旅行', 'サンダル 1 温泉旅行']);
      expect(suggestions.length, 4);
    });

    test('最後の記録が「使わなかった」の物は「足す」に出さない', () async {
      final store = await preparingStore([
        (name: '1回目', unused: [], missing: ['延長コード']),
        (name: '2回目', unused: ['延長コード'], missing: []),
      ]);
      expect(store.suggestionsOf(store.currentChecklist).isEmpty, isTrue);
    });

    test('1つの旅行に両方の記録があるときは、外さない', () async {
      final store = await preparingStore([
        (name: '1回目', unused: ['財布'], missing: ['財布']),
      ]);
      expect(store.suggestionsOf(store.currentChecklist).isEmpty, isTrue);
    });

    test('テンプレートを使っていないリストと、振り返り済みのリストには出さない', () async {
      final store = await sampleStore();
      final prepared = store.currentChecklist;
      store.saveReview(prepared, unused: [], missing: []);
      expect(store.suggestionsOf(prepared).isEmpty, isTrue);

      final blank = store.addChecklist('買い物');
      store.addItem('パジャマ', store.defaultCategoryId);
      expect(store.suggestionsOf(blank).isEmpty, isTrue);
    });

    test('反映してもテンプレートは変わらず、元に戻すとほかの変更は残る', () async {
      final store = await sampleStore();
      final original = itemNames(store);
      final suggestions = store.suggestionsOf(store.currentChecklist);
      final undo = store.applySuggestions(
        store.currentChecklist,
        remove: [suggestions.toRemove.first],
        add: [suggestions.toAdd.first],
      );
      expect(itemNames(store), [
        ...original.where((name) => name != 'パジャマ'),
        '延長コード',
      ]);
      expect(domestic(store).items.map((item) => item.name), original);
      expect(store.suggestionsOf(store.currentChecklist).isEmpty, isTrue);

      store.addItem('おみやげ袋', store.defaultCategoryId);
      undo();
      expect(itemNames(store), [...original, 'おみやげ袋']);
      expect(store.suggestionsOf(store.currentChecklist).length, 4);
    });

    test('元に戻す前にカテゴリを削除したら、「未分類」に戻す', () async {
      final store = await sampleStore();
      final category = store.addCategory('寝具');
      final item = store.currentChecklist.items.firstWhere(
        (item) => item.name == 'パジャマ',
      );
      store.changeItemsCategory([item], category.id);
      final undo = store.applySuggestions(
        store.currentChecklist,
        remove: store.suggestionsOf(store.currentChecklist).toRemove,
        add: [],
      );
      store.deleteCategory(category);
      undo();
      expect(item.categoryId, store.defaultCategoryId);
    });

    test('見送ったことは、保存して読み込んでも残る', () async {
      final store = await sampleStore();
      store.setSuggestionsDone(store.currentChecklist, true);
      await pumpEventQueue();
      final reloaded = AppStore();
      await reloaded.load();
      expect(reloaded.currentChecklist.suggestionsDone, isTrue);
      expect(reloaded.checklists.first.suggestionsDone, isFalse);
    });
  });

  group('提案の画面', () {
    Future<AppStore> openChecklist(
      WidgetTester tester, {
      Size size = const Size(400, 2600),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = await sampleStore();
      await tester.pumpWidget(
        MaterialApp(
          theme: appThemeOf(store.designId),
          home: ChecklistScreen(store: store),
        ),
      );
      await tester.pumpAndSettle();
      return store;
    }

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    testWidgets('お知らせから選んで反映し、元に戻せる', (tester) async {
      final store = await openChecklist(tester);
      final original = itemNames(store);
      expect(find.text('振り返りからの提案が4件あります'), findsOneWidget);
      expect(find.text('外す？ 2件・足す？ 2件'), findsOneWidget);

      await tapText(tester, '見てみる');
      expect(find.text('使わなかった 2回\n最近：北海道旅行'), findsOneWidget);
      // 何も選ばずに押しても、反映しない。
      await tapText(tester, 'リストに反映');
      expect(find.text('先に、外す物か足す物を選んでください。'), findsOneWidget);

      await tapText(tester, 'パジャマ');
      await tapText(tester, '延長コード');
      await tapText(tester, 'サンダル');
      await tapText(tester, 'サンダル');
      expect(find.text('外す 1件・足す 1件を選んでいます。'), findsOneWidget);
      await tapText(tester, 'リストに反映');

      expect(find.text('見てみる'), findsNothing);
      expect(find.text('リストに反映しました（外す 1件・足す 1件）'), findsOneWidget);
      expect(itemNames(store), [
        ...original.where((name) => name != 'パジャマ'),
        '延長コード',
      ]);

      await tapText(tester, '元に戻す');
      expect(itemNames(store), original);
      expect(find.text('見てみる'), findsOneWidget);
    });

    testWidgets('見送るとお知らせが消え、元に戻せる', (tester) async {
      await openChecklist(tester);
      await tapText(tester, '今回は見送る');
      expect(find.text('見てみる'), findsNothing);
      await tapText(tester, '元に戻す');
      expect(find.text('見てみる'), findsOneWidget);
    });

    testWidgets('反映せずに戻ると、お知らせは残る', (tester) async {
      await openChecklist(tester);
      await tapText(tester, '見てみる');
      await tapText(tester, 'パジャマ');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('見てみる'), findsOneWidget);
    });

    testWidgets('小さい画面でもはみ出さない', (tester) async {
      await openChecklist(tester, size: const Size(320, 480));
      await tapText(tester, '見てみる');
      expect(tester.takeException(), isNull);
      expect(find.text('リストに反映'), findsOneWidget);
    });
  });
}
