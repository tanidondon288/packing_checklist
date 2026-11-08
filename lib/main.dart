import 'package:flutter/material.dart';

import 'data/app_store.dart';
import 'screens/checklist_screen.dart';

void main() {
  runApp(const PackingChecklistApp());
}

/// アプリ全体の設定。データ（AppStore）を作り、画面に渡す。
class PackingChecklistApp extends StatefulWidget {
  const PackingChecklistApp({super.key});

  @override
  State<PackingChecklistApp> createState() => _PackingChecklistAppState();
}

class _PackingChecklistAppState extends State<PackingChecklistApp> {
  final AppStore _store = AppStore();

  @override
  void initState() {
    super.initState();
    _store.load();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '持ち物チェック',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: ChecklistScreen(store: _store),
    );
  }
}
