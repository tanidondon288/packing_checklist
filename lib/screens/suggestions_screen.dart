import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../data/packing_suggestions.dart';
import '../models/checklist.dart';
import '../theme/app_design.dart';
import '../widgets/grouped_item_list.dart';
import 'review_edit_screen.dart';

/// 振り返りの記録から、外す物と足す物を選ぶ画面。
///
/// 選んだ物だけを [checklist] に反映する。テンプレートは変えない。
class SuggestionsScreen extends StatefulWidget {
  const SuggestionsScreen({
    super.key,
    required this.store,
    required this.checklist,
  });

  final AppStore store;
  final Checklist checklist;

  @override
  State<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends State<SuggestionsScreen> {
  late final PackingSuggestions _suggestions = widget.store.suggestionsOf(
    widget.checklist,
  );

  /// 選んだ提案。勝手に外れないように、最初は何も選んでおかない。
  final Set<PackingSuggestion> _selected = {};

  /// 何も選ばずに「リストに反映」を押したら true。
  bool _needsSelection = false;

  void _toggle(PackingSuggestion suggestion) {
    setState(() {
      _needsSelection = false;
      if (!_selected.remove(suggestion)) _selected.add(suggestion);
    });
  }

  void _apply() {
    if (_selected.isEmpty) {
      setState(() => _needsSelection = true);
      return;
    }
    final remove = _suggestions.toRemove.where(_selected.contains).toList();
    final add = _suggestions.toAdd.where(_selected.contains).toList();
    final undo = widget.store.applySuggestions(
      widget.checklist,
      remove: remove,
      add: add,
    );
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('リストに反映しました（外す ${remove.length}件・足す ${add.length}件）'),
          persist: false,
          action: SnackBarAction(label: '元に戻す', onPressed: undo),
        ),
      );
  }

  String get _message {
    if (_needsSelection) return '先に、外す物か足す物を選んでください。';
    if (_selected.isEmpty) return '外す・足すをタップして選びます。';
    final removeCount = _suggestions.toRemove.where(_selected.contains).length;
    final addCount = _suggestions.toAdd.where(_selected.contains).length;
    return '外す $removeCount件・足す $addCount件を選んでいます。';
  }

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('振り返りからの提案')),
      body: DesignBackground(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  ..._buildSection(
                    title: '外す？',
                    note: '前に使わなかった物で、今のリストにある物です。',
                    record: '使わなかった',
                    mark: '外す',
                    suggestions: _suggestions.toRemove,
                  ),
                  ..._buildSection(
                    title: '足す？',
                    note: '前に足りなかった物で、今のリストにない物です。',
                    record: '足りなかった',
                    mark: '足す',
                    suggestions: _suggestions.toAdd,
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
                      child: const Text('リストに反映'),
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
    required String note,
    required String record,
    required String mark,
    required List<PackingSuggestion> suggestions,
  }) {
    if (suggestions.isEmpty) return const [];
    final design = AppDesign.of(context);
    return [
      ReviewSectionTitle(title),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: Text(
          note,
          style: TextStyle(color: design.secondary, fontSize: 13),
        ),
      ),
      for (final suggestion in suggestions)
        CardSegment(
          isFirst: suggestion == suggestions.first,
          isLast: suggestion == suggestions.last,
          dividerIndent: 16,
          child: Semantics(
            selected: _selected.contains(suggestion),
            child: ListTile(
              title: Text(suggestion.name),
              subtitle: Text(
                '$record ${suggestion.count}回\n最近：${suggestion.latestTripName}',
                style: TextStyle(color: design.cardSecondary, fontSize: 12),
              ),
              trailing: ReviewMark(
                mark,
                width: 64,
                selected: _selected.contains(suggestion),
              ),
              onTap: () => _toggle(suggestion),
            ),
          ),
        ),
    ];
  }
}
