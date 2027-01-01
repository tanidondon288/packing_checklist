import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:packing_checklist/data/app_store.dart';
import 'package:packing_checklist/data/template_improvements.dart';
import 'package:packing_checklist/models/packing_template.dart';
import 'package:packing_checklist/models/trip_review.dart';
import 'package:packing_checklist/screens/templates_screen.dart';
import 'package:packing_checklist/theme/app_theme.dart';

typedef Trip = ({List<String> unused, List<String> missing, List<String> own});

/// 「財布・パジャマ・常備薬」のテンプレートで、[trips]（古い順）のとおりに旅行を記録する。
Future<(AppStore, PackingTemplate)> storeWith(List<Trip> trips) async {
  SharedPreferences.setMockInitialValues({});
  final store = AppStore();
  await store.load();
  final template = store.addTemplate('週末旅行');
  for (final name in ['財布', 'パジャマ', '常備薬']) {
    store.addTemplateItem(template, name, store.defaultCategoryId);
  }
  List<ReviewItem> items(List<String> names) => [
    for (final name in names)
      ReviewItem(name: name, categoryId: store.defaultCategoryId),
  ];
  for (final (index, trip) in trips.indexed) {
    final list = store.addChecklistFromTemplate('旅行${index + 1}', template);
    for (final name in trip.own) {
      store.addItem(name, store.defaultCategoryId);
    }
    store.saveReview(
      list,
      unused: items(trip.unused),
      missing: items(trip.missing),
    );
  }
  return (store, template);
}

Future<(AppStore, PackingTemplate)> sampleStore() => storeWith([
  (unused: ['パジャマ', '常備薬'], missing: ['延長コード'], own: ['エコバッグ']),
  (unused: ['パジャマ'], missing: ['延長コード'], own: ['エコバッグ']),
  (unused: ['パジャマ', '常備薬'], missing: ['耳栓'], own: ['エコバッグ', '本']),
]);

List<String> removals(TemplateImprovements improvements) => [
  for (final i in improvements.toRemove) '${i.name} ${i.unusedCount}',
];

/// 名前、足りなかった回数、自分で追加した回数。
List<String> additions(TemplateImprovements improvements) => [
  for (final i in improvements.toAdd)
    '${i.name} ${i.missingCount} ${i.ownCount}',
];

List<String> namesIn(PackingTemplate template) =>
    template.items.map((item) => item.name).toList();

Future<AppStore> reload() async {
  await pumpEventQueue();
  final store = AppStore();
  await store.load();
  return store;
}

