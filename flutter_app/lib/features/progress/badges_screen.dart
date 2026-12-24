import 'package:flutter/material.dart';

import '../onboarding/onboarding.dart';

import '../../app/i18n.dart';
import '../../core/progress/achievements.dart';
import '../../ui/pro_widgets.dart';
import '../../ui/tokens.dart';
import '../../ui/widgets.dart';
import 'badge_emblem.dart';
import 'badge_sheet.dart';
import 'progress_data.dart';

class BadgesScreen extends StatelessWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.rp;
    final d = progressDataOf(context);
    final pro = context.isPro;
    final total = d.snap.totalBadges;
    final count = d.snap.badgeCount;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, rpBottomPad(context)),
      child: Column(
        key: const ValueKey('badge-grid'),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(context.tr('نشان‌های من', 'My badges'), style: rpText(RpType.titleL, weight: 800, color: p.text)),
              ),
              const HelpButton('badges'),
            ],
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.emoji_events_outlined, size: 24, color: p.goldInk),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.tr('نشان‌های دریافت‌شده', 'Badges earned'),
                        style: rpText(RpType.body, weight: 700, color: p.text),
                      ),
                    ),
                    Text(
                      context.tr('${context.n(count)} از ${context.n(total)}', '$count of $total'),
                      key: const ValueKey('badge-count'),
                      style: rpText(RpType.body, weight: 800, color: p.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                RpProgressBar(value: total == 0 ? 0 : count / total, colors: [p.primary, p.primary2], height: 7),
              ],
            ),
          ),
          for (final cat in badgeCategories) _Group(cat, d.statuses.where((s) => s.def.cat == cat.id).toList(), pro),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.cat, this.items, this.pro);
  final BadgeCategory cat;
  final List<AchStatus> items;
  final bool pro;

  @override
  Widget build(BuildContext context) {
    final p = context.rp;
    final earned = items.where((s) => s.unlocked).length;
    return Column(
      children: [
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr(cat.nameFa, cat.nameEn),
                key: ValueKey('group-${cat.id}'),
                style: rpText(RpType.bodyL, weight: 800, color: p.text),
              ),
            ),
            Text(
              '${context.n(earned)} / ${context.n(items.length)}',
              textDirection: TextDirection.ltr,
              style: rpText(RpType.label, weight: 700, color: p.muted),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
              final columns = constraints.maxWidth >= 640 && scale <= 1.1
                  ? 8
                  : constraints.maxWidth >= 300 && scale <= 1.15
                  ? 4
                  : constraints.maxWidth >= 260 && scale <= 1.4
                  ? 3
                  : 2;
              return Wrap(
                runSpacing: 18,
                children: [for (final item in items) SizedBox(width: constraints.maxWidth / columns, child: _Tile(item, pro))],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final AchStatus s;
  final bool pro;
  const _Tile(this.s, this.pro);
  @override
  Widget build(BuildContext context) {
    final p = context.rp;
    return Semantics(
      value: s.unlocked ? context.tr('دریافت شده', 'Earned') : progressText(context, s),
      button: true,
      child: InkWell(
        key: ValueKey('badge-${s.def.id}'),
        borderRadius: BorderRadius.circular(RpRadius.md),
        onTap: () => showBadgeSheet(context, s.def.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 3),
          child: Column(
            children: [
              BadgeEmblem(def: s.def, state: s.state, ratio: s.ratio, size: 56, premium: pro && s.unlocked),
              const SizedBox(height: 6),
              Text(
                achName(context, s.def),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: rpText(RpType.label, weight: 700, color: s.unlocked ? p.text : p.muted, height: 1.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
