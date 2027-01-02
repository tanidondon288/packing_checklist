import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/domestic_template.dart';
import 'package:packing_checklist/main.dart';
import 'package:packing_checklist/models/app_design_id.dart';
import 'package:packing_checklist/theme/app_design.dart';
import 'package:packing_checklist/theme/category_colors.dart';
import 'package:packing_checklist/widgets/category_color_picker.dart';
import 'package:packing_checklist/widgets/grouped_item_list.dart';

/// アプリを起動し、保存データの読み込み完了まで待つ。
Future<void> startApp(WidgetTester tester) async {
  await tester.pumpWidget(const PackingChecklistApp());
  await tester.pumpAndSettle();
}

/// ＋ボタンから持ち物を1件追加する。[category] を省略すると、選ばれているカテゴリのまま追加する。
Future<void> addItem(
  WidgetTester tester,
  String name, {
  String? category,
}) async {
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), name);
  if (category != null) {
    await tester.tap(find.widgetWithText(ChoiceChip, category));
    await tester.pump();
  }
  await tester.tap(find.text('追加'));
  await tester.pumpAndSettle();
}

/// [itemName] の行のチェックボックスを押す。
Future<void> checkItem(WidgetTester tester, String itemName) async {
  await tester.tap(
    find.descendant(
      of: find.widgetWithText(ListTile, itemName),
      matching: find.byType(Checkbox),
    ),
  );
}

/// [itemName] の名前をタップしてその場で編集し、[newName] を入力して Enter で確定する。
Future<void> renameInline(
  WidgetTester tester,
  String itemName,
  String newName,
) async {
  await tester.tap(find.text(itemName));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), newName);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

/// テンプレートの一覧で、[name] の行の「＞」を押して中身の編集画面を開く。
Future<void> openTemplateContents(WidgetTester tester, String name) async {
  await tester.tap(
    find.descendant(
      of: find.widgetWithText(ListTile, name),
      matching: find.byTooltip('中身を編集'),
    ),
  );
}

