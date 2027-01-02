import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/checklist.dart';
import '../models/trip_review.dart';
import '../theme/app_design.dart';
import '../widgets/grouped_item_list.dart';
import '../widgets/name_dialog.dart';
import 'review_edit_screen.dart';
import 'review_reflect_screen.dart';

/// 行の「⋮」メニューの選択肢。
enum _ReviewAction { edit, reflect, delete }

/// 振り返りの記録の一覧画面。新しい記録から順に並べる。
class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({super.key, required this.store});

  final AppStore store;

  void _open(BuildContext context, Widget screen) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => screen));
  }

  void _edit(BuildContext context, TripReview review) {
    _open(
      context,
      ReviewEditScreen(
        store: store,
        checklist: store.checklists
            .where((checklist) => checklist.id == review.checklistId)
            .firstOrNull,
        review: review,
      ),
    );
  }

  Future<void> _delete(BuildContext context, TripReview review) async {
    final confirmed = await confirmAction(
      context,
      title: '記録の削除',
      message: '「${review.name}」の振り返りの記録を削除します。元に戻せません。よろしいですか？',
      confirmLabel: '削除する',
    );
    if (confirmed) store.deleteReview(review);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('振り返りの記録')),
        body: DesignBackground(
          child: store.reviews.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      '振り返りの記録はまだありません。\n'
                      'チェックリストの右上の「⋮」→「旅行を振り返る」で記録できます。',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.only(top: 8, bottom: 32),
                  children: [
                    for (final review in store.reviews)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: CardSegment(
                          isFirst: true,
                          isLast: true,
                          child: _buildReview(context, review),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildReview(BuildContext context, TripReview review) {
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 4, 12),
      titleAlignment: ListTileTitleAlignment.top,
      title: Text(
        review.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildItems(context, '使わなかった物', review.unused),
          _buildItems(context, '足りなかった物', review.missing),
        ],
      ),
      onTap: () => _edit(context, review),
      trailing: PopupMenuButton<_ReviewAction>(
        tooltip: '記録のメニュー',
        onSelected: (action) {
          switch (action) {
            case _ReviewAction.edit:
              _edit(context, review);
            case _ReviewAction.reflect:
              _open(context, ReviewReflectScreen(store: store, review: review));
            case _ReviewAction.delete:
              _delete(context, review);
          }
        },
        itemBuilder: (context) => [
          const PopupMenuItem(value: _ReviewAction.edit, child: Text('直す')),
          PopupMenuItem(
            value: _ReviewAction.reflect,
            enabled:
                store.templatesOf(ChecklistKind.packing).isNotEmpty &&
                (review.unused.isNotEmpty || review.missing.isNotEmpty),
            child: const Text('テンプレートに反映'),
          ),
          const PopupMenuItem(value: _ReviewAction.delete, child: Text('削除')),
        ],
      ),
    );
  }

  Widget _buildItems(
    BuildContext context,
    String title,
    List<ReviewItem> items,
  ) {
    final design = AppDesign.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$title　${items.length} 個',
            style: TextStyle(fontSize: 12, color: design.cardSecondary),
          ),
          Text(
            items.isEmpty ? 'なし' : items.map((item) => item.name).join('、'),
            style: TextStyle(fontSize: 15, color: design.cardInk),
          ),
        ],
      ),
    );
  }
}
