import 'dart:async';

import 'package:flutter/material.dart';

import 'data/app_store.dart';
import 'screens/checklist_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const PackingChecklistApp());
}

/// アプリ全体の設定。データ（AppStore）を作り、画面に渡す。
class PackingChecklistApp extends StatefulWidget {
  const PackingChecklistApp({super.key});

  @override
  State<PackingChecklistApp> createState() => _PackingChecklistAppState();
}

class _PackingChecklistAppState extends State<PackingChecklistApp>
    with WidgetsBindingObserver {
  final AppStore _store = AppStore();

  /// アプリを開いたまま日付が変わったことに気付くための、1分ごとの確認。
  late final Timer _dateTimer;

  @override
  void initState() {
    super.initState();
    _store.load();
    WidgetsBinding.instance.addObserver(this);
    _dateTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _store.checkDate(),
    );
  }

  /// ほかのアプリやタブから戻ったとき、日付が変わっていないかをすぐに確かめる。
  /// 裏にある間は、タイマーが止まることがあるため。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _store.checkDate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dateTimer.cancel();
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // デザインを変えたときに、すべての画面の見た目を切り替える。
    return ListenableBuilder(
      listenable: _store,
      child: ChecklistScreen(store: _store),
      builder: (context, home) => MaterialApp(
        title: '持ち物チェック',
        debugShowCheckedModeBanner: false,
        theme: appThemeOf(_store.designId, _store.shapeId),
        themeAnimationStyle: AnimationStyle.noAnimation,
        home: home,
      ),
    );
  }
}
