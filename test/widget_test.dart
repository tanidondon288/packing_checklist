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

/// ＋ボタンから持ち物を1件追加する。
Future<void> addItem(WidgetTester tester, String name) async {
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), name);
  await tester.tap(find.text('追加'));
  await tester.pumpAndSettle();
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

  testWidgets('削除した持ち物を元の位置に戻せる', (tester) async {
    await startApp(tester);
    await addItem(tester, '財布');
    await addItem(tester, '充電器');

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(CheckboxListTile, '財布'), findsNothing);

    await tester.tap(find.text('元に戻す'));
    await tester.pumpAndSettle();
    final names = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .map((tile) => (tile.title! as Text).data);
    expect(names, ['財布', '充電器']);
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

  group('国内旅行テンプレート', () {
    final templateCount = domesticTemplateNames.length;

    Future<void> openTemplate(WidgetTester tester) async {
      await tester.tap(find.text('テンプレート'));
      await tester.pumpAndSettle();
    }

    test('テンプレートに同じ名前が重複していない', () {
      expect(domesticTemplateNames.toSet().length, templateCount);
    });

    testWidgets('確認してから一括で追加する', (tester) async {
      await startApp(tester);

      await openTemplate(tester);
      await tester.tap(find.text('追加する'));
      await tester.pumpAndSettle();

      expect(find.text('0 / $templateCount 個 完了'), findsOneWidget);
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
      await addItem(tester, '財布');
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

      expect(find.text('テンプレートの持ち物はすべて追加済みです'), findsOneWidget);
      expect(find.text('追加する'), findsNothing);
    });

    testWidgets('一括追加した内容も再起動後に残る', (tester) async {
      await startApp(tester);
      await openTemplate(tester);
      await tester.tap(find.text('追加する'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox());
      await startApp(tester);

      expect(find.text('0 / $templateCount 個 完了'), findsOneWidget);
    });
  });

  testWidgets('再起動しても追加とチェックの状態が残る', (tester) async {
    await startApp(tester);
    await addItem(tester, '財布');
    await tester.tap(find.text('財布'));
    await tester.pumpAndSettle();

    // 画面を一度破棄してから、アプリを起動し直す。
    await tester.pumpWidget(const SizedBox());
    await startApp(tester);

    expect(find.text('財布'), findsOneWidget);
    expect(find.text('1 / 1 個 完了'), findsOneWidget);
  });
}
