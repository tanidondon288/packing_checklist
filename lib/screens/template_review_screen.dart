import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../data/template_improvements.dart';
import '../models/packing_template.dart';
import '../theme/app_design.dart';
import '../widgets/grouped_item_list.dart';
import 'review_edit_screen.dart';

/// 旅行の記録から、テンプレートに入れておく物を見直す画面。
///
/// 1件ずつ「外す（足す）」か「今のまま」を選ぶ。「今のまま」にした物は、もう出さない。
class TemplateReviewScreen extends StatefulWidget {
  const TemplateReviewScreen({
    super.key,
    required this.store,
    required this.template,
  });

  final AppStore store;
  final PackingTemplate template;

  @override
  State<TemplateReviewScreen> createState() => _TemplateReviewScreenState();
}

class _TemplateReviewScreenState extends State<TemplateReviewScreen> {
  late final TemplateImprovements _improvements = widget.store.improvementsOf(
    widget.template,
  );

  /// 選んだ答え。true はテンプレートを変える、false は今のまま。
  /// 勝手に変わらないように、最初は何も選んでおかない。
  final Map<TemplateImprovement, bool> _answers = {};

  /// 何も選ばずに「テンプレートに反映」を押したら true。
  bool _needsSelection = false;

  void _answer(TemplateImprovement improvement, bool change) {
    setState(() {
      _needsSelection = false;
      if (_answers[improvement] == change) {
        _answers.remove(improvement);
      } else {
        _answers[improvement] = change;
      }
    });
  }

  List<TemplateImprovement> _answered(
    List<TemplateImprovement> improvements,
    bool change,
  ) => improvements.where((i) => _answers[i] == change).toList();

  String get _summary {
    final removeCount = _answered(_improvements.toRemove, true).length;
    final addCount = _answered(_improvements.toAdd, true).length;
    final keepCount = _answers.length - removeCount - addCount;
    return '外す $removeCount件・足す $addCount件・今のまま $keepCount件';
  }

  void _apply() {
    if (_answers.isEmpty) {
      setState(() => _needsSelection = true);
      return;
    }
    final summary = _summary;
    final undo = widget.store.applyImprovements(
      widget.template,
      remove: _answered(_improvements.toRemove, true),
      add: _answered(_improvements.toAdd, true),
      keep: _answered(_improvements.toRemove, false),
      skip: _answered(_improvements.toAdd, false),
    );
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('「${widget.template.name}」に反映しました（$summary）'),
          persist: false,
          action: SnackBarAction(label: '元に戻す', onPressed: undo),
        ),
      );
  }

  String get _message {
    if (_needsSelection) return '先に、どれかを選んでください。';
    if (_answers.isEmpty) {
      return '選ばなかった物は、次に開いたときもここに出ます。「今のまま」にした物は、もう出ません。';
    }
    return '$_summaryを選んでいます。';
  }

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    final trips = _improvements.tripCount;
    return Scaffold(
      appBar: AppBar(title: Text('「${widget.template.name}」の見直し')),
      body: DesignBackground(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Text(
                      'このテンプレートを使った旅行 $trips回分の記録から出しています。',
                      style: TextStyle(color: design.secondary, fontSize: 13),
                    ),
                  ),
                  ..._buildSection(
                    title: '外す？',
                    action: '外す',
                    improvements: _improvements.toRemove,
                    reasonOf: (i) => '$trips回中${i.unusedCount}回 使わなかった',
                  ),
                  ..._buildSection(
                    title: '足す？',
                    action: '足す',
                    improvements: _improvements.toAdd,
                    reasonOf: (i) => [
                      if (i.missingCount > 0)
                        '$trips回中${i.missingCount}回 足りなかった',
                      if (i.ownCount > 0) '$trips回中${i.ownCount}回 自分で追加した',
                    ].join('\n'),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _message,
                        style: TextStyle(color: design.ink, fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _apply,
                      child: const Text('テンプレートに反映'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 「外す？」「足す？」のどちらか。提案がなければ、見出しも出さない。
  List<Widget> _buildSection({
    required String title,
    required String action,
    required List<TemplateImprovement> improvements,
    required String Function(TemplateImprovement improvement) reasonOf,
  }) {
    if (improvements.isEmpty) return const [];
    final design = AppDesign.of(context);
    return [
      ReviewSectionTitle(title),
      for (final improvement in improvements)
        CardSegment(
          isFirst: improvement == improvements.first,
          isLast: improvement == improvements.last,
          dividerIndent: 16,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        improvement.name,
                        style: TextStyle(color: design.cardInk, fontSize: 16),
                      ),
                      Text(
                        reasonOf(improvement),
                        style: TextStyle(
                          color: design.cardSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildChoice(improvement, action, change: true, width: 52),
                _buildChoice(improvement, '今のまま', change: false, width: 72),
              ],
            ),
          ),
        ),
    ];
  }

  Widget _buildChoice(
    TemplateImprovement improvement,
    String label, {
    required bool change,
    required double width,
  }) {
    final selected = _answers[improvement] == change;
    void onTap() => _answer(improvement, change);
    return Semantics(
      button: true,
      selected: selected,
      label: '${improvement.name}：$label',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        // 印は小さくても、指で押しやすい高さにする。
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: ReviewMark(label, width: width, selected: selected),
        ),
      ),
    );
  }
}
