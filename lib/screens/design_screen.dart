import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/app_design_id.dart';
import '../theme/app_design.dart';
import '../theme/app_theme.dart';
import '../theme/category_colors.dart';
import '../widgets/grouped_item_list.dart';

/// アプリ全体のデザインを選ぶ画面。タップすると、すぐに全画面へ適用して保存する。
class DesignScreen extends StatelessWidget {
  const DesignScreen({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('デザインの変更')),
        body: DesignBackground(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 32),
            children: [
              const Text('タップすると、すぐに切り替わります。'),
              for (final id in AppDesignId.values)
                _DesignOption(
                  key: ValueKey('design-${id.name}'),
                  id: id,
                  selected: id == store.designId,
                  onTap: () => store.setDesign(id),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// デザイン1つ分の、名前と見本。
class _DesignOption extends StatelessWidget {
  const _DesignOption({
    super.key,
    required this.id,
    required this.selected,
    required this.onTap,
  });

  final AppDesignId id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    selected ? Icons.check_circle : Icons.circle_outlined,
                    color: selected ? design.primary : design.secondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          id.label,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          id.description,
                          style: TextStyle(
                            color: design.secondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? design.primary : design.separator,
                    width: selected ? 3 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  // 見本の中はタップできず、読み上げもしない。
                  child: ExcludeSemantics(
                    child: IgnorePointer(
                      child: Theme(
                        data: appThemeOf(id),
                        child: const _DesignPreview(),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// デザインの見本。実際のチェックリストと同じ部品を並べる。
class _DesignPreview extends StatelessWidget {
  const _DesignPreview();

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);

    Widget row(String name, {required bool checked, required bool isFirst}) {
      return CardSegment(
        isFirst: isFirst,
        isLast: !isFirst,
        child: ListTile(
          contentPadding: const EdgeInsets.only(left: 4),
          leading: Checkbox(value: checked, onChanged: (_) {}),
          title: Text(
            name,
            style: checked
                ? TextStyle(
                    decoration: TextDecoration.lineThrough,
                    color: design.secondary,
                  )
                : null,
          ),
        ),
      );
    }

    return Material(
      color: design.background,
      child: DesignBackground(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            children: [
              CategoryHeader(
                name: '貴重品',
                colors: categoryPaletteOf(design)['coral']!,
                trailing: '1 / 2',
              ),
              row('財布', checked: true, isFirst: true),
              row('スマホ', checked: false, isFirst: false),
            ],
          ),
        ),
      ),
    );
  }
}
