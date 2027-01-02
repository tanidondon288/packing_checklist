import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/checklist.dart';
import '../models/packing_item.dart';
import '../models/trip_review.dart';
import '../theme/app_design.dart';
import '../theme/app_theme.dart';
import '../widgets/grouped_item_list.dart';
import '../widgets/name_dialog.dart';
import 'review_reflect_screen.dart';

/// 旅行の振り返りを入力する画面。
///
/// 使わなかった物は、チェックリストの持ち物からタップで選ぶ（チェックの有無は問わない）。足りなかった物は名前を書いて足す。
/// 保存すると、テンプレートへの反映画面に進む。
class ReviewEditScreen extends StatefulWidget {
  const ReviewEditScreen({
    super.key,
    required this.store,
    required this.checklist,
    required this.review,
  }) : assert(checklist != null || review != null);

  final AppStore store;

  /// 振り返るチェックリスト。削除済みのときは null。
  final Checklist? checklist;

  /// 直す振り返り。初めて振り返るときは null。
  final TripReview? review;

  @override
  State<ReviewEditScreen> createState() => _ReviewEditScreenState();
}

class _ReviewEditScreenState extends State<ReviewEditScreen> {
  AppStore get _store => widget.store;

  /// 使わなかった物の候補。
  late final List<ReviewItem> _candidates;

  /// [_candidates] のうち、チェックリストにあるものと、そのチェックの有無。
  final Map<ReviewItem, bool> _isChecked = {};

  /// [_candidates] のうち、使わなかった物として選んだもの。
  late final Set<ReviewItem> _unused;

  late final List<ReviewItem> _missing = [...?widget.review?.missing];

  final TextEditingController _nameController = TextEditingController();
  late String _categoryId = _store.defaultCategoryId;
  String? _errorText;

  /// まだ保存していない変更があれば true。
  bool _isDirty = false;

