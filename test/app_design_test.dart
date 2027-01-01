import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/app_store.dart';
import 'package:packing_checklist/main.dart';
import 'package:packing_checklist/models/app_design_id.dart';
import 'package:packing_checklist/models/app_shape_id.dart';
import 'package:packing_checklist/screens/checklist_screen.dart';
import 'package:packing_checklist/screens/design_screen.dart';
import 'package:packing_checklist/theme/app_design.dart';
import 'package:packing_checklist/theme/app_theme.dart';
import 'package:packing_checklist/theme/category_colors.dart';

/// 2色の明るさの比。4.5 以上が、文字の読みやすさの目安。
double contrast(Color a, Color b) {
  final la = a.computeLuminance() + 0.05;
  final lb = b.computeLuminance() + 0.05;
  return la > lb ? la / lb : lb / la;
}

Future<void> startApp(WidgetTester tester) async {
  // iPhone と同じくらいの大きさの画面にする。
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const PackingChecklistApp());
  await tester.pumpAndSettle();
}

Future<void> chooseDesign(WidgetTester tester, AppDesignId id) async {
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
  await tester.tap(find.text('デザインの変更'));
  await tester.pumpAndSettle();
  final option = find.text(id.label);
  await tester.scrollUntilVisible(
    option,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  await tester.tap(option);
  await tester.pumpAndSettle();
  await tester.pageBack();
  await tester.pumpAndSettle();
}

AppDesign currentDesign(WidgetTester tester) =>
    AppDesign.of(tester.element(find.byType(ChecklistScreen)));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('知らないデザイン名や、デザインのない古いデータでは「シンプル」になる', () {
    expect(AppDesignId.fromName(null), AppDesignId.simple);
    expect(AppDesignId.fromName('unknown'), AppDesignId.simple);
    expect(AppDesignId.fromName('dark'), AppDesignId.dark);
  });

  test('デザインは系統ごとにまとまって並び、どの系統にも4つ以上ある', () {
    final groups = AppDesignId.values.map((id) => id.group).toList();
    final order = [
      for (var i = 0; i < groups.length; i++)
        if (i == 0 || groups[i] != groups[i - 1]) groups[i],
    ];
    expect(order, AppDesignGroup.values);
    for (final group in AppDesignGroup.values) {
      expect(groups.where((g) => g == group).length, greaterThanOrEqualTo(4));
    }
  });

  test('選んだデザインを保存し、読み込み直しても残る', () async {
    final store = AppStore();
    await store.load();
    expect(store.designId, AppDesignId.simple);
    store.setDesign(AppDesignId.note);
    await pumpEventQueue();

    final reloaded = AppStore();
    await reloaded.load();
    expect(reloaded.designId, AppDesignId.note);
  });

  test('選んだ形を保存し、形のない古いデータでは「おまかせ」になる', () async {
    expect(AppShapeId.fromName(null), AppShapeId.auto);
    expect(AppShapeId.fromName('unknown'), AppShapeId.auto);

    final store = AppStore();
    await store.load();
    expect(store.shapeId, AppShapeId.auto);
    store.setShape(AppShapeId.square);
    await pumpEventQueue();

    final reloaded = AppStore();
    await reloaded.load();
    expect(reloaded.shapeId, AppShapeId.square);
    expect(reloaded.designId, AppDesignId.simple);
  });

  testWidgets('形を選ぶと、色を変えずにチェックボックスなどの形だけが変わる', (tester) async {
    await startApp(tester);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('デザインの変更'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('四角'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    final design = currentDesign(tester);
    final original = AppDesign.byId(AppDesignId.simple);
    expect(design.checkboxShape, const RoundedRectangleBorder());
    expect(design.cardRadius, 0);
    expect(design.background, original.background);
    expect(design.checkFill, original.checkFill);
  });

  testWidgets('すべての色と形の組み合わせで、見本を表示できる', (tester) async {
    final store = AppStore();
    await store.load();
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final shape in AppShapeId.values) {
      store.setShape(shape);
      for (final id in AppDesignId.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: appThemeOf(id, shape),
            themeAnimationStyle: AnimationStyle.noAnimation,
            home: DesignScreen(store: store),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$id $shape');
      }
    }
    // 囲み線や左の線は、形を変えても残る。
    final pop = AppDesign.byId(AppDesignId.pop, AppShapeId.square);
    expect(pop.fabShape.side.width, 2);
    expect(pop.frame, isNotNull);
    expect(
      AppDesign.byId(AppDesignId.marine, AppShapeId.round).stripe,
      isNotNull,
    );
  });

  for (final id in AppDesignId.values) {
    test('${id.label}: 文字とカテゴリの色が読みやすい', () {
      final design = AppDesign.byId(id);
      final pairs = {
        '文字': (design.ink, design.background),
        'カードの文字': (design.cardInk, design.card),
        'ボタンの文字': (design.primary, design.card),
        '塗りつぶしたボタンの文字': (design.onPrimary, design.primary),
        '＋ボタン': (design.onFab, design.fab),
        // 「シンプル」の補足の文字は、以前からの薄いグレーのままにする。
        if (id != AppDesignId.simple) ...{
          '補足': (design.secondary, design.background),
          'カードの補足': (design.cardSecondary, design.card),
          '進み具合0%': (design.progressColor(0), design.background),
          '進み具合50%': (design.progressColor(0.5), design.background),
          '完了': (design.complete, design.background),
        },
      };
      for (final MapEntry(:key, value: (a, b)) in pairs.entries) {
        expect(contrast(a, b), greaterThanOrEqualTo(4.5), reason: key);
      }

      final palette = categoryPaletteOf(design);
      expect(palette.keys, orderedEquals(categoryColorTable.keys));
      expect(palette.values.map((c) => c.background).toSet(), hasLength(72));
      for (final MapEntry(:key, value: colors) in palette.entries) {
        expect(
          contrast(colors.background, colors.foreground),
          greaterThanOrEqualTo(4.5),
          reason: key,
        );
      }
    });

    testWidgets('${id.label}: 選ぶとすぐに適用され、主な画面を表示できる', (tester) async {
      await startApp(tester);
      await chooseDesign(tester, id);
      expect(currentDesign(tester), same(AppDesign.byId(id)));

      // テンプレートから追加して、一覧を表示する。
      await tester.tap(find.byTooltip('その他の操作'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('テンプレートから追加'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('持ち物を追加'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '傘');
      await tester.tap(find.text('追加'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

      for (final screen in ['カテゴリの編集', 'テンプレートの編集']) {
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();
        await tester.tap(find.text(screen));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });
  }
}
