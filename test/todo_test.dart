import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/app_store.dart';
import 'package:packing_checklist/main.dart';
import 'package:packing_checklist/models/app_design_id.dart';
import 'package:packing_checklist/models/checklist.dart';
import 'package:packing_checklist/models/todo_item.dart';
import 'package:packing_checklist/screens/checklist_screen.dart';
import 'package:packing_checklist/screens/templates_screen.dart';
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
      expect(formatMinute(490), '8:10');
      expect(formatMinute(5), '0:05');
      expect(formatDuration(30), '30分');
      expect(formatDuration(60), '1時間');
      expect(formatDuration(80), '1時間20分');
    });

    test('時刻順に並べ、終わっていない分の目安時間を合計する', () async {
      final store = await todoStore();
      final list = store.currentChecklist;
      expect(list.sortedTodos.map((t) => t.name), [
        ...['朝ごはん', '家を出る', '戸締まり', '電話する'],
      ]);
      expect(list.remainingMinutes, 80);
      store.setTodoDone(list.sortedTodos.first, true);
      expect(list.remainingMinutes, 50);
    });

    test('終了だけなら終了の時刻で並べ、開始と終了から長さを求める', () async {
      final store = await todoStore();
      final list = store.currentChecklist;
      store
        ..addTodo(list, name: '終了だけ', endMinute: 450)
        ..addTodo(list, name: '両方', startMinute: 600, endMinute: 660)
        ..addTodo(list, name: '夜行バス', startMinute: 1380, endMinute: 60)
        ..addTodo(
          list,
          name: '目安あり',
          startMinute: 700,
          endMinute: 760,
          durationMinutes: 10,
        );
      expect(list.sortedTodos.map((t) => t.name), [
        ...['朝ごはん', '終了だけ', '家を出る', '戸締まり'],
        ...['両方', '目安あり', '夜行バス', '電話する'],
      ]);
      int? minutes(String name) =>
          list.todos.firstWhere((t) => t.name == name).estimatedMinutes;
      expect(minutes('終了だけ'), isNull);
      expect(minutes('両方'), 60);
      // 日付をまたぐときは、次の日の終了とみなす。
      expect(minutes('夜行バス'), 120);
      expect(minutes('目安あり'), 10);
      expect(minutesBetween(600, 600), isNull);
    });

    test('カテゴリを保存し、カテゴリを削除すると「未分類」になる', () async {
      final store = await todoStore();
      final category = store.addCategory('出発前');
      store.addTodo(
        store.currentChecklist,
        name: 'ゴミ出し',
        endMinute: 480,
        categoryId: category.id,
      );
      await pumpEventQueue();
      final reloaded = AppStore();
      await reloaded.load();
      final todo = reloaded.currentChecklist.todos.last;
      expect(todo.endMinute, 480);
      expect(todo.categoryId, category.id);
      // カテゴリを選ばなければ「未分類」になる。
      expect(
        reloaded.currentChecklist.todos.first.categoryId,
        reloaded.defaultCategoryId,
      );
      reloaded.deleteCategory(
        reloaded.categories.firstWhere((c) => c.id == category.id),
      );
      expect(todo.categoryId, reloaded.defaultCategoryId);
    });

    test('保存して読み込んでも残り、種類のない古いリストは持ち物になる', () async {
      final store = await todoStore();
      store.setTodoDone(store.currentChecklist.sortedTodos.first, true);
      await pumpEventQueue();
      final reloaded = AppStore();
      await reloaded.load();
      final list = reloaded.currentChecklist;
      expect(list.kind, ChecklistKind.todo);
      final first = list.sortedTodos.first;
      expect(
        (first.name, first.startMinute, first.durationMinutes, first.isDone),
        ('朝ごはん', 420, 30, true),
      );
      expect(list.sortedTodos.last.durationMinutes, isNull);

      final old = Checklist.fromJson({'id': '1', 'name': '旅行', 'items': []});
      expect(old.kind, ChecklistKind.packing);
      expect(old.todos, isEmpty);
    });
  });

  group('TODOのテンプレート', () {
    test('保存しても残り、リストを作っても、テンプレートの中身とは別に扱う', () async {
      final store = await todoStore();
      store.setTodoDone(store.currentChecklist.todos.first, true);
      final template = store.addTemplateFromChecklist('朝の準備');
      expect(template.items, isEmpty);
      await pumpEventQueue();

      final reloaded = AppStore();
      await reloaded.load();
      final saved = reloaded.templates.last;
      expect(saved.kind, ChecklistKind.todo);
      expect(saved.lengthLabel, '4 件');
      expect(
        reloaded.templatesOf(ChecklistKind.packing),
        isNot(contains(saved)),
      );

      final list = reloaded.addChecklistFromTemplate('次の朝', saved);
      expect(list.kind, ChecklistKind.todo);
      expect(list.todos.map((t) => t.name), saved.todos.map((t) => t.name));
      expect(list.todos.any((t) => t.isDone), isFalse);
      reloaded.renameTodo(list.todos.first, '変えた名前');
      expect(saved.todos.first.name, '電話する');
    });

    test('カテゴリを削除すると、テンプレートのTODOは未分類になる', () async {
      final store = await todoStore();
      final category = store.addCategory('出発前');
      final template = store.addTemplate('朝', kind: ChecklistKind.todo);
      store.addTodo(template, name: '鍵', categoryId: category.id);
      store.deleteCategories([category]);
      expect(template.todos.single.categoryId, store.defaultCategoryId);
    });
  });

  group('TODOの並び替え', () {
    List<String> names(AppStore store) =>
        store.currentChecklist.sortedTodos.map((t) => t.name).toList();

    TodoItem named(AppStore store, String name) =>
        store.currentChecklist.todos.firstWhere((t) => t.name == name);

    test('時刻なしどうしと、同じ時刻どうしの順番を変えられる', () async {
      final store = await todoStore();
      final list = store.currentChecklist;
      store
        ..addTodo(list, name: 'A')
        ..addTodo(list, name: 'B');
      expect(
        store.moveTodo(
          list,
          named(store, 'B'),
          store.defaultCategoryId,
          after: named(store, '戸締まり'),
          before: named(store, '電話する'),
        ),
        isTrue,
      );
      expect(names(store), ['朝ごはん', '家を出る', '戸締まり', 'B', '電話する', 'A']);

      expect(
        store.moveTodo(
          list,
          named(store, '戸締まり'),
          store.defaultCategoryId,
          after: named(store, '朝ごはん'),
          before: named(store, '家を出る'),
        ),
        isTrue,
      );
      expect(names(store), ['朝ごはん', '戸締まり', '家を出る', 'B', '電話する', 'A']);

      await pumpEventQueue();
      final reloaded = AppStore();
      await reloaded.load();
      expect(names(reloaded), names(store));
    });

    test('時刻順と違う所に落とすと、時刻順に戻る', () async {
      final store = await todoStore();
      final list = store.currentChecklist;
      store.addTodo(list, name: 'A');
      // 時刻なしのものを一番上へ。時刻なしの中では先頭になる。
      expect(
        store.moveTodo(
          list,
          named(store, 'A'),
          store.defaultCategoryId,
          before: named(store, '朝ごはん'),
        ),
        isFalse,
      );
      expect(names(store), ['朝ごはん', '家を出る', '戸締まり', 'A', '電話する']);
    });

    test('別のカテゴリへ移せて、ほかのカテゴリの順番は変わらない', () async {
      final store = await todoStore();
      final list = store.currentChecklist;
      final category = store.addCategory('出発前');
      expect(store.moveTodo(list, named(store, '電話する'), category.id), isTrue);
      expect(named(store, '電話する').categoryId, category.id);
      expect(names(store), ['朝ごはん', '家を出る', '戸締まり', '電話する']);
    });
  });

  group('TODOの画面', () {
    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.tap(find.text(text).last);
      await tester.pumpAndSettle();
    }

    Future<void> tapKey(WidgetTester tester, String key) async {
      final finder = find.byKey(ValueKey(key));
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> enterDuration(
      WidgetTester tester, {
      required String hours,
      required String minutes,
    }) async {
      await tester.ensureVisible(find.byKey(const ValueKey('todo-hours')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('todo-hours')), hours);
      await tester.enterText(
        find.byKey(const ValueKey('todo-minutes')),
        minutes,
      );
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
      await tapKey(tester, 'todo-time-開始');
      await tapText(tester, '決定');
      expect(find.text('9:00'), findsOneWidget);
      // 終了は、開始の1時間後から選び始める。
      await tapKey(tester, 'todo-time-終了');
      await tapText(tester, '決定');
      expect(find.text('10:00'), findsOneWidget);
      expect(find.text('開始から終了まで 1時間'), findsOneWidget);
      await tapKey(tester, 'todo-category');
      await tapText(tester, '仕事');
      await tapText(tester, '追加');

      expect(find.text('ゴミを出す'), findsOneWidget);
      expect(find.text('9:00\n〜10:00'), findsOneWidget);
      expect(find.text('仕事'), findsOneWidget);
      expect(find.text('0 / 1 件 完了　残り 約1時間'), findsOneWidget);
    });

    testWidgets('カテゴリごとに分けて表示し、編集で移せる', (tester) async {
      final store = await openTodos(tester);
      // はじめは、すべて「未分類」にまとまっている。
      expect(find.text('未分類'), findsOneWidget);
      await tapText(tester, '7:00');
      await tapKey(tester, 'todo-category');
      await tapText(tester, '仕事');
      await tapText(tester, '保存');
      expect(find.text('仕事'), findsOneWidget);
      expect(find.text('0 / 3 件・残り 約50分'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('朝ごはん')).dy,
        lessThan(tester.getTopLeft(find.text('未分類')).dy),
      );
      expect(named(store, '朝ごはん').startMinute, 420);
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
      await tester.ensureVisible(find.byTooltip('開始をなしにする'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('開始をなしにする'));
      await tester.pumpAndSettle();
      await enterDuration(tester, hours: '2', minutes: '30');
      await tapText(tester, '保存');
      expect(named(store, '朝ごはん').startMinute, isNull);
      expect(find.text('2時間30分'), findsOneWidget);
    });

    testWidgets('時刻も目安時間もなく、名前が長くても、右側のタップで編集画面を開ける', (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = await openTodos(tester);
      const longName = 'とても長い名前のやることを入れても、右側にはいつも編集画面を開ける場所を残しておく';
      store
        ..addTodo(store.currentChecklist, name: '傘')
        ..addTodo(store.currentChecklist, name: longName);
      await tester.pumpAndSettle();

      for (final name in ['傘', longName]) {
        final row = tester.getRect(
          find.ancestor(of: find.text(name), matching: find.byType(ListTile)),
        );
        // 行の上の端、中央、下の端の、どこを押しても開く。時刻の場所（左）も同じ。
        for (final position in [
          row.topRight + const Offset(-24, 4),
          row.centerRight + const Offset(-24, 0),
          row.bottomRight + const Offset(-24, -4),
          row.centerLeft + const Offset(80, 0),
          // 短い名前では、名前のすぐ右の余白でも開く。
          if (name == '傘')
            tester.getTopRight(find.text(name)) + const Offset(50, 10),
        ]) {
          await tester.tapAt(position);
          await tester.pumpAndSettle();
          expect(
            find.text('TODOを編集'),
            findsOneWidget,
            reason: '$name $position',
          );
          await tapText(tester, 'キャンセル');
        }
        // 名前のタップは、今までどおり名前の編集になる。
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
        expect(find.text('TODOを編集'), findsNothing);
        expect(find.byType(TextField), findsOneWidget);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('目安時間を、時間と分で入力できる', (tester) async {
      final store = await openTodos(tester);
      String textOf(String key) =>
          tester.widget<TextField>(find.byKey(ValueKey(key))).controller!.text;
      int? minutesOfCall() => named(store, '電話する').durationMinutes;
      Future<void> open() async {
        final row = find.ancestor(
          of: find.text('電話する'),
          matching: find.byType(ListTile),
        );
        await tester.tap(
          find.descendant(of: row, matching: find.byTooltip('内容を編集')),
        );
        await tester.pumpAndSettle();
      }

      // 時間だけでも入れられる。
      await open();
      await enterDuration(tester, hours: '3', minutes: '');
      await tapText(tester, '保存');
      expect(minutesOfCall(), 180);

      // 分だけで60以上を入れると、次に開いたときは時間と分に分かれる。
      await open();
      expect([textOf('todo-hours'), textOf('todo-minutes')], ['3', '']);
      await enterDuration(tester, hours: '', minutes: '100');
      await tapText(tester, '保存');
      expect(minutesOfCall(), 100);
      await open();
      expect([textOf('todo-hours'), textOf('todo-minutes')], ['1', '40']);

      // 長さのボタンを選ぶと、両方の欄に入る。「なし」で空になる。
      await tester.ensureVisible(find.widgetWithText(ChoiceChip, '1時間30分'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, '1時間30分'));
      await tester.pumpAndSettle();
      expect([textOf('todo-hours'), textOf('todo-minutes')], ['1', '30']);
      await tester.tap(find.widgetWithText(ChoiceChip, 'なし').last);
      await tester.pumpAndSettle();
      expect([textOf('todo-hours'), textOf('todo-minutes')], ['', '']);
      await tapText(tester, '保存');
      expect(minutesOfCall(), isNull);
    });

    testWidgets('長押しで順番を変え、時刻順に戻ったときは知らせる', (tester) async {
      final store = await openTodos(tester);
      Future<void> dragTo(String name, String target, double dy) async {
        final gesture = await tester.startGesture(
          tester.getCenter(find.text(name)),
        );
        await tester.pump(const Duration(milliseconds: 700));
        final distance =
            tester.getCenter(find.text(target)).dy -
            tester.getCenter(find.text(name)).dy +
            dy;
        for (var i = 0; i < 10; i++) {
          await gesture.moveBy(Offset(0, distance / 10));
          await tester.pump(const Duration(milliseconds: 50));
        }
        await gesture.up();
        await tester.pumpAndSettle();
      }

      List<String> names() =>
          store.currentChecklist.sortedTodos.map((t) => t.name).toList();

      await dragTo('戸締まり', '家を出る', -20);
      expect(names(), ['朝ごはん', '戸締まり', '家を出る', '電話する']);
      expect(find.textContaining('時刻の順に並べました'), findsNothing);

      await dragTo('電話する', '朝ごはん', -20);
      expect(names(), ['朝ごはん', '戸締まり', '家を出る', '電話する']);
      expect(find.textContaining('時刻の順に並べました'), findsOneWidget);
    });

    Future<void> tapMenu(WidgetTester tester, String label) async {
      await tester.tap(find.byTooltip('その他の操作'));
      await tester.pumpAndSettle();
      await tapText(tester, label);
    }

    Future<void> checkTodo(WidgetTester tester, String name) async {
      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text(name),
            matching: find.byType(ListTile),
          ),
          matching: find.byType(Checkbox),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('「すべて」と「未チェック」を切り替えられる', (tester) async {
      await openTodos(tester);
      await checkTodo(tester, '朝ごはん');
      await tapText(tester, 'すべて');
      expect(find.text('朝ごはん'), findsNothing);
      // 件数は、隠したものも含めて数える。
      expect(find.text('1 / 4 件・残り 約50分'), findsOneWidget);

      // 「未チェック」の表示中にチェックしたものは、表示を切り替えるまで残す。
      await checkTodo(tester, '電話する');
      expect(find.text('電話する'), findsOneWidget);
      await tapText(tester, '未チェック');
      expect(find.text('朝ごはん'), findsOneWidget);
      await tapText(tester, 'すべて');
      expect(find.text('電話する'), findsNothing);

      await checkTodo(tester, '家を出る');
      await checkTodo(tester, '戸締まり');
      await tapText(tester, '未チェック');
      await tapText(tester, 'すべて');
      expect(find.text('未チェックのものはありません'), findsOneWidget);
    });

    testWidgets('右上のメニューに「旅行を振り返る」は出さない', (tester) async {
      await openTodos(tester);
      await tester.tap(find.byTooltip('その他の操作'));
      await tester.pumpAndSettle();
      for (final label in [
        'テンプレートから追加',
        'テンプレートとして保存',
        '選択（削除・カテゴリ変更）',
        'チェックを一括解除',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('旅行を振り返る'), findsNothing);
    });

    testWidgets('選択して、まとめてカテゴリ変更と削除ができる', (tester) async {
      final store = await openTodos(tester);
      await tapMenu(tester, '選択（削除・カテゴリ変更）');
      await tapText(tester, '電話する');
      await tapText(tester, '朝ごはん');
      expect(find.text('2 件選択'), findsOneWidget);
      await tapText(tester, 'カテゴリを変更');
      await tester.ensureVisible(find.text('仕事').last);
      await tester.pumpAndSettle();
      await tapText(tester, '仕事');
      final work = store.categories.firstWhere((c) => c.name == '仕事');
      expect(named(store, '電話する').categoryId, work.id);
      expect(named(store, '朝ごはん').categoryId, work.id);
      expect(find.byTooltip('その他の操作'), findsOneWidget);

      await tapMenu(tester, '選択（削除・カテゴリ変更）');
      await tapText(tester, '家を出る');
      await tapText(tester, '削除');
      await tapText(tester, '削除する');
      expect(store.currentChecklist.todos, hasLength(3));
      expect(find.text('家を出る'), findsNothing);
    });

    testWidgets('選択を終えたあと、すぐに左のメニューを開ける', (tester) async {
      await openTodos(tester);
      await tapMenu(tester, '選択（削除・カテゴリ変更）');
      await tester.tap(find.byTooltip('選択を終了'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsOneWidget);
    });

    testWidgets('テンプレートとして保存し、別のリストに追加できる', (tester) async {
      final store = await openTodos(tester);
      await checkTodo(tester, '朝ごはん');
      await tapMenu(tester, 'テンプレートとして保存');
      await tester.enterText(find.byType(TextField), '朝の準備');
      await tapText(tester, '保存');
      expect(find.text('テンプレート「朝の準備」を作りました（4 件）'), findsOneWidget);

      store.addChecklist('帰りの朝', kind: ChecklistKind.todo);
      store.addTodo(store.currentChecklist, name: '電話する');
      // 同じ名前でも、時刻が違えば追加する。
      store.addTodo(store.currentChecklist, name: '朝ごはん', startMinute: 480);
      await tester.pumpAndSettle();
      await tapMenu(tester, 'テンプレートから追加');
      // 持ち物のテンプレートは選ばせない（TODO は1つだけなので、すぐ確認に進む）。
      expect(
        find.textContaining('次の 3 件を追加します。\n（すでにある 1 件は追加しません）'),
        findsOneWidget,
      );
      expect(find.textContaining('7:00 朝ごはん、8:30 家を出る'), findsOneWidget);
      await tapText(tester, '追加する');
      final todos = store.currentChecklist.sortedTodos;
      expect(todos.map((t) => (t.name, t.startMinute, t.isDone)), [
        ('朝ごはん', 420, false),
        ('朝ごはん', 480, false),
        ('家を出る', 510, false),
        ('戸締まり', 510, false),
        ('電話する', null, false),
      ]);
      expect(todos.first.durationMinutes, 30);

      await tapMenu(tester, 'テンプレートから追加');
      expect(find.text('「朝の準備」のTODOはすべて追加済みです'), findsOneWidget);
    });

    testWidgets('TODOのテンプレートがなければ、作り方を知らせる', (tester) async {
      await openTodos(tester);
      await tapMenu(tester, 'テンプレートから追加');
      expect(find.textContaining('TODOのテンプレートがありません'), findsOneWidget);
    });

    testWidgets('テンプレートの編集で、TODOのテンプレートを作って直せる', (tester) async {
      final store = await todoStore();
      await tester.pumpWidget(
        MaterialApp(
          theme: appThemeOf(store.designId),
          home: TemplatesScreen(store: store),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('テンプレートを作成'));
      await tester.pumpAndSettle();
      await tapText(tester, 'TODO');
      await tester.enterText(find.byType(TextField), '朝の準備');
      await tapText(tester, '作成');
      expect(find.textContaining('このテンプレートにはTODOがありません'), findsOneWidget);

      await tester.tap(find.byTooltip('TODOを追加'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('todo-name')), '水を飲む');
      await enterDuration(tester, hours: '', minutes: '5');
      await tapText(tester, '追加');
      final template = store.templates.last;
      expect(template.todos.single.durationMinutes, 5);
      // テンプレートには、完了のチェックを出さない。
      expect(find.byType(Checkbox), findsNothing);
      expect(find.text('1 件・約5分'), findsOneWidget);

      await tester.tap(find.byTooltip('内容を編集'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('todo-name')), '白湯を飲む');
      await tapText(tester, '保存');
      expect(template.todos.single.name, '白湯を飲む');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('TODO 1 件'), findsOneWidget);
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
        endMinute: 1438,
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
