import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:packing_checklist/main.dart';

void main() {
  testWidgets('一覧を表示し、チェックすると完了数が増える', (WidgetTester tester) async {
    await tester.pumpWidget(const PackingChecklistApp());

    expect(find.text('財布'), findsOneWidget);
    expect(find.text('歯ブラシ'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNWidgets(5));
    expect(find.text('1 / 5 個 完了'), findsOneWidget);

    await tester.tap(find.text('充電器'));
    await tester.pump();

    expect(find.text('2 / 5 個 完了'), findsOneWidget);
  });
}