/// [text] の行を長押しし、[dy] だけ上下に動かして離す。
Future<void> longPressDrag(WidgetTester tester, String text, double dy) async {
  final gesture = await tester.startGesture(tester.getCenter(find.text(text)));
  await tester.pump(longPressDragDelay + const Duration(milliseconds: 50));
  const steps = 10;
  for (var i = 0; i < steps; i++) {
    await gesture.moveBy(Offset(0, dy / steps));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

/// 画面右上の「⋮」メニューを開き、[label] を選ぶ。
Future<void> tapScreenMenu(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('その他の操作'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
}

/// [text] の行を左にスワイプして、「カテゴリ」と「削除」のボタンを出す。
Future<void> swipeLeft(WidgetTester tester, String text) async {
  await tester.drag(find.text(text), const Offset(-250, 0));
  await tester.pumpAndSettle();
}

/// スワイプで出てきたボタン。
Finder swipeButton(String label) =>
    find.widgetWithText(InkWell, label).hitTestable();

/// [itemName] の行を左にスワイプし、「カテゴリ」から [category] を選ぶ。
Future<void> changeCategoryBySwipe(
  WidgetTester tester,
  String itemName,
  String category,
) async {
  await swipeLeft(tester, itemName);
  await tester.tap(swipeButton('カテゴリ'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(SimpleDialog),
      matching: find.text(category),
    ),
  );
  await tester.pumpAndSettle();
}

/// 右上の「⋮」から [label] を選び、選択モードに入る。
Future<void> startSelecting(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('その他の操作'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// 画面上部に大きく表示する、チェックリスト名の見出し。
Finder checklistTitle(String name) => find.byWidgetPredicate(
  (widget) =>
      widget is Text &&
      widget.key == const ValueKey('checklist-title') &&
      widget.data == name,
);

/// 画面の上から下へ、[texts] がこの順に並んでいることを確かめる。
void expectInOrder(WidgetTester tester, List<String> texts) {
  final positions = texts
      .map((text) => tester.getTopLeft(find.text(text)).dy)
      .toList();
  for (var i = 1; i < positions.length; i++) {
    expect(
      positions[i],
      greaterThan(positions[i - 1]),
      reason: '「${texts[i - 1]}」の下に「${texts[i]}」があるはず',
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('最初は案内を表示する', (tester) async {
    await startApp(tester);

    expect(find.textContaining('持ち物はまだありません'), findsOneWidget);
  });

  testWidgets('追加してチェックすると完了数が変わる', (tester) async {
    await startApp(tester);

    await addItem(tester, '財布');
    await addItem(tester, '充電器');
    expect(find.text('0 / 2 個 完了'), findsOneWidget);

    await checkItem(tester, '充電器');
    await tester.pump();
    expect(find.text('1 / 2 個 完了'), findsOneWidget);
  });

  testWidgets('空欄や空白だけでは追加できない', (tester) async {
    await startApp(tester);

    await addItem(tester, '   ');

    expect(find.text('名前を入力してください'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('持ち物はカテゴリの見出しの下に、カテゴリの順で並ぶ', (tester) async {
    await startApp(tester);

    await addItem(tester, 'タオル', category: '洗面用具');
    await addItem(tester, '財布', category: '貴重品');

    expectInOrder(tester, ['貴重品', '財布', '洗面用具', 'タオル']);
    // 持ち物のないカテゴリは見出しを出さない。
    expect(find.text('衣類'), findsNothing);
  });

  testWidgets('追加時は、前回のカテゴリに関係なく「未分類」が選ばれている', (tester) async {
    await startApp(tester);
    await addItem(tester, '財布', category: '貴重品');

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    final selected = tester
        .widgetList<ChoiceChip>(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(ChoiceChip),
          ),
        )
        .where((chip) => chip.selected)
        .map((chip) => (chip.label as Text).data);
    expect(selected, ['未分類']);

    await tester.enterText(find.byType(TextField), '現金');
    await tester.tap(find.text('追加'));
    await tester.pumpAndSettle();
    expectInOrder(tester, ['貴重品', '財布', '未分類', '現金']);
  });

  testWidgets('名前をタップしても、カテゴリのボタンは出ない', (tester) async {
    await startApp(tester);
    await addItem(tester, 'タオル', category: 'その他');

    await tester.tap(find.text('タオル'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byIcon(Icons.arrow_drop_down), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ListTile),
        matching: find.byType(OutlinedButton),
      ),
      findsNothing,
    );
  });

  testWidgets('項目の行に「⋮」は表示しない', (tester) async {
    await startApp(tester);
    await addItem(tester, '財布');

    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, '財布'),
        matching: find.byIcon(Icons.more_vert),
      ),
      findsNothing,
    );
  });

  group('名前の直接編集', () {
    testWidgets('名前をタップするとその場で編集でき、チェックは変わらない', (tester) async {
      await startApp(tester);
      await addItem(tester, 'タオル', category: '洗面用具');
      await addItem(tester, '歯ブラシ', category: '洗面用具');

      await renameInline(tester, 'タオル', 'バスタオル');

      expectInOrder(tester, ['洗面用具', 'バスタオル', '歯ブラシ']);
      expect(find.text('0 / 2 個 完了'), findsOneWidget);
    });

    testWidgets('編集を始めたとき、名前は全選択せずカーソルを最後に置く', (tester) async {
      await startApp(tester);
      await addItem(tester, 'タオル');

      await tester.tap(find.text('タオル'));
      await tester.pumpAndSettle();

      final selection = tester
          .widget<TextField>(find.byType(TextField))
          .controller!
          .selection;
      expect(selection.isCollapsed, isTrue);
      expect(selection.baseOffset, 'タオル'.length);
    });

    testWidgets('開いた直後にブラウザが全選択しても、カーソルを最後に戻す', (tester) async {
      await startApp(tester);
      await addItem(tester, 'タオル');
      await tester.tap(find.text('タオル'));
      await tester.pump();

      // iPhone の Safari が入力欄を開いた直後に全選択する動きを再現する。
      final controller = tester
          .widget<TextField>(find.byType(TextField))
          .controller!;
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 3,
      );
      await tester.pump();

      expect(controller.selection.isCollapsed, isTrue);
      expect(controller.selection.baseOffset, 'タオル'.length);
    });

    testWidgets('しばらくしてから自分で全選択したときは、そのままにする', (tester) async {
      await startApp(tester);
      await addItem(tester, 'タオル');
      await tester.tap(find.text('タオル'));
      await tester.pump();

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)),
      );
      final controller = tester
          .widget<TextField>(find.byType(TextField))
          .controller!;
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 3,
      );
      await tester.pump();

      expect(controller.selection.isCollapsed, isFalse);
    });

    testWidgets('ほかの場所をタップしても確定する', (tester) async {
      await startApp(tester);
      await addItem(tester, 'タオル');

      await tester.tap(find.text('タオル'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'バスタオル');
      await tester.tapAt(const Offset(200, 500));
      await tester.pumpAndSettle();

      expect(find.text('バスタオル'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('空欄で確定すると、元の名前に戻る', (tester) async {
      await startApp(tester);
      await addItem(tester, 'タオル');

      await renameInline(tester, 'タオル', '   ');

      expect(find.text('タオル'), findsOneWidget);
    });

    testWidgets('テンプレートの持ち物も、名前をタップして編集できる', (tester) async {
      await startApp(tester);
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.tap(find.text('テンプレートの編集'));
      await tester.pumpAndSettle();
      await openTemplateContents(tester, domesticTemplateName);
      await tester.pumpAndSettle();

      await renameInline(tester, '財布', '財布（予備も）');

      expect(find.text('財布（予備も）'), findsOneWidget);
    });
  });

  testWidgets('チェックした持ち物の名前には取り消し線が付く', (tester) async {
    await startApp(tester);
    await addItem(tester, '財布');

    TextDecoration? decorationOf(String name) =>
        tester.widget<Text>(find.text(name)).style?.decoration;

    expect(decorationOf('財布'), isNot(TextDecoration.lineThrough));
    await checkItem(tester, '財布');
    await tester.pump();
    expect(decorationOf('財布'), TextDecoration.lineThrough);
  });

  testWidgets('カテゴリを変えた持ち物は、移動先の最後に並ぶ', (tester) async {
    await startApp(tester);
    await addItem(tester, '現金', category: '貴重品');
    await addItem(tester, '着替え', category: '衣類');
    await addItem(tester, '下着', category: '衣類');

    await changeCategoryBySwipe(tester, '現金', '衣類');

    expectInOrder(tester, ['衣類', '着替え', '下着', '現金']);
  });

  testWidgets('名前だけ変えたときは、並び順が変わらない', (tester) async {
    await startApp(tester);
    await addItem(tester, '着替え', category: '衣類');
    await addItem(tester, '下着', category: '衣類');

    await renameInline(tester, '着替え', '着替え（2日分）');

    expectInOrder(tester, ['着替え（2日分）', '下着']);
  });

  group('選択モード', () {
    const selectLabel = '選択（削除・カテゴリ変更）';

    testWidgets('選んだ持ち物を、確認してからまとめて削除する', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布', category: '貴重品');
      await addItem(tester, '現金', category: '貴重品');
      await addItem(tester, '着替え', category: '衣類');

      await startSelecting(tester, selectLabel);
      expect(find.text('0 件選択'), findsOneWidget);
      await tester.tap(find.text('財布'));
      await tester.tap(find.text('着替え'));
      await tester.pump();
      expect(find.text('2 件選択'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, '削除'));
      await tester.pumpAndSettle();
      expect(find.textContaining('選んだ 2 個の持ち物を削除'), findsOneWidget);
      await tester.tap(find.text('削除する'));
      await tester.pumpAndSettle();

      expect(find.text('財布'), findsNothing);
      expect(find.text('着替え'), findsNothing);
      expect(find.text('現金'), findsOneWidget);
      // 削除すると選択モードを終える。
      expect(find.byTooltip('選択を終了'), findsNothing);
    });

    testWidgets('選んだ持ち物のカテゴリを、まとめて変更する（空のカテゴリへも）', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布', category: '貴重品');
      await addItem(tester, '現金', category: '貴重品');

      await startSelecting(tester, selectLabel);
      await tester.tap(find.text('財布'));
      await tester.tap(find.text('現金'));
      await tester.pump();
      await tester.tap(find.text('カテゴリを変更'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text('その他'),
        ),
      );
      await tester.pumpAndSettle();

      expectInOrder(tester, ['その他', '財布', '現金']);
      expect(find.text('貴重品'), findsNothing);
    });

    testWidgets('選択中はチェックが変わらず、×で選択を終える', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布');

      await startSelecting(tester, selectLabel);
      await tester.tap(find.text('財布'));
      await tester.pump();
      expect(find.text('0 / 1 個 完了'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      await tester.tap(find.byTooltip('選択を終了'));
      await tester.pumpAndSettle();
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.text('財布'), findsOneWidget);
    });

    testWidgets('「すべて選択」で表示中の持ち物をすべて選ぶ', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布');
      await addItem(tester, '現金');

      await startSelecting(tester, selectLabel);
      await tester.tap(find.text('すべて選択'));
      await tester.pump();

      expect(find.text('2 件選択'), findsOneWidget);
      expect(find.text('すべて解除'), findsOneWidget);
    });
  });

  group('行のスワイプ', () {
    testWidgets('左にスワイプすると「カテゴリ」と「削除」が出る', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布', category: '貴重品');
      expect(swipeButton('削除'), findsNothing);

      await swipeLeft(tester, '財布');
      expect(swipeButton('カテゴリ'), findsOneWidget);
      expect(swipeButton('削除'), findsOneWidget);
    });

    testWidgets('スワイプで削除し、「元に戻す」で同じ位置に戻せる', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布', category: '貴重品');
      await addItem(tester, '現金', category: '貴重品');

      await swipeLeft(tester, '財布');
      await tester.tap(swipeButton('削除'));
      await tester.pumpAndSettle();
      expect(find.text('財布'), findsNothing);
      expect(find.text('「財布」を削除しました'), findsOneWidget);

      await tester.tap(find.text('元に戻す'));
      await tester.pumpAndSettle();
      expectInOrder(tester, ['貴重品', '財布', '現金']);
    });

    testWidgets('スワイプでカテゴリを変えられる', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布', category: '貴重品');

      await swipeLeft(tester, '財布');
      await tester.tap(swipeButton('カテゴリ'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text('その他'),
        ),
      );
      await tester.pumpAndSettle();

      expectInOrder(tester, ['その他', '財布']);
      expect(find.text('貴重品'), findsNothing);
    });

    testWidgets('少しだけ動かしたときは開かない', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布');

      await tester.drag(find.text('財布'), const Offset(-40, 0));
      await tester.pumpAndSettle();
      expect(swipeButton('削除'), findsNothing);
    });

    testWidgets('開いているときに行をタップすると、チェックせずに閉じる', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布');

      await swipeLeft(tester, '財布');
      await tester.tap(find.text('財布'));
      await tester.pumpAndSettle();
      expect(swipeButton('削除'), findsNothing);
      expect(find.text('0 / 1 個 完了'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('別の行を開くと、前に開いていた行は閉じる', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布');
      await addItem(tester, '現金');

      await swipeLeft(tester, '財布');
      await swipeLeft(tester, '現金');
      expect(swipeButton('削除'), findsOneWidget);
    });

    testWidgets('選択モード中はスワイプしてもボタンは出ない', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布');

      await startSelecting(tester, '選択（削除・カテゴリ変更）');
      await tester.drag(find.text('財布'), const Offset(-250, 0));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(InkWell, 'カテゴリ'), findsNothing);
    });
  });

  testWidgets('チェックがないときは一括解除を選べない', (tester) async {
    await startApp(tester);
    await addItem(tester, '財布');

    await tester.tap(find.byTooltip('その他の操作'));
    await tester.pumpAndSettle();

    final uncheckAll = tester.widget<PopupMenuItem<Object?>>(
      find.ancestor(
        of: find.text('チェックを一括解除'),
        matching: find.byWidgetPredicate((widget) => widget is PopupMenuItem),
      ),
    );
    expect(uncheckAll.enabled, isFalse);
  });

  testWidgets('右上のメニューは、テンプレート・選択・チェック・振り返りだけ', (tester) async {
    await startApp(tester);
    await tester.tap(find.byTooltip('その他の操作'));
    await tester.pumpAndSettle();

    final labels = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byWidgetPredicate((widget) => widget is PopupMenuItem),
            matching: find.byType(Text),
          ),
        )
        .map((text) => text.data);
    expect(labels, [
      'テンプレートから追加',
      'テンプレートとして保存',
      '選択（削除・カテゴリ変更）',
      'チェックを一括解除',
      '毎日チェックを自動で外す',
      '旅行を振り返る',
    ]);
  });

  testWidgets('一括解除は確認してからチェックを外す', (tester) async {
    await startApp(tester);
    await addItem(tester, '財布');
    await checkItem(tester, '財布');
    await tester.pump();

    await tapScreenMenu(tester, 'チェックを一括解除');
    await tester.pumpAndSettle();
    await tester.tap(find.text('キャンセル'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 1 個 完了'), findsOneWidget);

    await tapScreenMenu(tester, 'チェックを一括解除');
    await tester.pumpAndSettle();
    await tester.tap(find.text('解除する'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 1 個 完了'), findsOneWidget);
  });

  group('表示の切り替え', () {
    Future<void> showUncheckedOnly(WidgetTester tester) async {
      await tester.tap(find.widgetWithText(OutlinedButton, 'すべて'));
      await tester.pumpAndSettle();
    }

    Future<void> showAll(WidgetTester tester) async {
      await tester.tap(find.widgetWithText(OutlinedButton, '未チェック'));
      await tester.pumpAndSettle();
    }

    testWidgets('未チェックのみにすると、チェック済みと空のカテゴリを隠す', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布', category: '貴重品');
      await addItem(tester, 'タオル', category: '洗面用具');
      await addItem(tester, '歯ブラシ', category: '洗面用具');
      await checkItem(tester, '財布');
      await checkItem(tester, 'タオル');
      await tester.pump();

      await showUncheckedOnly(tester);

      expect(find.text('財布'), findsNothing);
      expect(find.text('タオル'), findsNothing);
      expect(find.text('歯ブラシ'), findsOneWidget);
      // 隠した持ち物しかないカテゴリは、見出しも出さない。
      expect(find.text('貴重品'), findsNothing);
      // 完了数は、隠した持ち物も含めて数える。
      expect(find.text('2 / 3 個 完了'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);

      await showAll(tester);
      expect(find.text('財布'), findsOneWidget);
      expect(find.text('タオル'), findsOneWidget);
    });

    testWidgets('未チェックの表示でチェックしても、取り消し線を付けて残す', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布', category: '貴重品');
      await showUncheckedOnly(tester);

      await checkItem(tester, '財布');
      await tester.pumpAndSettle();

      expect(find.widgetWithText(ListTile, '財布'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('財布')).style?.decoration,
        TextDecoration.lineThrough,
      );
      expect(find.text('1 / 1 個 完了'), findsOneWidget);
    });

    testWidgets('残した持ち物は、表示を切り替え直すと隠れる', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布');
      await showUncheckedOnly(tester);
      await checkItem(tester, '財布');
      await tester.pumpAndSettle();

      await showAll(tester);
      await showUncheckedOnly(tester);

      expect(find.widgetWithText(ListTile, '財布'), findsNothing);
      expect(find.text('未チェックのものはありません'), findsOneWidget);
    });

    testWidgets('残した持ち物は、アプリを開き直すと隠れる', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布');
      await addItem(tester, '現金');
      await showUncheckedOnly(tester);
      await checkItem(tester, '財布');
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox());
      await startApp(tester);

      expect(find.widgetWithText(ListTile, '財布'), findsNothing);
      expect(find.widgetWithText(ListTile, '現金'), findsOneWidget);
    });

    testWidgets('残した持ち物は、別のチェックリストに切り替えて戻ると隠れる', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布');
      await addItem(tester, '現金');
      await showUncheckedOnly(tester);
      await checkItem(tester, '財布');
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.tap(find.text('新しいリスト'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '出張');
      await tester.tap(find.text('作成'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.tap(find.text('持ち物リスト'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(ListTile, '財布'), findsNothing);
      expect(find.widgetWithText(ListTile, '現金'), findsOneWidget);
    });

    testWidgets('表示の切り替えは再起動後も残る', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布');
      await checkItem(tester, '財布');
      await tester.pump();
      await showUncheckedOnly(tester);

      await tester.pumpWidget(const SizedBox());
      await startApp(tester);

      expect(find.widgetWithText(ListTile, '財布'), findsNothing);
      expect(find.text('1 / 1 個 完了'), findsOneWidget);
    });
  });

  group('国内旅行テンプレート', () {
    final templateCount = domesticTemplateItems.values.fold<int>(
      0,
      (sum, names) => sum + names.length,
    );

    /// 「テンプレートから追加」を開き、テンプレートの一覧から「国内旅行」を選ぶ。
    Future<void> openTemplate(WidgetTester tester) async {
      await tapScreenMenu(tester, 'テンプレートから追加');
      await tester.pumpAndSettle();
      await tester.tap(find.text('$domesticTemplateName（$templateCount 個）'));
      await tester.pumpAndSettle();
    }

    testWidgets('確認してから、カテゴリ付きで一括追加する', (tester) async {
      await startApp(tester);

      await openTemplate(tester);
      expect(find.text('「$domesticTemplateName」テンプレート'), findsOneWidget);
      await tester.tap(find.text('追加する'));
      await tester.pumpAndSettle();

      expect(find.text('0 / $templateCount 個 完了'), findsOneWidget);
      expectInOrder(tester, ['貴重品', '財布', '現金']);
    });

    testWidgets('初めて追加するときは、リスト名に「日付 テンプレート名」が入っている', (tester) async {
      final now = DateTime.now();
      String two(int value) => value.toString().padLeft(2, '0');
      final expectedName =
          '${now.year}/${two(now.month)}/${two(now.day)} $domesticTemplateName';
      await startApp(tester);

      await openTemplate(tester);
      expect(find.widgetWithText(TextField, expectedName), findsOneWidget);
      await tester.tap(find.text('追加する'));
      await tester.pumpAndSettle();

      expect(checklistTitle(expectedName), findsOneWidget);
    });

    testWidgets('初めて追加するときにリスト名を自分で決められ、2回目は聞かない', (tester) async {
      await startApp(tester);

      await openTemplate(tester);
      // 名前を消したままでは追加できない。
      await tester.tap(find.byTooltip('名前を消す'));
      await tester.tap(find.text('追加する'));
      await tester.pumpAndSettle();
      expect(find.text('名前を入力してください'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '家族で北海道');
      await tester.tap(find.text('追加する'));
      await tester.pumpAndSettle();
      expect(checklistTitle('家族で北海道'), findsOneWidget);

      await tapScreenMenu(tester, 'テンプレートから追加');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('長野スキー'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.text('追加する'));
      await tester.pumpAndSettle();
      expect(checklistTitle('家族で北海道'), findsOneWidget);
    });

    testWidgets('キャンセルすると何も追加しない', (tester) async {
      await startApp(tester);

      await openTemplate(tester);
      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();

      expect(find.byType(ListTile), findsNothing);
    });

    testWidgets('同じ名前は追加せず、既存のチェックも保つ', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布', category: '貴重品');
      await checkItem(tester, '財布');
      await tester.pump();

      await openTemplate(tester);
      expect(find.textContaining('すでにある 1 個は追加しません'), findsOneWidget);
      await tester.tap(find.text('追加する'));
      await tester.pumpAndSettle();

      expect(find.text('1 / $templateCount 個 完了'), findsOneWidget);
    });

    testWidgets('すべて追加済みなら確認を出さずに知らせる', (tester) async {
      await startApp(tester);
      await openTemplate(tester);
      await tester.tap(find.text('追加する'));
      await tester.pumpAndSettle();

      await openTemplate(tester);

      expect(
        find.text('「$domesticTemplateName」の持ち物はすべて追加済みです'),
        findsOneWidget,
      );
      expect(find.text('追加する'), findsNothing);
    });
  });

  testWidgets('長押しで別のカテゴリの2番目に落とすと、カテゴリと順番が変わる', (tester) async {
    await startApp(tester);
    await addItem(tester, '現金', category: '貴重品');
    await addItem(tester, '着替え', category: '衣類');
    await addItem(tester, '下着', category: '衣類');

    // 現金を、衣類の「着替え」と「下着」の間まで下げる。
    // 現金の中心を「着替え」の中心まで動かすと、現金の下端が「着替え」の
    // 半分を越えるので、「着替え」の後ろに入る。
    final from = tester.getCenter(find.text('現金')).dy;
    final to = tester.getCenter(find.text('着替え')).dy;
    await longPressDrag(tester, '現金', to - from);

    expectInOrder(tester, ['衣類', '着替え', '現金', '下着']);
    // 貴重品には持ち物がなくなったので、見出しも消える。
    expect(find.text('貴重品'), findsNothing);
    expect(find.text('0 / 3'), findsOneWidget);
  });

  testWidgets('項目の行には並び替えのつまみ（═）を表示しない', (tester) async {
    await startApp(tester);
    await addItem(tester, '財布', category: '貴重品');

    expect(find.byIcon(Icons.drag_handle), findsNothing);
  });

  testWidgets('名前を長押ししたままドラッグすると、並び替えられる', (tester) async {
    await startApp(tester);
    await addItem(tester, '財布', category: '貴重品');
    await addItem(tester, '現金', category: '貴重品');

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('現金')),
    );
    // 長押しと判定されるまで待ってから動かす。
    await tester.pump(longPressDragDelay + const Duration(milliseconds: 50));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expectInOrder(tester, ['貴重品', '現金', '財布']);
    // 長押しは編集にならない。
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('少し押してすぐ動かしたときは、並び替えにならない', (tester) async {
    await startApp(tester);
    await addItem(tester, '財布', category: '貴重品');
    await addItem(tester, '現金', category: '貴重品');

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('現金')),
    );
    // 0.3秒だけ押してから動かす（スクロールしようとしたときの動き）。
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expectInOrder(tester, ['貴重品', '財布', '現金']);
  });

  group('メニュー', () {
    Future<void> openDrawer(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
    }

    Future<void> openFromDrawer(WidgetTester tester, String label) async {
      await openDrawer(tester);
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    Future<void> enterName(
      WidgetTester tester,
      String name,
      String confirm,
    ) async {
      await tester.enterText(find.byType(TextField), name);
      await tester.tap(find.text(confirm));
      await tester.pumpAndSettle();
    }

    Future<void> chooseMenuOf(
      WidgetTester tester,
      Finder row,
      String tooltip,
      String action,
    ) async {
      await tester.tap(
        find.descendant(of: row, matching: find.byTooltip(tooltip)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }

    testWidgets('リストを長押しで並び替えられ、表示中のリストは変わらない', (tester) async {
      await startApp(tester);
      for (final name in ['沖縄旅行', '北海道旅行']) {
        await openFromDrawer(tester, '新しいリスト');
        await enterName(tester, name, '作成');
      }
      await openDrawer(tester);
      // 一番下の「北海道旅行」を、一番上へ動かす。メニューは開いたまま。
      final list = find.byType(Drawer);
      Finder inDrawer(String text) =>
          find.descendant(of: list, matching: find.text(text));
      double top(String text) => tester.getTopLeft(inDrawer(text)).dy;
      final gesture = await tester.startGesture(
        tester.getCenter(inDrawer('北海道旅行')),
      );
      await tester.pump(longPressDragDelay + const Duration(milliseconds: 50));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(0, -13));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(top('北海道旅行'), lessThan(top('持ち物リスト')));
      expect(top('持ち物リスト'), lessThan(top('沖縄旅行')));
      expect(
        tester
            .widget<ListTile>(
              find.ancestor(
                of: inDrawer('北海道旅行'),
                matching: find.byType(ListTile),
              ),
            )
            .selected,
        isTrue,
      );

      // 短いタップでは、今までどおり表示を切り替える。
      await tester.tap(inDrawer('沖縄旅行'));
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsNothing);
      expect(find.text('沖縄旅行'), findsOneWidget);
    });

    testWidgets('メニューの下にバージョンを表示する', (tester) async {
      await startApp(tester);
      await openDrawer(tester);

      // テストでは日付を渡さないので「開発版」になる。
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('app-version')),
        100,
      );
      expect(find.text('Ver.開発版'), findsOneWidget);
    });

    testWidgets('チェックリストを作って切り替えられる', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布');

      await openFromDrawer(tester, '新しいリスト');
      await enterName(tester, '北海道旅行', '作成');

      expect(checklistTitle('北海道旅行'), findsOneWidget);
      expect(find.textContaining('持ち物はまだありません'), findsOneWidget);

      await openFromDrawer(tester, '持ち物リスト');
      expect(checklistTitle('持ち物リスト'), findsOneWidget);
      expect(find.text('財布'), findsOneWidget);
    });

    testWidgets('テンプレートから新しいチェックリストを作れ、元のリストは変わらない', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布');

      await openFromDrawer(tester, 'テンプレから新しいリスト');
      await tester.tap(find.textContaining('長野スキー'));
      await tester.pumpAndSettle();
      // 名前の欄には「日付 テンプレート名」が入っている。
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, endsWith(' 長野スキー'));
      await enterName(tester, '家族でスキー', '作成');

      final ski = sampleTemplates.firstWhere((t) => t.name == '長野スキー');
      final count = ski.items.values.expand((names) => names).length;
      expect(checklistTitle('家族でスキー'), findsOneWidget);
      expect(find.text('0 / $count 個 完了'), findsOneWidget);

      await openFromDrawer(tester, '持ち物リスト');
      expect(checklistTitle('持ち物リスト'), findsOneWidget);
      expect(find.text('財布'), findsOneWidget);
      expect(find.text('0 / 1 個 完了'), findsOneWidget);
    });

    testWidgets('「テンプレから新しいリスト」をキャンセルすると、チェックリストは増えない', (tester) async {
      await startApp(tester);

      await openFromDrawer(tester, 'テンプレから新しいリスト');
      await tester.tap(find.textContaining('長野スキー'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();

      expect(checklistTitle('持ち物リスト'), findsOneWidget);
      await openDrawer(tester);
      expect(find.byTooltip('チェックリストのメニュー'), findsOneWidget);
    });

    testWidgets('チェックリストをテンプレートとして保存でき、同じ名前は断る', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布', category: '貴重品');
      await addItem(tester, 'タオル', category: '洗面用具');
      await checkItem(tester, '財布');
      await tester.pump();

      // 名前の欄には、チェックリストの名前が入っている。
      await tapScreenMenu(tester, 'テンプレートとして保存');
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, '持ち物リスト');

      await enterName(tester, '国内旅行', '保存');
      expect(find.text('同じ名前のテンプレートがあります'), findsOneWidget);
      await enterName(tester, '日帰り', '保存');
      expect(find.text('テンプレート「日帰り」を作りました（2 個）'), findsOneWidget);
      // お知らせが消えるのを待つ（下の行に重なって押せないため）。
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await openFromDrawer(tester, 'テンプレートの編集');
      final row = find.widgetWithText(ListTile, '日帰り');
      await tester.scrollUntilVisible(row, 200);
      // 一覧の最後まで動かし、右下の＋ボタンに重ならないようにする。
      await tester.drag(
        find.byType(ReorderableListView),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await openTemplateContents(tester, '日帰り');
      await tester.pumpAndSettle();
      expectInOrder(tester, ['貴重品', '財布', '洗面用具', 'タオル']);
    });

    testWidgets('持ち物がないときは、テンプレートとして保存できない', (tester) async {
      await startApp(tester);
      await tester.tap(find.byTooltip('その他の操作'));
      await tester.pumpAndSettle();

      final item = tester.widget<PopupMenuItem<Object?>>(
        find.ancestor(
          of: find.text('テンプレートとして保存'),
          matching: find.byWidgetPredicate((widget) => widget is PopupMenuItem),
        ),
      );
      expect(item.enabled, isFalse);
    });

    testWidgets('チェックリストの名前を変えられ、削除すると別のリストになる', (tester) async {
      await startApp(tester);
      await openFromDrawer(tester, '新しいリスト');
      await enterName(tester, '出張', '作成');

      await openDrawer(tester);
      await chooseMenuOf(
        tester,
        find.widgetWithText(ListTile, '出張'),
        'チェックリストのメニュー',
        '名前を変更',
      );
      await enterName(tester, '大阪出張', '保存');
      expect(checklistTitle('大阪出張'), findsOneWidget);

      await openDrawer(tester);
      await chooseMenuOf(
        tester,
        find.widgetWithText(ListTile, '大阪出張'),
        'チェックリストのメニュー',
        '削除',
      );
      await tester.tap(find.text('削除する'));
      await tester.pumpAndSettle();
      expect(checklistTitle('持ち物リスト'), findsOneWidget);
    });

    testWidgets('カテゴリを追加すると、持ち物の追加で選べる', (tester) async {
      await startApp(tester);

      await openFromDrawer(tester, 'カテゴリの編集');
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await enterName(tester, '書類', '追加');
      await tester.pageBack();
      await tester.pumpAndSettle();

      await addItem(tester, '航空券', category: '書類');
      expectInOrder(tester, ['書類', '航空券']);
    });

    testWidgets('カテゴリを追加するときに色を選べ、あとから色を変えられる', (tester) async {
      await startApp(tester);
      await openFromDrawer(tester, 'カテゴリの編集');

      // 追加するときに「赤」を選ぶ。
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.bySemanticsLabel('色 赤'));
      await tester.tap(find.bySemanticsLabel('色 赤'));
      await tester.pumpAndSettle();
      await enterName(tester, '書類', '追加');
      // 追加したカテゴリは下のほうにあるので、見えるところまでスクロールする。
      await tester.dragUntilVisible(
        find.text('書類'),
        find.byType(Scrollable).first,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();

      CategoryColorDot dotOf(String name) {
        return tester.widget<CategoryColorDot>(
          find.descendant(
            of: find.widgetWithText(ListTile, name),
            matching: find.byType(CategoryColorDot),
          ),
        );
      }

      Color dotColorOf(String name) => dotOf(name).colors.background;

      expect(dotColorOf('書類'), categoryColorTable['red']!.color);
      expect(dotOf('書類').hasOutline, isTrue);

      // 色の丸をタップして「青」に変え、線を外す。
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(ListTile, '書類'),
          matching: find.byTooltip('色を変更'),
        ),
      );
      await tester.pumpAndSettle();
      // 色は系統ごとの囲みに分かれている。
      for (final group in CategoryColorGroup.values) {
        expect(find.text(group.label), findsOneWidget);
      }
      // 1つの系統の色は、折り返さず1列に並ぶ。
      expect(
        tester.getCenter(find.bySemanticsLabel('色 白')).dy,
        moreOrLessEquals(tester.getCenter(find.bySemanticsLabel('色 黒')).dy),
      );
      await tester.ensureVisible(find.bySemanticsLabel('色 青'));
      await tester.tap(find.bySemanticsLabel('色 青'));
      await tester.ensureVisible(find.text('丸に線を付ける'));
      await tester.tap(find.text('丸に線を付ける'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('決定'));
      await tester.pumpAndSettle();

      expect(dotColorOf('書類'), categoryColorTable['blue']!.color);
      expect(dotOf('書類').hasOutline, isFalse);
    });

    testWidgets('色の丸は、線ありなら細い線を付け、線なしならどの色にも付けない', (tester) async {
      final palette = categoryPaletteOf(AppDesign.byId(AppDesignId.simple));
      for (final colors in palette.values) {
        for (final hasOutline in [true, false]) {
          await tester.pumpWidget(
            Center(
              child: CategoryColorDot(colors: colors, hasOutline: hasOutline),
            ),
          );
          final box = tester.widget<Container>(find.byType(Container));
          final border = (box.decoration! as BoxDecoration).border;
          expect(border?.top.width, hasOutline ? 1 : null);
        }
      }
    });

    testWidgets('同じ名前のカテゴリは追加できない', (tester) async {
      await startApp(tester);
      await openFromDrawer(tester, 'カテゴリの編集');

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await enterName(tester, '衣類', '追加');

      expect(find.text('同じ名前のカテゴリがあります'), findsOneWidget);
    });

    testWidgets('カテゴリ名をタップして直接変更でき、同じ名前は断る', (tester) async {
      await startApp(tester);
      await addItem(tester, '着替え', category: '衣類');
      await openFromDrawer(tester, 'カテゴリの編集');

      await renameInline(tester, '衣類', '貴重品');
      expect(find.text('「貴重品」というカテゴリはすでにあります'), findsOneWidget);
      expect(find.text('衣類'), findsOneWidget);

      await renameInline(tester, '衣類', '服');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expectInOrder(tester, ['服', '着替え']);
    });

    testWidgets('カテゴリは長押しで並び替えられ、つまみ（═）は表示しない', (tester) async {
      await startApp(tester);
      await openFromDrawer(tester, 'カテゴリの編集');
      expect(find.byIcon(Icons.drag_handle), findsNothing);

      // 衣類を貴重品の上へ。
      final from = tester.getCenter(find.text('衣類')).dy;
      final to = tester.getCenter(find.text('貴重品')).dy - 10;
      await longPressDrag(tester, '衣類', to - from);

      expectInOrder(tester, ['衣類', '貴重品', '洗面用具']);
    });

    testWidgets('テンプレート名をタップして直接変更でき、行の他の場所で中身を開く', (tester) async {
      await startApp(tester);
      await openFromDrawer(tester, 'テンプレートの編集');

      await renameInline(tester, domesticTemplateName, '国内（2泊）');
      expect(find.text('国内（2泊）'), findsOneWidget);
      // 名前のタップでは、中身の画面は開かない。
      expect(find.widgetWithText(AppBar, 'テンプレートの編集'), findsOneWidget);

      await tester.tap(find.text('21 個'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, '国内（2泊）'), findsOneWidget);
    });

    testWidgets('テンプレートは長押しで並び替えられる', (tester) async {
      await startApp(tester);
      await openFromDrawer(tester, 'テンプレートの編集');
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await enterName(tester, '温泉旅行', '作成');
      await tester.pageBack();
      await tester.pumpAndSettle();

      final from = tester.getCenter(find.text('温泉旅行')).dy;
      final to = tester.getCenter(find.text(domesticTemplateName)).dy - 10;
      await longPressDrag(tester, '温泉旅行', to - from);

      expectInOrder(tester, ['温泉旅行', domesticTemplateName]);
    });

    testWidgets('カテゴリを選んで削除すると、持ち物は「未分類」に移る', (tester) async {
      await startApp(tester);
      await addItem(tester, '着替え', category: '衣類');

      await openFromDrawer(tester, 'カテゴリの編集');
      expect(find.byIcon(Icons.more_vert), findsOneWidget); // 右上の「⋮」だけ
      await startSelecting(tester, '選択（削除）');
      await tester.tap(find.text('衣類'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, '削除'));
      await tester.pumpAndSettle();
      expect(find.textContaining('「未分類」に移ります'), findsOneWidget);
      await tester.tap(find.text('削除する'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expectInOrder(tester, ['未分類', '着替え']);
      expect(find.text('衣類'), findsNothing);
    });

    testWidgets('「未分類」は選択できない', (tester) async {
      await startApp(tester);
      await openFromDrawer(tester, 'カテゴリの編集');
      await startSelecting(tester, '選択（削除）');

      await tester.scrollUntilVisible(find.text('未分類'), 200);
      await tester.tap(find.text('未分類'));
      await tester.pump();
      expect(find.text('0 件選択'), findsOneWidget);

      await tester.tap(find.text('すべて選択'));
      await tester.pump();
      // 「未分類」以外の、テンプレートのカテゴリがすべて選ばれる。
      final count = {
        for (final sample in sampleTemplates) ...sample.items.keys,
      }.length;
      expect(find.text('$count 件選択'), findsOneWidget);
    });

    testWidgets('テンプレートを選んで削除できる', (tester) async {
      await startApp(tester);
      await openFromDrawer(tester, 'テンプレートの編集');
      await startSelecting(tester, '選択（削除）');

      // 選択モードでは、行をタップしても中身の画面は開かない。
      await tester.tap(find.text(domesticTemplateName));
      await tester.pump();
      expect(find.text('1 件選択'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, '削除'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('削除する'));
      await tester.pumpAndSettle();
      expect(find.text(domesticTemplateName), findsNothing);
      expect(find.text('長野スキー'), findsOneWidget);

      // 残りもすべて選んで削除する。
      await startSelecting(tester, '選択（削除）');
      await tester.tap(find.text('すべて選択'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, '削除'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('削除する'));
      await tester.pumpAndSettle();

      expect(find.textContaining('テンプレートはまだありません'), findsOneWidget);
    });

    testWidgets('テンプレートを作って中身を入れ、選んで追加できる', (tester) async {
      await startApp(tester);

      await openFromDrawer(tester, 'テンプレートの編集');
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await enterName(tester, '温泉旅行', '作成');
      // 作成すると、そのテンプレートの編集画面が開く。
      expect(find.widgetWithText(AppBar, '温泉旅行'), findsOneWidget);
      await addItem(tester, 'パスポート', category: '貴重品');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tapScreenMenu(tester, 'テンプレートから追加');
      await tester.pumpAndSettle();
      await tester.tap(find.text('温泉旅行（1 個）'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('追加する'));
      await tester.pumpAndSettle();

      expectInOrder(tester, ['貴重品', 'パスポート']);
      expect(find.text('0 / 1 個 完了'), findsOneWidget);
    });

    testWidgets('「国内旅行」の名前と中身を変えられる', (tester) async {
      await startApp(tester);

      await openFromDrawer(tester, 'テンプレートの編集');
      await openTemplateContents(tester, domesticTemplateName);
      await tester.pumpAndSettle();
      await tapScreenMenu(tester, 'テンプレート名を変更');
      await tester.pumpAndSettle();
      await enterName(tester, '国内（1泊）', '保存');
      await startSelecting(tester, '選択（削除・カテゴリ変更）');
      await tester.tap(find.text('財布'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, '削除'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('削除する'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tapScreenMenu(tester, 'テンプレートから追加');
      await tester.pumpAndSettle();
      // 財布を削除したので、1個減っている。
      final count = domesticTemplateItems.values
          .expand((names) => names)
          .length;
      await tester.tap(find.text('国内（1泊）（${count - 1} 個）'));
      await tester.pumpAndSettle();
      expect(find.text('「国内（1泊）」テンプレート'), findsOneWidget);
      // 追加内容の確認ダイアログの中を見る。
      final dialog = find.byType(AlertDialog);
      expect(
        find.descendant(of: dialog, matching: find.textContaining('現金')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialog, matching: find.textContaining('財布')),
        findsNothing,
      );
    });
    testWidgets('テンプレートの持ち物も、スワイプで削除して元に戻せる', (tester) async {
      await startApp(tester);

      await openFromDrawer(tester, 'テンプレートの編集');
      await openTemplateContents(tester, domesticTemplateName);
      await tester.pumpAndSettle();

      await tester.drag(find.text('財布'), const Offset(-250, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '削除').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('財布'), findsNothing);

      await tester.tap(find.text('元に戻す'));
      await tester.pumpAndSettle();
      expect(find.text('財布'), findsOneWidget);
    });
  });

  testWidgets('再起動しても持ち物、カテゴリ、チェックが残る', (tester) async {
    await startApp(tester);
    await addItem(tester, 'タオル', category: '洗面用具');
    await checkItem(tester, 'タオル');
    await tester.pumpAndSettle();

    // 画面を一度破棄してから、アプリを起動し直す。
    await tester.pumpWidget(const SizedBox());
    await startApp(tester);

    expectInOrder(tester, ['洗面用具', 'タオル']);
    expect(find.text('1 / 1 個 完了'), findsOneWidget);
  });
}
