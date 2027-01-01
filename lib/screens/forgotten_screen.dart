import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../data/forgotten_ranking.dart';
import '../theme/app_design.dart';
import '../widgets/grouped_item_list.dart';

/// 忘れやすい物のランキング画面。
///
/// 振り返りの記録から、忘れた回数の多い順に10位まで並べる。行を押すと、忘れた旅行が開く。
class ForgottenScreen extends StatefulWidget {
  const ForgottenScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<ForgottenScreen> createState() => _ForgottenScreenState();
}

class _ForgottenScreenState extends State<ForgottenScreen> {
  /// 何位まで出すか。同じ順位の物は、すべて出す。
  static const int _lastRank = 10;

  late final List<ForgottenItem> _items = forgottenItemsOf(
    widget.store.reviews,
  ).where((item) => item.rank <= _lastRank).toList();

  /// 忘れた旅行を開いている物の名前。
  final Set<String> _openNames = {};

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    final note = TextStyle(color: design.secondary, fontSize: 13);
    return Scaffold(
      appBar: AppBar(title: const Text('忘れやすい物')),
      body: DesignBackground(
        child: _items.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    '忘れた物の記録はまだありません。\n'
                    'チェックリストの右上の「⋮」→「旅行を振り返る」で記録すると、ここに並びます。',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: design.secondary),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Text(
                      '振り返った旅行 ${widget.store.reviews.length}回分から数えています。',
                      style: note,
                    ),
                  ),
                  for (final item in _items)
                    CardSegment(
                      isFirst: item == _items.first,
                      isLast: item == _items.last,
                      dividerIndent: 16,
                      child: _buildItem(item),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Text(
                      '足りなかった：振り返りで記録した物\n'
                      'チェックなし：リストにあるのに、振り返りのときチェックがなかった物'
                      '（使わなかった物を除く）',
                      style: note,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildItem(ForgottenItem item) {
    final design = AppDesign.of(context);
    final isOpen = _openNames.contains(item.name);
    final small = TextStyle(color: design.cardSecondary, fontSize: 12);
    final reasons = [
      if (item.missingCount > 0) '足りなかった ${item.missingCount}回',
      if (item.uncheckedCount > 0) 'チェックなし ${item.uncheckedCount}回',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          expanded: isOpen,
          child: ListTile(
            contentPadding: const EdgeInsets.only(left: 16, right: 12),
            // 幅375のスマホでも、内訳が1行に収まるように詰める。
            horizontalTitleGap: 8,
            leading: _RankBadge(rank: item.rank),
            title: Text(item.name),
            subtitle: Text(reasons.join('・'), style: small),
            trailing: SizedBox(
              width: 58,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${item.count}回',
                    style: TextStyle(
                      color: design.cardInk,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    isOpen ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                    color: design.cardSecondary,
                  ),
                ],
              ),
            ),
            onTap: () => setState(() {
              if (!_openNames.remove(item.name)) _openNames.add(item.name);
            }),
          ),
        ),
        if (isOpen)
          Padding(
            padding: const EdgeInsets.fromLTRB(52, 0, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final trip in item.trips)
                  Text(
                    '${trip.tripName}：${trip.wasMissing ? '足りなかった' : 'チェックなし'}',
                    style: small.copyWith(height: 1.6),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 順位の丸い印。3位までは塗りつぶす。
class _RankBadge extends StatelessWidget {
  const _RankBadge({required this.rank});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    final isTop = rank <= 3;
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isTop ? design.primary : null,
        border: Border.all(color: isTop ? design.primary : design.outline),
      ),
      child: Text(
        '$rank',
        semanticsLabel: '$rank位',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: isTop ? design.onPrimary : design.cardInk,
        ),
      ),
    );
  }
}
