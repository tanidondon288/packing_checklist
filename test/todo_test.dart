import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/app_store.dart';
import 'package:packing_checklist/main.dart';
import 'package:packing_checklist/models/app_design_id.dart';
import 'package:packing_checklist/models/checklist.dart';
import 'package:packing_checklist/models/todo_item.dart';
import 'package:packing_checklist/screens/checklist_screen.dart';
import 'package:packing_checklist/theme/app_theme.dart';

Future<AppStore> todoStore() async {
  SharedPreferences.setMockInitialValues({});
  final store = AppStore();
  await store.load();
  final list = store.addChecklist('出発の朝', kind: ChecklistKind.todo);
  store
    ..addTodo(list, name: '電話する')
    ..addTodo(list, name: '家を出る', startMinute: 510)
    ..addTodo(list, name: '朝ごはん', startMinute: 420, durationMinutes: 30)
    ..addTodo(list, name: '戸締まり', startMinute: 510, durationMinutes: 50);
  return store;
}

void main() {
  group('TODOのデータ', () {
    test('時刻と長さを読みやすい形にする', () {
      expect(formatStartMinute(490), '8:10');
      expect(formatStartMinute(5), '0:05');
      expect(formatDuration(30), '30分');
      expect(formatDuration(60), '1時間');
      expect(formatDuration(80), '1時間20分');
    });

    test('時刻順に並べ、終わっていない分の目安時間を合計する', () async {
      final store = await todoStore();
      final list = store.currentChecklist;
      expect(list.timedTodos.map((t) => t.name), ['朝ごはん', '家を出る', '戸締まり']);
      expect(list.untimedTodos.map((t) => t.name), ['電話する']);
      expect(list.remainingMinutes, 80);
      store.setTodoDone(list.timedTodos.first, true);
      expect(list.remainingMinutes, 50);
    });

    test('保存して読み込んでも残り、種類のない古いリストは持ち物になる', () async {
      final store = await todoStore();
      store.setTodoDone(store.currentChecklist.timedTodos.first, true);
      await pumpEventQueue();
      final reloaded = AppStore();
      await reloaded.load();
      final list = reloaded.currentChecklist;
      expect(list.kind, ChecklistKind.todo);
      final first = list.timedTodos.first;
      expect(
        (first.name, first.startMinute, first.durationMinutes, first.isDone),
        ('朝ごはん', 420, 30, true),
      );
      expect(list.untimedTodos.single.durationMinutes, isNull);

      final old = Checklist.fromJson({'id': '1', 'name': '旅行', 'items': []});
      expect(old.kind, ChecklistKind.packing);
      expect(old.todos, isEmpty);
    });
  });

  group('TODOの画面', () {
    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.tap(find.text(text).last);
      await tester.pumpAndSettle();
    }

    Future<AppStore> openTodos(WidgetTester tester) async {
      final store = await todoStore();
      await tester.pumpWidget(
        MaterialApp(
          theme: appThemeOf(store.designId),
          home: ChecklistScreen(store: store),
        ),
      );
      await tester.pumpAndSettle();
      return store;
    }

    TodoItem named(AppStore store, String name) =>
        store.currentChecklist.todos.firstWhere((todo) => todo.name == name);

    testWidgets('TODOを選んでリストを作り、時刻と目安時間を付けて追加できる', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const PackingChecklistApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tapText(tester, '新しいリスト');
      await tapText(tester, 'TODO');
      await tapText(tester, '作成');
      expect(find.text('名前を入力してください'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '出発の朝');
      await tapText(tester, '作成');
      expect(find.textContaining('TODOはまだありません'), findsOneWidget);

      await tester.tap(find.byTooltip('TODOを追加'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('todo-name')), 'ゴミを出す');
      await tapText(tester, '選ぶ');
      await tapText(tester, '決定');
      expect(find.text('9:00'), findsOneWidget);
      await tapText(tester, '1時間30分');
      await tapText(tester, '追加');

      expect(find.text('ゴミを出す'), findsOneWidget);
      expect(find.text('9:00'), findsOneWidget);
      expect(find.text('0 / 1 件 完了　残り 約1時間30分'), findsOneWidget);
    });

    testWidgets('チェックすると残りが減り、一括解除で戻る', (tester) async {
      await openTodos(tester);
      expect(find.text('0 / 4 件 完了　残り 約1時間20分'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(ListTile, '朝ごはん'),
          matching: find.byType(Checkbox),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 / 4 件 完了　残り 約50分'), findsOneWidget);

      await tester.tap(find.byTooltip('その他の操作'));
      await tester.pumpAndSettle();
      await tapText(tester, 'チェックを一括解除');
      await tapText(tester, '解除する');
      expect(find.text('0 / 4 件 完了　残り 約1時間20分'), findsOneWidget);
    });

    testWidgets('名前はその場で、時刻と目安時間はダイアログで直せる', (tester) async {
      final store = await openTodos(tester);
      await tapText(tester, '電話する');
      await tester.enterText(find.byType(TextField), 'ホテルに電話');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(named(store, 'ホテルに電話').startMinute, isNull);

      await tapText(tester, '7:00');
      await tester.tap(find.byTooltip('時刻をなしにする'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('todo-duration')),
        '150',
      );
      await tapText(tester, '保存');
      expect(named(store, '朝ごはん').startMinute, isNull);
      expect(find.text('2時間30分'), findsOneWidget);
    });

    testWidgets('左スワイプで編集と削除ができ、削除は元に戻せる', (tester) async {
      final store = await openTodos(tester);
      await tester.drag(find.text('家を出る'), const Offset(-250, 0));
      await tester.pumpAndSettle();
      await tapText(tester, '編集');
      expect(find.text('TODOを編集'), findsOneWidget);
      await tapText(tester, 'キャンセル');

      await tester.drag(find.text('家を出る'), const Offset(-250, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '削除').hitTestable());
      await tester.pumpAndSettle();
      expect(store.currentChecklist.todos, hasLength(3));
      await tapText(tester, '元に戻す');
      expect(store.currentChecklist.todos[1].name, '家を出る');
    });

    testWidgets('すべてのデザインで、小さい画面でもはみ出さない', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = await todoStore();
      store.addTodo(
        store.currentChecklist,
        name: 'とても長い名前のやることを入れても折り返して表示する',
        startMinute: 1439,
        durationMinutes: 999,
      );
      for (final id in AppDesignId.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: appThemeOf(id),
            themeAnimationStyle: AnimationStyle.noAnimation,
            home: ChecklistScreen(store: store),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: id.label);
      }
      await tester.tap(find.byTooltip('TODOを追加'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
