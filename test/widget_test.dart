import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
