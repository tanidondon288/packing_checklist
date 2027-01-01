import 'package:flutter/material.dart';

import '../data/packing_suggestions.dart';
import '../theme/app_design.dart';

/// 振り返りからの提案があることを、チェックリストの上に知らせる囲み。
class SuggestionBanner extends StatelessWidget {
  const SuggestionBanner({
    super.key,
    required this.suggestions,
    required this.onOpen,
    required this.onDismiss,
  });

  final PackingSuggestions suggestions;
  final VoidCallback onOpen;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    final counts = [
      if (suggestions.toRemove.isNotEmpty)
        '外す？ ${suggestions.toRemove.length}件',
      if (suggestions.toAdd.isNotEmpty) '足す？ ${suggestions.toAdd.length}件',
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: design.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: design.primary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline, size: 20, color: design.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '振り返りからの提案が${suggestions.length}件あります',
                  style: TextStyle(
                    color: design.cardInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            counts.join('・'),
            style: TextStyle(color: design.cardSecondary, fontSize: 12),
          ),
          const SizedBox(height: 8),
          // 幅は半分ずつにする。Web 版では、日本語フォントの読み込み前に測った幅だと文字が切れるため。
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: onOpen,
                  child: const Text('見てみる'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: design.cardInk,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: onDismiss,
                  child: const Text('今回は見送る'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
