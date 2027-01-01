import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/app_design_id.dart';
import '../models/app_shape_id.dart';
import '../theme/app_design.dart';
import '../theme/app_theme.dart';
import '../theme/category_colors.dart';
import '../widgets/grouped_item_list.dart';

/// アプリ全体の形と色を、別々に選ぶ画面。タップすると、すぐに全画面へ適用して保存する。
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
              const _SectionTitle('形'),
              Row(
                children: [
                  for (final shape in AppShapeId.values)
                    Expanded(
                      child: _ShapeOption(
                        key: ValueKey('shape-${shape.name}'),
                        shape: shape,
                        selected: shape == store.shapeId,
                        onTap: () => store.setShape(shape),
                      ),
                    ),
                ],
              ),
              const _SectionTitle('色'),
              for (final group in AppDesignGroup.values) ...[
                _GroupTitle(group.label),
                ..._buildRows(group),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// [group] のデザインを、2つずつ横に並べる。
  List<Widget> _buildRows(AppDesignGroup group) {
    Widget option(AppDesignId id) => _DesignOption(
      key: ValueKey('design-${id.name}'),
      id: id,
      shape: store.shapeId,
      selected: id == store.designId,
      onTap: () => store.setDesign(id),
    );
    final ids = AppDesignId.values.where((id) => id.group == group).toList();
    return [
      for (var i = 0; i < ids.length; i += 2)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: option(ids[i])),
            Expanded(
              child: i + 1 < ids.length
                  ? option(ids[i + 1])
                  : const SizedBox.shrink(),
            ),
          ],
        ),
    ];
  }
}

/// 色の系統（「青系」など）の見出し。
class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
    child: Text(
      text,
      style: TextStyle(
        color: AppDesign.of(context).secondary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// 「形」「色」の見出し。
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 18, 6, 6),
      child: Text(
        text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// 形1つ分のボタン。形の絵と名前を縦に並べる。
class _ShapeOption extends StatelessWidget {
  const _ShapeOption({
    super.key,
    required this.shape,
    required this.selected,
    required this.onTap,
  });

  final AppShapeId shape;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    final radius = switch (shape) {
      AppShapeId.auto => null,
      AppShapeId.square => 0.0,
      AppShapeId.rounded => 6.0,
      AppShapeId.round => 11.0,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: design.card,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: selected ? design.ink : design.separator,
              width: selected ? 3 : 1,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                children: [
                  if (radius == null)
                    Icon(Icons.auto_awesome, size: 22, color: design.cardInk)
                  else
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        border: Border.all(color: design.cardInk, width: 2),
                        borderRadius: BorderRadius.circular(radius),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    shape.label,
                    style: TextStyle(color: design.cardInk, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// デザイン1つ分の、見本と名前。
class _DesignOption extends StatelessWidget {
  const _DesignOption({
    super.key,
    required this.id,
    required this.shape,
    required this.selected,
    required this.onTap,
  });

  final AppDesignId id;
  final AppShapeId shape;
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
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? design.ink : design.separator,
                    width: selected ? 3 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  // 見本の中はタップできず、読み上げもしない。
                  child: ExcludeSemantics(
                    child: IgnorePointer(
                      // 実際の大きさで並べてから、枠の幅に合わせて縮める。
                      child: FittedBox(
                        fit: BoxFit.fitWidth,
                        child: SizedBox(
                          width: 230,
                          child: Theme(
                            data: appThemeOf(id, shape),
                            child: const _DesignPreview(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    selected ? Icons.check_circle : Icons.circle_outlined,
                    size: 20,
                    color: selected ? design.ink : design.secondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          id.label,
                          style: const TextStyle(
                            fontSize: 15,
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
                    color: design.cardSecondary,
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
