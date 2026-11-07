import 'package:flutter/material.dart';

import 'screens/checklist_screen.dart';

void main() {
  runApp(const PackingChecklistApp());
}

/// アプリ全体の設定。
class PackingChecklistApp extends StatelessWidget {
  const PackingChecklistApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '持ち物チェック',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const ChecklistScreen(),
    );
  }
}
