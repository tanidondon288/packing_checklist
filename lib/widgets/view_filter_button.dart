import 'package:flutter/material.dart';

import '../theme/app_design.dart';

/// 「すべて」と「未チェック」の表示を切り替えるボタン。ボタンには今の表示を出す。
class ViewFilterButton extends StatelessWidget {
  const ViewFilterButton({
    super.key,
    required this.showUncheckedOnly,
    required this.onPressed,
  });

  final bool showUncheckedOnly;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      // 幅は固定にする。文字の幅に合わせると、Web 版では日本語フォントの
      // 読み込み前に測った狭い幅のままになり、文字が切れるため。
      child: SizedBox(
        width: 128,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: design.cardInk,
            backgroundColor: design.card,
            side: BorderSide(color: design.frame ?? design.separator),
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          onPressed: onPressed,
          icon: Icon(
            showUncheckedOnly ? Icons.filter_alt : Icons.filter_alt_outlined,
            size: 18,
          ),
          label: Text(
            showUncheckedOnly ? '未チェック' : 'すべて',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