  @override
  void initState() {
    super.initState();
    final savedUnused = widget.review?.unused ?? const <ReviewItem>[];
    for (final item in widget.checklist?.items ?? const <PackingItem>[]) {
      final candidate = ReviewItem(
        name: item.name,
        categoryId: item.categoryId,
      );
      _isChecked[candidate] = item.isChecked;
    }
    _candidates = _isChecked.keys.toList();
    // 保存したあとにチェックリストから削除した物も、選んだまま残す。
    final names = _candidates.map((item) => item.name).toSet();
    _candidates.addAll(savedUnused.where((item) => !names.contains(item.name)));
    final unusedNames = savedUnused.map((item) => item.name).toSet();
    _unused = _candidates
        .where((item) => unusedNames.contains(item.name))
        .toSet();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _toggleUnused(ReviewItem item) {
    setState(() {
      if (!_unused.remove(item)) _unused.add(item);
      _isDirty = true;
    });
  }

  /// 入力欄の物を、足りなかった物に加える。加えられなければエラーを出して false を返す。
  bool _addMissing() {
    final name = _nameController.text.trim();
    final error = name.isEmpty
        ? '名前を入力してください'
        : _missing.any((item) => item.name == name)
        ? '同じ物がすでにあります'
        : null;
    setState(() {
      _errorText = error;
      if (error != null) return;
      _missing.add(ReviewItem(name: name, categoryId: _categoryId));
      _nameController.clear();
      _isDirty = true;
    });
    return error == null;
  }

  void _save() {
    // 「追加」を押し忘れて入力欄に残っている物も、一緒に保存する。
    if (_nameController.text.trim().isNotEmpty && !_addMissing()) return;

    final unused = _candidates.where(_unused.contains).toList();
    final missing = List.of(_missing);
    final checklist = widget.checklist;
    final TripReview review;
    if (checklist != null) {
      review = _store.saveReview(checklist, unused: unused, missing: missing);
    } else {
      review = widget.review!;
      _store.updateReview(review, unused: unused, missing: missing);
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('振り返りを保存しました'), persist: false),
      );
    final hasItems = unused.isNotEmpty || missing.isNotEmpty;
    if (!hasItems || _store.templatesOf(ChecklistKind.packing).isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (context) => ReviewReflectScreen(
          store: _store,
          review: review,
          cancelLabel: 'あとで',
        ),
      ),
    );
  }

  Future<void> _confirmDiscard() async {
    final discard = await confirmAction(
      context,
      title: '保存していません',
      message: '入力した内容を保存せずに戻ります。よろしいですか？',
      confirmLabel: '保存せずに戻る',
    );
    if (!discard || !mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    final note = TextStyle(color: design.secondary, fontSize: 13);
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('旅行の振り返り')),
        body: DesignBackground(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Text(
                  widget.checklist?.name ?? widget.review!.name,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: design.ink,
                  ),
                ),
              ),
              const ReviewSectionTitle('使わなかった物'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  _candidates.isEmpty
                      ? '選べる持ち物がありません。'
                      : 'チェックリストの持ち物から、タップで選びます。「✓」は、チェックを付けた物です。',
                  style: note,
                ),
              ),
              ..._buildCandidates(),
              const ReviewSectionTitle('足りなかった物'),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text('持って行けばよかった物を書きます。', style: note),
              ),
              for (final item in _missing)
                CardSegment(
                  isFirst: item == _missing.first,
                  isLast: false,
                  dividerIndent: 16,
                  child: ListTile(
                    title: Text(item.name),
                    subtitle: Text(_categoryName(item.categoryId)),
                    trailing: IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: '「${item.name}」を取り消す',
                      onPressed: () => setState(() {
                        _missing.remove(item);
                        _isDirty = true;
                      }),
                    ),
                  ),
                ),
              CardSegment(
                isFirst: _missing.isEmpty,
                isLast: true,
                child: _buildAddForm(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 0),
                child: FilledButton(
                  onPressed: _save,
                  child: const Text('振り返りを保存'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _categoryName(String id) =>
      _store.categories.firstWhere((category) => category.id == id).name;

  List<Widget> _buildCandidates() {
    final design = AppDesign.of(context);
    final widgets = <Widget>[];
    for (final category in _store.categories) {
      final items = _candidates
          .where((item) => item.categoryId == category.id)
          .toList();
      if (items.isEmpty) continue;
      widgets.add(
        CategoryHeader(
          name: category.name,
          colors: categoryColorsOf(
            category,
            design: design,
            categories: _store.categories,
            defaultCategoryId: _store.defaultCategoryId,
          ),
        ),
      );
      for (final item in items) {
        final selected = _unused.contains(item);
        widgets.add(
          CardSegment(
            isFirst: item == items.first,
            isLast: item == items.last,
            dividerIndent: 16,
            child: Semantics(
              selected: selected,
              child: ListTile(
                title: _buildCandidateName(item),
                trailing: ReviewMark('使わなかった', width: 100, selected: selected),
                onTap: () => _toggleUnused(item),
              ),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  /// 候補の名前。チェックを付けた物には「✓」を、付けていない物には「チェックなし」を添える。
  Widget _buildCandidateName(ReviewItem item) {
    final design = AppDesign.of(context);
    final isChecked = _isChecked[item];
    return Row(
      children: [
        SizedBox(
          width: 28,
          child: isChecked == true
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: Icon(
                    Icons.check,
                    size: 20,
                    color: design.primary,
                    semanticLabel: 'チェックあり',
                  ),
                )
              : null,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: isChecked == false
                    ? TextStyle(color: design.cardSecondary)
                    : null,
              ),
              if (isChecked == false)
                Text(
                  'チェックなし',
                  style: TextStyle(fontSize: 11, color: design.cardSecondary),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAddForm() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: '足りなかった物の名前',
              errorText: _errorText,
            ),
            onChanged: (_) {
              if (!_isDirty || _errorText != null) {
                setState(() {
                  _isDirty = true;
                  _errorText = null;
                });
              }
            },
            onSubmitted: (_) => _addMissing(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButton<String>(
                  key: const ValueKey('missing-category'),
                  value: _categoryId,
                  isExpanded: true,
                  dropdownColor: AppDesign.of(context).card,
                  items: [
                    for (final category in _store.categories)
                      DropdownMenuItem(
                        value: category.id,
                        child: Text(
                          category.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (id) => setState(() => _categoryId = id!),
                ),
              ),
              const SizedBox(width: 12),
              // 幅は固定にする。Web 版では、日本語フォントの読み込み前に測った幅だと文字が切れるため。
              SizedBox(
                width: 104,
                child: OutlinedButton(
                  onPressed: _addMissing,
                  child: const Text('追加'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 振り返りの画面の、区切りの見出し。
class ReviewSectionTitle extends StatelessWidget {
  const ReviewSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: AppDesign.of(context).ink,
      ),
    ),
  );
}

/// 行の右に出す「使わなかった」「外す」などの印。選ぶと塗りつぶす。
class ReviewMark extends StatelessWidget {
  const ReviewMark(
    this.label, {
    super.key,
    required this.width,
    required this.selected,
  });

  final String label;

  /// 幅は固定にする。Web 版では、日本語フォントの読み込み前に測った幅だと文字が切れるため。
  final double width;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final design = AppDesign.of(context);
    return Container(
      width: width,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? design.primary : null,
        borderRadius: BorderRadius.circular(design.labelRadius),
        border: Border.all(color: selected ? design.primary : design.outline),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          fontSize: 12,
          color: selected ? design.onPrimary : design.cardSecondary,
        ),
      ),
    );
  }
}
