import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/app_store.dart';
import 'package:packing_checklist/models/checklist.dart';
import 'package:packing_checklist/models/todo_item.dart';
import 'package:packing_checklist/models/weekdays.dart';
import 'package:packing_checklist/screens/checklist_screen.dart';
import 'package:packing_checklist/theme/app_theme.dart';

/// テストの中の「今」。2027年1月5日は火曜日。
late DateTime now;

Future<AppStore> openStore() async {
  final store = AppStore(clock: () => now);
  await store.load();
  return store;
}

/// 「走る（火・木）、薬を飲む（毎日）、掃除（土日）」の TODO のリストを作る。
Future<AppStore> dailyStore({bool resetsDaily = true}) async {
  SharedPreferences.setMockInitialValues({});
  final store = await openStore();
  final list = store.addChecklist(
    '毎日のTODO',
    kind: ChecklistKind.todo,
    resetsDaily: resetsDaily,
  );
  store
    ..addTodo(list, name: '走る', startMinute: 390, weekdays: {2, 4})
    ..addTodo(list, name: '薬を飲む', startMinute: 480, durationMinutes: 5)
    ..addTodo(list, name: '掃除', durationMinutes: 60, weekdays: {6, 7});
  return store;
}

void main() {
  setUp(() => now = DateTime(2027, 1, 5, 9));

  group('曜日', () {
    test('読みやすい形にする', () {
      expect(weekdaysLabel(everyDay), '毎日');
      expect(weekdaysLabel({5, 4, 3, 2, 1}), '平日');
      expect(weekdaysLabel({7, 6}), '土日');
      expect(weekdaysLabel({4, 2}), '火・木');
    });

    test('保存しても残り、古いデータや壊れた値は毎日にする', () async {
      final store = await dailyStore();
      final run = store.currentChecklist.todos.first;
      expect(TodoItem.fromJson(run.toJson()).weekdays, {2, 4});
      expect(run.copy().weekdays, {2, 4});

      final everyday = store.currentChecklist.todos[1].toJson();
      expect(everyday.containsKey('weekdays'), isFalse);
      expect(TodoItem.fromJson(everyday).isEveryDay, isTrue);
      expect(
        TodoItem.fromJson({
          ...everyday,
          'weekdays': [0, 9],
        }).isEveryDay,
        isTrue,
      );
    });
  });

  group('日付が変わったとき', () {
    void checkAll(AppStore store) {
      for (final todo in store.currentChecklist.todos) {
        store.setTodoDone(todo, true);
      }
    }

    int doneCount(AppStore store) =>
        store.currentChecklist.todos.where((todo) => todo.isDone).length;

    test('開き直すと、自動で外すリストだけチェックが外れる', () async {
      final store = await dailyStore();
      checkAll(store);
      final trip = store.addChecklist('旅行');
      store.addItem('財布', store.defaultCategoryId);
      store.setChecked(trip.items.single, true);
      final work = store.addChecklist('通勤', resetsDaily: true);
      store.addItem('社員証', store.defaultCategoryId);
      store.setChecked(work.items.single, true);
      await pumpEventQueue();

      // 同じ日に開き直しても、外さない。
      now = DateTime(2027, 1, 5, 23, 59);
      var reloaded = await openStore();
      expect(reloaded.checklists.last.items.single.isChecked, isTrue);

      now = DateTime(2027, 1, 6, 0, 1);
      reloaded = await openStore();
      Checklist named(String name) =>
          reloaded.checklists.firstWhere((list) => list.name == name);
      expect(named('毎日のTODO').todos.any((todo) => todo.isDone), isFalse);
      expect(named('通勤').items.single.isChecked, isFalse);
      expect(named('旅行').items.single.isChecked, isTrue);

      // 外したことも保存され、同じ日の次の起動では外さない。
      reloaded.setChecked(named('通勤').items.single, true);
      await pumpEventQueue();
      reloaded = await openStore();
      expect(named('通勤').items.single.isChecked, isTrue);
    });

    test('開いたままでも外れ、画面に知らせる', () async {
      final store = await dailyStore();
      checkAll(store);
      var notified = 0;
      store.addListener(() => notified++);
      store.checkDate();
      expect((doneCount(store), notified), (3, 0));
      now = DateTime(2027, 1, 6);
      store.checkDate();
      expect((doneCount(store), notified), (0, 1));
    });

    test('時差で日付が戻っても外さず、次に進んだ日に外す', () async {
      final store = await dailyStore();
      checkAll(store);
      now = DateTime(2027, 1, 4, 20);
      store.checkDate();
      expect(doneCount(store), 3);
      now = DateTime(2027, 1, 5, 7);
      store.checkDate();
      expect(doneCount(store), 0);
    });

    test('設定を変えた日のチェックは残り、次の日から働く', () async {
      final store = await dailyStore(resetsDaily: false);
      checkAll(store);
      now = DateTime(2027, 1, 6);
      store.checkDate();
      expect(doneCount(store), 3);

      store.setResetsDaily(store.currentChecklist, true);
      expect(doneCount(store), 3);
      now = DateTime(2027, 1, 7);
      store.checkDate();
      expect(doneCount(store), 0);

      checkAll(store);
      store.setResetsDaily(store.currentChecklist, false);
      now = DateTime(2027, 1, 8);
      store.checkDate();
      expect(doneCount(store), 3);
    });
  });

  group('画面', () {
    Future<void> show(
      WidgetTester tester,
      AppStore store, {
      Size size = const Size(375, 812),
    }) async {
      tester.view.physicalSize = size;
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

    Future<void> tapAt(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder day(int weekday) => find.byKey(ValueKey('weekday-$weekday'));

    testWidgets('今日の曜日のものだけを出し、ほかの曜日とすべての曜日に切り替えられる', (tester) async {
      await show(tester, await dailyStore());
      expect(find.text('今日'), findsOneWidget);
      expect(find.text('走る'), findsOneWidget);
      expect(find.text('火・木'), findsOneWidget);
      expect(find.text('掃除'), findsNothing);
      expect(find.text('0 / 2 件 完了　残り 約5分'), findsOneWidget);
      expect(find.byType(Checkbox), findsNWidgets(2));

      // ほかの曜日は見るだけで、チェックは付けられない。
      await tapAt(tester, day(6));
      expect(find.text('土曜日 2 件・約1時間5分'), findsOneWidget);
      expect(find.text('走る'), findsNothing);
      expect(find.text('掃除'), findsOneWidget);
      expect(find.byType(Checkbox), findsNothing);

      await tapAt(tester, find.text('すべての曜日'));
      expect(find.text('すべての曜日 3 件・約1時間5分'), findsOneWidget);
      await tapAt(tester, find.text('すべての曜日'));
      await tapAt(tester, day(2));
      expect(find.byType(Checkbox), findsNWidgets(2));
    });

    testWidgets('カテゴリごとに、表示中の曜日の件数と時間の小計を出す', (tester) async {
      final store = await dailyStore();
      final list = store.currentChecklist;
      final home = store.addCategory('家');
      store
        ..addTodo(list, name: '洗濯', durationMinutes: 40, categoryId: home.id)
        ..addTodo(list, name: '皿洗い', durationMinutes: 15, categoryId: home.id)
        ..addTodo(
          list,
          name: '窓ふき',
          durationMinutes: 90,
          weekdays: {6},
          categoryId: home.id,
        );
      await show(tester, store);
      // 時間を決めていない「走る」は、件数だけに入る。
      expect(find.text('0 / 2 件・残り 約5分'), findsOneWidget);
      expect(find.text('0 / 2 件・残り 約55分'), findsOneWidget);
      expect(find.text('0 / 4 件 完了　残り 約1時間'), findsOneWidget);

      store.setTodoDone(list.todos[3], true);
      await tester.pumpWidget(const SizedBox());
      await show(tester, store);
      expect(find.text('1 / 2 件・残り 約15分'), findsOneWidget);
      store.setTodoDone(list.todos[4], true);
      await tester.pumpAndSettle();
      expect(find.text('2 / 2 件'), findsOneWidget);

      // ほかの曜日では、チェックに関係なく合計を出す。
      await tapAt(tester, day(6));
      expect(find.text('3 件・約2時間25分'), findsOneWidget);
    });

    testWidgets('日付が変わると、表示する曜日も変わる', (tester) async {
      final store = await dailyStore();
      await show(tester, store);
      now = DateTime(2027, 1, 9);
      store.checkDate();
      await tester.pumpAndSettle();
      expect(find.text('走る'), findsNothing);
      expect(find.text('掃除'), findsOneWidget);
    });

    testWidgets('すべて毎日のリストには、曜日のボタンを出さない', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = await openStore();
      final list = store.addChecklist('出発の朝', kind: ChecklistKind.todo);
      store.addTodo(list, name: '戸締まり');
      await show(tester, store);
      expect(day(1), findsNothing);
      expect(find.text('毎日'), findsNothing);
      expect(find.text('すべての曜日'), findsNothing);
    });

    testWidgets('編集画面で曜日を選べ、今日出ないものは知らせる', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = await openStore();
      final list = store.addChecklist('毎日', kind: ChecklistKind.todo);
      store.addTodo(list, name: '水やり');
      await show(tester, store);
      await tapAt(tester, find.byTooltip('内容を編集'));
      await tapAt(tester, find.widgetWithText(ChoiceChip, '土日'));
      await tapAt(tester, day(7));
      // 最後の1つは外せない。
      await tapAt(tester, day(6));
      await tapAt(tester, find.text('保存'));
      expect(list.todos.single.weekdays, {6});
      expect(find.text('「水やり」を保存しました。表示するのは「土」です'), findsOneWidget);
      expect(find.text('この曜日のTODOはありません'), findsOneWidget);
    });

    testWidgets('リストを作るときに選べ、メニューから変えられる', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = await openStore();
      await show(tester, store);
      Future<void> openDrawer() => tapAt(tester, find.byIcon(Icons.menu));

      // 何も選ばなければ、そのままにする。
      await openDrawer();
      await tapAt(tester, find.text('新しいリスト'));
      await tester.enterText(find.byType(TextField), '旅行');
      await tapAt(tester, find.text('作成'));
      expect(store.currentChecklist.resetsDaily, isFalse);

      await openDrawer();
      await tapAt(tester, find.text('新しいリスト'));
      await tapAt(tester, find.text('TODO').last);
      await tester.enterText(find.byType(TextField), '毎日');
      await tapAt(tester, find.text('自動で外す'));
      await tapAt(tester, find.text('作成'));
      expect(store.currentChecklist.resetsDaily, isTrue);

      // TODO と持ち物の、どちらのメニューからも変えられる。
      for (final name in ['毎日', '旅行']) {
        final list = store.checklists.firstWhere((list) => list.name == name);
        store.selectChecklist(list);
        await tester.pumpAndSettle();
        final before = list.resetsDaily;
        await tapAt(tester, find.byTooltip('その他の操作'));
        await tapAt(tester, find.text('毎日チェックを自動で外す'));
        expect(list.resetsDaily, !before);
        expect(
          find.text(
            before ? '日付が変わっても、チェックをそのままにします' : '日付が変わったら、チェックを自動で外します',
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('小さい画面でもはみ出さない', (tester) async {
      await show(tester, await dailyStore(), size: const Size(320, 568));
      await tapAt(tester, day(6));
      await tapAt(tester, find.byTooltip('内容を編集').first);
      expect(tester.takeException(), isNull);
      await tapAt(tester, find.text('キャンセル'));
      await tapAt(tester, find.byIcon(Icons.menu));
      await tapAt(tester, find.text('新しいリスト'));
      expect(tester.takeException(), isNull);
    });
  });
}
