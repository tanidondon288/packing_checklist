import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/domestic_template.dart';
import 'package:packing_checklist/main.dart';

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

/// 持ち物の「⋮」メニューを開き、[action] を選ぶ。
Future<void> chooseItemMenu(
  WidgetTester tester,
  String itemName,
  String action,
) async {
  await tester.tap(
    find.descendant(
      of: find.widgetWithText(CheckboxListTile, itemName),
      matching: find.byTooltip('メニュー'),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(action));
  await tester.pumpAndSettle();
}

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

    await tester.tap(find.text('充電器'));
    await tester.pump();
    expect(find.text('1 / 2 個 完了'), findsOneWidget);
  });

  testWidgets('空欄や空白だけでは追加できない', (tester) async {
    await startApp(tester);

    await addItem(tester, '   ');

    expect(find.text('名前を入力してください'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNothing);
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
        .widgetList<ChoiceChip>(find.byType(ChoiceChip))
        .where((chip) => chip.selected)
        .map((chip) => (chip.label as Text).data);
    expect(selected, ['未分類']);

    await tester.enterText(find.byType(TextField), '現金');
    await tester.tap(find.text('追加'));
    await tester.pumpAndSettle();
    expectInOrder(tester, ['貴重品', '財布', '未分類', '現金']);
  });

  testWidgets('名前とカテゴリを編集でき、チェックは保たれる', (tester) async {
    await startApp(tester);
    await addItem(tester, 'タオル', category: 'その他');
    await tester.tap(find.text('タオル'));
    await tester.pump();

    await chooseItemMenu(tester, 'タオル', '編集');
    await tester.enterText(find.byType(TextField), 'バスタオル');
    await tester.tap(find.widgetWithText(ChoiceChip, '洗面用具'));
    await tester.pump();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expectInOrder(tester, ['洗面用具', 'バスタオル']);
    expect(find.text('その他'), findsNothing);
    expect(find.text('1 / 1 個 完了'), findsOneWidget);
  });

  testWidgets('カテゴリを変えた持ち物は、移動先の最後に並ぶ', (tester) async {
    await startApp(tester);
    await addItem(tester, '現金', category: '貴重品');
    await addItem(tester, '着替え', category: '衣類');
    await addItem(tester, '下着', category: '衣類');

    await chooseItemMenu(tester, '現金', '編集');
    await tester.tap(find.widgetWithText(ChoiceChip, '衣類'));
    await tester.pump();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expectInOrder(tester, ['衣類', '着替え', '下着', '現金']);
  });

  testWidgets('名前だけ変えたときは、並び順が変わらない', (tester) async {
    await startApp(tester);
    await addItem(tester, '着替え', category: '衣類');
    await addItem(tester, '下着', category: '衣類');

    await chooseItemMenu(tester, '着替え', '編集');
    await tester.enterText(find.byType(TextField), '着替え（2日分）');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expectInOrder(tester, ['着替え（2日分）', '下着']);
  });

  testWidgets('編集をキャンセルすると変わらない', (tester) async {
    await startApp(tester);
    await addItem(tester, 'タオル', category: 'その他');

    await chooseItemMenu(tester, 'タオル', '編集');
    await tester.enterText(find.byType(TextField), 'バスタオル');
    await tester.tap(find.text('キャンセル'));
    await tester.pumpAndSettle();

    expect(find.text('タオル'), findsOneWidget);
    expect(find.text('バスタオル'), findsNothing);
  });

  testWidgets('削除した持ち物を元の位置に戻せる', (tester) async {
    await startApp(tester);
    await addItem(tester, '財布', category: '貴重品');
    await addItem(tester, '現金', category: '貴重品');

    await chooseItemMenu(tester, '財布', '削除');
    expect(find.widgetWithText(CheckboxListTile, '財布'), findsNothing);

    await tester.tap(find.text('元に戻す'));
    await tester.pumpAndSettle();
    expectInOrder(tester, ['財布', '現金']);
  });

  testWidgets('一括解除は確認してからチェックを外す', (tester) async {
    await startApp(tester);
    await addItem(tester, '財布');
    await tester.tap(find.text('財布'));
    await tester.pump();

    await tester.tap(find.text('一括解除'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('キャンセル'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 1 個 完了'), findsOneWidget);

    await tester.tap(find.text('一括解除'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('解除する'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 1 個 完了'), findsOneWidget);
  });

  group('表示の切り替え', () {
    Future<void> showUncheckedOnly(WidgetTester tester) async {
      await tester.tap(find.text('未チェック'));
      await tester.pumpAndSettle();
    }

    testWidgets('未チェックのみにすると、チェック済みと空のカテゴリを隠す', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布', category: '貴重品');
      await addItem(tester, 'タオル', category: '洗面用具');
      await addItem(tester, '歯ブラシ', category: '洗面用具');
      await tester.tap(find.text('財布'));
      await tester.tap(find.text('タオル'));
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

      await tester.tap(find.text('すべて'));
      await tester.pumpAndSettle();
      expect(find.text('財布'), findsOneWidget);
      expect(find.text('タオル'), findsOneWidget);
    });

    testWidgets('未チェックのみでチェックすると消え、元に戻せる', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布', category: '貴重品');
      await showUncheckedOnly(tester);

      await tester.tap(find.text('財布'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(CheckboxListTile, '財布'), findsNothing);
      expect(find.text('未チェックのものはありません'), findsOneWidget);

      await tester.tap(find.text('元に戻す'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(CheckboxListTile, '財布'), findsOneWidget);
      expect(find.text('0 / 1 個 完了'), findsOneWidget);
    });

    testWidgets('表示の切り替えは再起動後も残る', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布');
      await tester.tap(find.text('財布'));
      await tester.pump();
      await showUncheckedOnly(tester);

      await tester.pumpWidget(const SizedBox());
      await startApp(tester);

      expect(find.widgetWithText(CheckboxListTile, '財布'), findsNothing);
      expect(find.text('1 / 1 個 完了'), findsOneWidget);
    });
  });

  group('国内旅行テンプレート', () {
    final templateCount = domesticTemplateItems.values.fold<int>(
      0,
      (sum, names) => sum + names.length,
    );

    Future<void> openTemplate(WidgetTester tester) async {
      await tester.tap(find.text('テンプレート'));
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

    testWidgets('キャンセルすると何も追加しない', (tester) async {
      await startApp(tester);

      await openTemplate(tester);
      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();

      expect(find.byType(CheckboxListTile), findsNothing);
    });

    testWidgets('同じ名前は追加せず、既存のチェックも保つ', (tester) async {
      await startApp(tester);
      await addItem(tester, '財布', category: '貴重品');
      await tester.tap(find.text('財布'));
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

  testWidgets('再起動しても持ち物、カテゴリ、チェックが残る', (tester) async {
    await startApp(tester);
    await addItem(tester, 'タオル', category: '洗面用具');
    await tester.tap(find.text('タオル'));
    await tester.pumpAndSettle();

    // 画面を一度破棄してから、アプリを起動し直す。
    await tester.pumpWidget(const SizedBox());
    await startApp(tester);

    expectInOrder(tester, ['洗面用具', 'タオル']);
    expect(find.text('1 / 1 個 完了'), findsOneWidget);
  });
}