void main() {
  group('見直しの計算', () {
    test('2回以上の記録がある物だけを、回数の多い順に出す', () async {
      final (store, template) = await sampleStore();
      final improvements = store.improvementsOf(template);
      expect(improvements.tripCount, 3);
      expect(removals(improvements), ['パジャマ 3', '常備薬 2']);
      expect(additions(improvements), ['エコバッグ 0 3', '延長コード 2 0']);
      // ほかのテンプレートの見直しには出さない。
      for (final other in store.templates.where((t) => t != template)) {
        expect(store.improvementsOf(other).isEmpty, isTrue);
      }
    });

    test('使わなかった記録と足りなかった記録の、新しいほうに合わせる', () async {
      final (store, template) = await storeWith([
        (unused: ['財布'], missing: ['耳栓'], own: []),
        (unused: ['財布'], missing: ['耳栓'], own: []),
        (unused: ['耳栓'], missing: ['財布'], own: ['耳栓']),
      ]);
      expect(store.improvementsOf(template).isEmpty, isTrue);
    });

    test('自分で追加しても使わなかった物は、足す候補にしない', () async {
      final (store, template) = await storeWith([
        (unused: ['本'], missing: [], own: ['本']),
        (unused: ['本'], missing: [], own: ['本']),
      ]);
      expect(store.improvementsOf(template).isEmpty, isTrue);
    });

    test('1回の足りなかったと1回の自分で追加したは、合わせて2回とは数えない', () async {
      final (store, template) = await storeWith([
        (unused: [], missing: ['耳栓'], own: []),
        (unused: [], missing: [], own: ['耳栓']),
      ]);
      expect(store.improvementsOf(template).isEmpty, isTrue);
    });

    test('あとから追加したテンプレートの旅行としても数え、その持ち物は自分で追加した物にしない', () async {
      final (store, template) = await storeWith([]);
      final beach = store.addTemplate('海');
      store.addTemplateItem(beach, '水着', store.defaultCategoryId);
      for (var i = 0; i < 2; i++) {
        final list = store.addChecklistFromTemplate('旅行', template);
        store.addTemplateItems(beach, store.newItemsFromTemplate(beach));
        store.saveReview(
          list,
          unused: [ReviewItem(name: '水着', categoryId: store.defaultCategoryId)],
          missing: [],
        );
      }
      expect(removals(store.improvementsOf(beach)), ['水着 2']);
      expect(store.improvementsOf(template).tripCount, 2);
      expect(store.improvementsOf(template).isEmpty, isTrue);
    });

    test('チェックリストを削除しても、保存し直しても、記録は残る', () async {
      final (store, template) = await sampleStore();
      for (final list in store.checklists.toList()) {
        store.deleteChecklist(list);
      }
      final reloaded = await reload();
      final improvements = reloaded.improvementsOf(
        reloaded.templates.firstWhere((t) => t.id == template.id),
      );
      expect(removals(improvements), ['パジャマ 3', '常備薬 2']);
      expect(additions(improvements), ['エコバッグ 0 3', '延長コード 2 0']);
    });

    test('古い振り返りは、残っているチェックリストから推測して使う', () async {
      final (store, template) = await sampleStore();
      await pumpEventQueue();
      // 新しい項目を消して、前の版で保存したデータと同じ形にする。
      final preferences = await SharedPreferences.getInstance();
      final key = preferences.getKeys().firstWhere(
        (key) => preferences.get(key).toString().contains('週末旅行'),
      );
      final json =
          jsonDecode(preferences.getString(key)!) as Map<String, dynamic>;
      for (final list in json['checklists'] as List<dynamic>) {
        (list as Map<String, dynamic>).remove('templateIds');
      }
      for (final review in json['reviews'] as List<dynamic>) {
        (review as Map<String, dynamic>)
          ..remove('templateIds')
          ..remove('ownItems');
      }
      await preferences.setString(key, jsonEncode(json));

      final old = AppStore();
      await old.load();
      final oldTemplate = old.templates.firstWhere((t) => t.id == template.id);
      expect(old.reviews.first.templateIds, isNull);
      expect(removals(old.improvementsOf(oldTemplate)), ['パジャマ 3', '常備薬 2']);
      expect(additions(old.improvementsOf(oldTemplate)), [
        'エコバッグ 0 3',
        '延長コード 2 0',
      ]);

      // チェックリストを消した旅行は、もう分からないので数えない。
      old.deleteChecklist(old.checklists.last);
      expect(old.improvementsOf(oldTemplate).tripCount, 2);
    });
  });

  group('見直しの反映', () {
    test('外す・足す・今のままを反映し、元に戻せる', () async {
      final (store, template) = await sampleStore();
      final improvements = store.improvementsOf(template);
      final undo = store.applyImprovements(
        template,
        remove: [improvements.toRemove[0]],
        keep: [improvements.toRemove[1]],
        add: [improvements.toAdd[0]],
        skip: [improvements.toAdd[1]],
      );
      expect(namesIn(template), ['財布', '常備薬', 'エコバッグ']);
      expect(store.improvementsOf(template).isEmpty, isTrue);

      // 「今のまま」は、読み込み直しても覚えている。
      final reloaded = await reload();
      final saved = reloaded.templates.firstWhere((t) => t.id == template.id);
      expect(reloaded.improvementsOf(saved).isEmpty, isTrue);

      undo();
      expect(namesIn(template), ['財布', 'パジャマ', '常備薬']);
      expect(store.improvementsOf(template).length, 4);
    });

    test('自分で追加した物のカテゴリを削除すると、未分類で足す', () async {
      final (store, template) = await storeWith([]);
      final category = store.addCategory('買い物');
      for (var i = 0; i < 2; i++) {
        final list = store.addChecklistFromTemplate('旅行', template);
        store.addItem('エコバッグ', category.id);
        store.saveReview(list, unused: [], missing: []);
      }
      expect(
        store.improvementsOf(template).toAdd.single.categoryId,
        category.id,
      );
      store.deleteCategories([category]);
      expect(
        store.improvementsOf(template).toAdd.single.categoryId,
        store.defaultCategoryId,
      );
    });
  });

  group('見直しの画面', () {
    Future<(AppStore, PackingTemplate)> openTemplates(
      WidgetTester tester, {
      Size size = const Size(375, 812),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final (store, template) = await sampleStore();
      await tester.pumpWidget(
        ListenableBuilder(
          listenable: store,
          builder: (context, _) => MaterialApp(
            theme: appThemeOf(store.designId),
            home: TemplatesScreen(store: store),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (store, template);
    }

    Future<void> tapText(WidgetTester tester, String text, [int at = 0]) async {
      final finder = find.text(text).at(at);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('一覧のボタンから選んで反映し、元に戻せる', (tester) async {
      final (_, template) = await openTemplates(tester);
      // 見直しのあるテンプレートだけに出す。
      expect(find.textContaining('見直し '), findsOneWidget);
      await tapText(tester, '見直し 4件');
      expect(find.text('「週末旅行」の見直し'), findsOneWidget);
      expect(find.text('3回中3回 使わなかった'), findsOneWidget);
      expect(find.text('3回中2回 足りなかった'), findsOneWidget);
      expect(find.text('3回中3回 自分で追加した'), findsOneWidget);

      await tapText(tester, 'テンプレートに反映');
      expect(find.text('先に、どれかを選んでください。'), findsOneWidget);

      await tapText(tester, '外す');
      // 同じ物では、あとから選んだほうだけが残る。もう一度押すと選択をやめる。
      await tapText(tester, '今のまま');
      expect(find.text('外す 0件・足す 0件・今のまま 1件を選んでいます。'), findsOneWidget);
      await tapText(tester, '今のまま');
      await tapText(tester, '外す');
      await tapText(tester, '今のまま', 1);
      await tapText(tester, '足す');
      expect(find.text('外す 1件・足す 1件・今のまま 1件を選んでいます。'), findsOneWidget);
      await tapText(tester, 'テンプレートに反映');

      expect(find.text('見直し 1件'), findsOneWidget);
      expect(namesIn(template), ['財布', '常備薬', 'エコバッグ']);
      await tapText(tester, '元に戻す');
      expect(find.text('見直し 4件'), findsOneWidget);
      expect(namesIn(template), ['財布', 'パジャマ', '常備薬']);
    });

    testWidgets('小さい画面でもはみ出さない', (tester) async {
      await openTemplates(tester, size: const Size(320, 480));
      await tester.scrollUntilVisible(find.text('見直し 4件'), 100);
      await tapText(tester, '見直し 4件');
      expect(tester.takeException(), isNull);
      expect(find.text('テンプレートに反映'), findsOneWidget);
    });
  });
}
