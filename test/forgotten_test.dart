import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/app_store.dart';
import 'package:packing_checklist/data/domestic_template.dart';
import 'package:packing_checklist/data/forgotten_ranking.dart';
import 'package:packing_checklist/models/checklist.dart';
import 'package:packing_checklist/models/trip_review.dart';
import 'package:packing_checklist/screens/checklist_screen.dart';
import 'package:packing_checklist/theme/app_theme.dart';

List<ReviewItem> reviewItems(List<String> names) => [
  for (final name in names) ReviewItem(name: name, categoryId: 'c'),
];

TripReview trip(
  String name, {
  List<String> unused = const [],
  List<String> missing = const [],
  List<String> unchecked = const [],
}) => TripReview(
  checklistId: name,
  name: name,
  unused: reviewItems(unused),
  missing: reviewItems(missing),
  uncheckedNames: unchecked,
);

Future<AppStore> emptyStore() async {
  SharedPreferences.setMockInitialValues({});
  final store = AppStore();
  await store.load();
  return store;
}

Checklist addTrip(AppStore store, String name) =>
    store.addChecklistFromTemplate(
      name,
      store.templates.firstWhere((t) => t.name == domesticTemplateName),
    );

/// [unchecked] 以外をチェックしたリストを作り、振り返りを保存する。
void saveTrip(
  AppStore store,
  String name, {
  List<String> unchecked = const [],
  List<String> missing = const [],
}) {
  final checklist = addTrip(store, name);
  for (final item in checklist.items) {
    item.isChecked = !unchecked.contains(item.name);
  }
  store.saveReview(
    checklist,
    unused: [],
    missing: [
      for (final name in missing)
        ReviewItem(name: name, categoryId: store.defaultCategoryId),
    ],
  );
}

Future<AppStore> sampleStore() async {
  final store = await emptyStore();
  saveTrip(store, '温泉旅行', unchecked: ['財布', 'パジャマ'], missing: ['延長コード']);
  saveTrip(store, '北海道旅行', unchecked: ['財布'], missing: ['延長コード']);
  addTrip(store, '次の旅行');
  return store;
}

void main() {
  group('忘れやすい物の数え方', () {
    test('回数の多い順に並べ、同じ回数は同じ順位にする', () {
      final items = forgottenItemsOf([
        trip('3回目', missing: ['延長コード'], unchecked: ['傘']),
        trip('2回目', unchecked: ['延長コード', '傘', '薬']),
        trip('1回目', missing: ['延長コード', '薬', 'サンダル']),
      ]);
      expect(
        [
          for (final item in items)
            '${item.rank} ${item.name} '
                '${item.missingCount}+${item.uncheckedCount}',
        ],
        ['1 延長コード 2+1', '2 薬 1+1', '2 傘 0+2', '4 サンダル 1+0'],
      );
      expect(items.first.trips.map((trip) => trip.tripName), [
        '3回目',
        '2回目',
        '1回目',
      ]);
    });

    test('使わなかった物は数えず、1つの旅行では1回だけ数える', () {
      final items = forgottenItemsOf([
        trip('旅行', unused: ['水着'], missing: ['薬'], unchecked: ['水着', '薬', '薬']),
      ]);
      expect(items.single.name, '薬');
      expect(items.single.count, 1);
      expect(items.single.missingCount, 1);
    });

    test('振り返りの保存で、チェックのない物を残す', () async {
      final store = await emptyStore();
      saveTrip(store, '旅行', unchecked: ['財布', 'パジャマ']);
      expect(store.reviews.single.uncheckedNames, ['財布', 'パジャマ']);

      await pumpEventQueue();
      final reloaded = AppStore();
      await reloaded.load();
      expect(reloaded.reviews.single.uncheckedNames, ['財布', 'パジャマ']);

      // 古い保存データでは空になる。
      final old = store.reviews.single.toJson()..remove('uncheckedNames');
      expect(TripReview.fromJson(old).uncheckedNames, isEmpty);
    });

    test('チェックが1つもないリストでは数えず、前の記録も消さない', () async {
      final store = await emptyStore();
      final blank = addTrip(store, 'チェックなし');
      final review = store.saveReview(blank, unused: [], missing: []);
      expect(review.uncheckedNames, isEmpty);

      saveTrip(store, '旅行', unchecked: ['財布']);
      store.uncheckAll();
      store.saveReview(store.currentChecklist, unused: [], missing: []);
      expect(store.reviews.first.uncheckedNames, ['財布']);
    });

    test('印は、準備中のリストで2回以上忘れた物だけに付ける', () async {
      final store = await sampleStore();
      expect(store.forgettableNamesFor(store.currentChecklist), {
        '延長コード',
        '財布',
      });
      // 振り返り済みのリストと、テンプレートを使っていないリストには付けない。
      final reviewed = store.checklists.firstWhere((c) => c.name == '温泉旅行');
      expect(store.forgettableNamesFor(reviewed), isEmpty);
      expect(store.forgettableNamesFor(store.addChecklist('買い物')), isEmpty);
    });
  });

  group('忘れやすい物の画面', () {
    Future<void> open(WidgetTester tester, AppStore store) async {
      tester.view.physicalSize = const Size(400, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: appThemeOf(store.designId),
          home: ChecklistScreen(store: store),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> openRanking(WidgetTester tester) async {
      tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
      await tester.pumpAndSettle();
      await tester.tap(find.text('忘れやすい物'));
      await tester.pumpAndSettle();
    }

    testWidgets('メニューから開き、行を押すと旅行が出る', (tester) async {
      await open(tester, await sampleStore());
      await openRanking(tester);
      expect(find.text('振り返った旅行 2回分から数えています。'), findsOneWidget);
      expect(find.text('足りなかった 2回'), findsOneWidget);
      expect(find.text('北海道旅行：足りなかった'), findsNothing);

      await tester.tap(find.text('延長コード'));
      await tester.pumpAndSettle();
      expect(find.text('北海道旅行：足りなかった'), findsOneWidget);
      expect(find.text('温泉旅行：足りなかった'), findsOneWidget);

      await tester.tap(find.text('延長コード'));
      await tester.pumpAndSettle();
      expect(find.text('北海道旅行：足りなかった'), findsNothing);
    });

    testWidgets('記録がないときは、記録のしかたを案内する', (tester) async {
      await open(tester, await emptyStore());
      await openRanking(tester);
      expect(find.textContaining('忘れた物の記録はまだありません'), findsOneWidget);
    });

    testWidgets('印は、チェックすると消える', (tester) async {
      final store = await sampleStore();
      await open(tester, store);
      // 延長コードはリストにないので、印が付くのは財布だけ。
      expect(find.text('忘れやすい'), findsOneWidget);
      store.setChecked(
        store.currentChecklist.items.firstWhere((item) => item.name == '財布'),
        true,
      );
      await tester.pumpAndSettle();
      expect(find.text('忘れやすい'), findsNothing);
    });
  });
}
