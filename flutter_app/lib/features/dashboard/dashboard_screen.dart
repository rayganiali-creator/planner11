// داشبورد: هدر، صحنه‌ی آواتار (روز/شب)، آمار، خلاصه‌ی امروز و عادت‌های امروز.
// فقط نمایش است؛ هر ثبت از AppActions می‌گذرد (همان منطقِ نسخه‌ی HTML).
import 'dart:async';
import '../onboarding/onboarding.dart';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../app/i18n.dart';
import '../../app/nav.dart';
import '../../core/analytics.dart';
import '../../core/calendar.dart';
import '../../core/date_fmt.dart';
import '../../core/doc.dart';
import '../../core/format.dart';
import '../../core/habits.dart';
import '../../core/smart.dart';
import '../../ui/pro_widgets.dart';
import '../../core/smart_extras.dart';
import '../../data/actions.dart';
import '../../data/app_store.dart';
import '../../ui/tokens.dart';
import '../../ui/priority_dot.dart';
import '../../ui/widgets.dart';
import '../challenges/challenges_sheet.dart';
import '../progress/profile_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Timer? _tick;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 20), (_) => setState(() => _now = DateTime.now()));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final actions = context.read<AppActions>();
    final p = context.rp;
    final night = context.rpBrightness == Brightness.dark;
    final fa = store.state['lang'] != 'en';
    final st = store.state;
    final now = actions.today;
    final iso = dateToISO(startOfDay(now));
    final stats = dayStats(st, iso);
    final complete = stats.total > 0 && stats.success == stats.total;
    final next = stats.unset == 0 ? null : applicableHabitsForISO(st, iso)
        .where((h) => habitSuccessOnISO(st, h, iso) == null).firstOrNull;
    final pct = stats.total == 0 ? 0.0 : stats.success / stats.total;
    return ListView(
      padding: EdgeInsets.fromLTRB(RpSpace.s4, RpSpace.s3, RpSpace.s4, rpBottomPad(context)),
      children: [
        _Header(text: clockText(DateTime(now.year, now.month, now.day, _now.hour, _now.minute), fa: fa, jalali: isJalali(st))),
        const SizedBox(height: RpSpace.s4),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              stops: const [0, .5, 1],
              colors: night
                  ? const [Color(0xFF202453), Color(0xFF383885), Color(0xFFAD84DE)]
                  : [Color.lerp(p.primary, const Color(0xFF4535AE), .74)!, const Color(0xFF6653D3), const Color(0xFFFFAE99)],
            ),
            boxShadow: [BoxShadow(color: p.primary.withValues(alpha: .16), blurRadius: 18, offset: const Offset(0, 7))],
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: pct),
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 750),
            curve: Curves.easeOutCubic,
            builder: (context, progress, child) => CustomPaint(
              painter: _DawnLandscape(night, progress),
              child: child,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 64),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(complete ? context.tr('آفرین، به هدفت رسیدی!', 'Great work today!') : context.tr('پیشرفت امروز', "Today's progress"), style: rpText(RpType.body, weight: 600, color: Colors.white)),
                    const SizedBox(height: 6),
                    Text(
                      stats.total == 0 ? context.tr('برای امروز عادتی نداری', 'No habits due today') :
                          context.tr('${context.n(stats.success)} از ${context.n(stats.total)} عادت انجام شد', '${stats.success} of ${stats.total} habits done'),
                      style: rpText(RpType.titleL, weight: 800, color: Colors.white),
                    ),
                    if (next != null && MediaQuery.sizeOf(context).height >= 760) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .22), borderRadius: BorderRadius.circular(12)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(LucideIcons.target, size: 14, color: Color(0xFF8BFFE0)),
                          const SizedBox(width: 6),
                          Flexible(child: Text(context.tr('بعدی: ${next['name']}', 'Next: ${next['name']}'), maxLines: 1, overflow: TextOverflow.ellipsis, style: rpText(RpType.label, weight: 600, color: Colors.white))),
                        ]),
                      ),
                    ],
                  ]),
                ),
                const SizedBox(width: 12),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: pct),
                  duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : RpMotion.slow,
                  curve: RpMotion.ease,
                  builder: (context, value, child) => RpRing(
                    value: value,
                    size: 82,
                    color: const Color(0xFF8BFFE0),
                    track: Colors.white24,
                    center: stats.total == 0 ? const Icon(LucideIcons.sun, color: Colors.white, size: 30) : FittedBox(child: Text(context.n('${(pct * 100).round()}%'), style: rpText(RpType.titleL, weight: 800, color: Colors.white))),
                  ),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: RpSpace.s4),
        const ProfileCard(),
        const SizedBox(height: RpSpace.s3),
        _HabitsProgress(state: st, now: now),
        const SizedBox(height: RpSpace.s3),
        _ChallengesCard(state: st),
        const SizedBox(height: RpSpace.s3),
        _SmartTeaser(state: st, now: now),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final String text;
  const _Header({required this.text});
  @override
  Widget build(BuildContext context) {
    final p = context.rp;
    final store = context.read<AppStore>();
    final dark = context.rpBrightness == Brightness.dark; // حالتِ مؤثر (سیستم هم لحاظ می‌شود)
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('روتین پلنر', 'Routine Planner'), style: rpText(RpType.titleL, weight: 800, color: p.text)),
          Text(text, style: rpText(RpType.label, weight: 500, color: p.muted)),
        ]),
      ),
      DecoratedBox(decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(15)), child: const HelpButton('home')),
      const SizedBox(width: 8),
      IconButton(
        style: IconButton.styleFrom(backgroundColor: p.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
        tooltip: context.tr('تم', 'Theme'),
        onPressed: () {
          store.state['theme'] = dark ? 'light' : 'dark';
          store.state['themeIntensity'] = dark ? 0 : 100; // کلیدِ سازگار با بکاپ
          store.save();
        },
        icon: Icon(dark ? LucideIcons.sun : LucideIcons.moon, color: p.text),
      ),
    ]);
  }
}

/// «چالش‌ها»: بخشِ کشویی؛ بسته فقط شمارِ فعال‌ها، باز: ردیف‌های پیشرفت + دکمه‌ی مدیریت.
class _ChallengesCard extends StatelessWidget {
  final Map state;
  const _ChallengesCard({required this.state});
  @override
  Widget build(BuildContext context) {
    final p = context.rp;
    final fa = context.isFa;
    final active = ((state['challenges'] as List?) ?? const []).whereType<Map>().where((c) => c['status'] == 'active' || c['status'] == 'pending_review').toList()
      ..sort((x, y) => ((y['createdAt'] as num?) ?? 0).compareTo((x['createdAt'] as num?) ?? 0));
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    return RpCollapsible(
      key: const ValueKey('home-challenges'),
      persistKey: 'homeChallenges',
      icon: LucideIcons.trophy,
      title: context.tr('چالش‌ها', 'Challenges'),
      summary: active.isEmpty ? context.tr('فعالی نیست', 'None active') : context.tr('${context.n(active.length)} فعال', '${active.length} active'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (active.isEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(context.tr('چالش فعالی نداری.', 'No active challenges.'), style: rpText(RpType.body, weight: 500, color: p.muted))),
        for (final c in active.take(5))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Builder(builder: (_) {
              double pct;
              String meta;
              final countish = c['kind'] == 'count' || c['kind'] == 'both';
              if (countish) {
                pct = (((c['progressCount'] as num?) ?? 0) / (c['targetCount'] as num)).clamp(0.0, 1.0).toDouble();
                meta = fa ? '${toPersianDigits(c['progressCount'] ?? 0)} از ${toPersianDigits(c['targetCount'])} ${c['unit'] ?? ''}' : '${c['progressCount'] ?? 0} / ${c['targetCount']} ${c['unit'] ?? ''}';
                if (c['kind'] == 'both' && c['deadlineAt'] is num) meta += ' · ${formatCountdown((c['deadlineAt'] as num).toInt() - nowMs, fa)}';
              } else {
                final remain = (c['deadlineAt'] as num).toInt() - nowMs;
                final total = (c['deadlineAt'] as num).toInt() - (c['createdAt'] as num).toInt();
                pct = total > 0 ? (1 - remain / total).clamp(0.0, 1.0).toDouble() : 0;
                meta = formatCountdown(remain, fa);
              }
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: Text('${c['icon']} ${c['name']}', style: rpText(RpType.body, weight: 700, color: p.text))), Text(meta, style: rpText(RpType.caption, weight: 600, color: p.muted))]),
                const SizedBox(height: 4),
                RpProgressBar(value: pct, colors: [p.gold, p.goldSoft]),
              ]);
            }),
          ),
        RpButton(context.tr('مدیریت چالش‌ها', 'Manage challenges'), small: true, kind: BtnKind.tonal, onTap: () => showChallenges(context, tab: 'active')),
      ]),
    );
  }
}

/// «پیشرفت عادت‌ها»: بخشِ کشویی؛ پیش‌فرض بسته (خانه خلوت می‌ماند) و وضعیت ذخیره می‌شود.
class _HabitsProgress extends StatelessWidget {
  final Doc state;
  final DateTime now;
  const _HabitsProgress({required this.state, required this.now});
  @override
  Widget build(BuildContext context) {
    final p = context.rp;
    final habits = ((state['habits'] as List?) ?? const []).cast<Map>();
    final fa = context.isFa;
    return RpCollapsible(
      key: const ValueKey('home-progress'),
      persistKey: 'homeProgress',
      icon: LucideIcons.chartNoAxesColumn,
      title: context.tr('پیشرفت عادت‌ها', 'Habits progress'),
      summary: habits.isEmpty ? null : context.tr('${context.n(habits.length)} عادت', '${habits.length} habits'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (habits.isEmpty)
          Text(context.tr('هنوز عادتی اضافه نکردی.', "You haven't added any habits yet."), style: rpText(RpType.body, weight: 500, color: p.muted))
        else
          for (final h in habits)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Builder(builder: (_) {
                final perm = h['permanent'] != false;
                final pct = habitCompletionPct(state, h, now);
                final streak = perm ? computeHabitStreak(state, h, now) : 0;
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text.rich(TextSpan(children: [
                        WidgetSpan(alignment: PlaceholderAlignment.middle, child: Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: PriorityDot(habitPriorityOf(h['priority']), size: 9))),
                        TextSpan(text: '${h['name']}', style: rpText(RpType.body, weight: 700, color: p.text)),
                        if (perm) TextSpan(text: fa ? '  (۳۰ روز اخیر)' : '  (last 30 days)', style: rpText(RpType.caption, weight: 400, color: p.muted)),
                      ])),
                    ),
                    Text(pct == null ? context.tr('داده کافی نیست', 'Not enough data') : '${context.n(pct)}%', style: rpText(RpType.label, weight: 600, color: pct == null ? p.muted : p.text)),
                    if (perm && streak > 0) Text('  🔥${context.n(streak)}', style: rpText(RpType.label, weight: 800, color: p.fire)),
                  ]),
                  const SizedBox(height: 4),
                  RpProgressBar(value: (pct ?? 0) / 100, colors: [p.primary, p.primary2]),
                ]);
              }),
            ),
      ]),
    );
  }
}

/// ورودِ مینیمال به «تحلیل هوشمند» از خانه: امتیازِ ماه + داوریِ کوتاه (برای غیرپرو: دعوت)
class _SmartTeaser extends StatelessWidget {
  final Doc state;
  final DateTime now;
  const _SmartTeaser({required this.state, required this.now});
  @override
  Widget build(BuildContext context) {
    final p = context.rp;
    final fa = context.isFa;
    String? sub;
    if (state['isPremium'] != true) {
      sub = null; // کاربر رایگان: فقط قفل کوچک؛ توضیح در خودِ صفحه
    } else {
      final score = smartScore(saCompute(state, saPeriod('month', 0, now)));
      sub = score == null ? context.tr('داده‌ی کافی نیست', 'Not enough data') : '${context.n(score)} · ${smartVerdict(score, fa)}';
    }
    return AppCard(
      key: const ValueKey('home-smart'),
      onTap: () => context.read<NavController>().go(AppView.smart),
      child: Row(children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: p.xpSoft, borderRadius: BorderRadius.circular(12)), child: Icon(LucideIcons.brain, size: 20, color: p.xpInk)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr('تحلیل هوشمند', 'Smart Analysis'), style: rpText(RpType.body, weight: 800, color: p.text)),
            if (sub != null) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: rpText(RpType.caption, weight: 500, color: p.muted)),
          ]),
        ),
        const ProLockIcon(),
        const SizedBox(width: 6),
        Icon(fa ? LucideIcons.chevronLeft : LucideIcons.chevronRight, size: 18, color: p.muted),
      ]),
    );
  }
}

/// The hills use a fixed-height horizon to keep the art clear of scaled text.
class _DawnLandscape extends CustomPainter {
  final bool night;
  final double progress;
  const _DawnLandscape(this.night, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final paint = Paint();
    final sun = Offset(w * .46, h - 26 - 13 * progress);
    final light = night ? const Color(0xFFFFF6DB) : const Color(0xFFFFDE95);
    canvas.drawCircle(sun, 70, Paint()..shader = RadialGradient(colors: [
      (night ? const Color(0xFF7F99FF) : const Color(0xFFFFAC71)).withValues(alpha: .64),
      light.withValues(alpha: 0),
    ]).createShader(Rect.fromCircle(center: sun, radius: 70)));
    for (final r in [31.0, 23.0, 16.0]) {
      canvas.drawCircle(sun, r, paint..color = light.withValues(alpha: r == 16 ? 1 : .12));
    }
    if (night) {
      for (int i = 0; i < 42; i++) {
        canvas.drawCircle(Offset((i * 79) % w, (i * 31) % (h - 50)), i % 3 == 0 ? 1 : .6, paint..color = Colors.white38);
      }
    }
    canvas.save();
    canvas.translate(0, h - 66);
    canvas.scale(w / 360, 1);
    void layer(int day, int dark, Path path) {
      path.lineTo(360, 66);
      path.lineTo(0, 66);
      path.close();
      canvas.drawPath(path, paint..color = Color(night ? dark : day));
    }
    layer(0xFFBA9DF5, 0xFF6161AD, Path()
      ..moveTo(0, 20)..lineTo(56, 4)..lineTo(88, 18)..lineTo(110, 12)
      ..lineTo(168, 35)..lineTo(202, 14)..lineTo(221, 22)..lineTo(279, 3)..lineTo(360, 25));
    layer(0xFF8373E2, 0xFF44408B, Path()
      ..moveTo(0, 8)..lineTo(70, 25)..lineTo(123, 20)..lineTo(187, 39)
      ..lineTo(251, 17)..lineTo(272, 22)..lineTo(360, 5));
    layer(0xFF5345B9, 0xFF302B73, Path()
      ..moveTo(0, 28)..quadraticBezierTo(48, 15, 118, 37)
      ..quadraticBezierTo(228, 22, 360, 33));
    layer(0xFF9DA1FD, 0xFF535CAC, Path()..moveTo(0, 37)..lineTo(360, 37));
    for (int i = 0; i < 7; i++) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(166 + (i % 3 - 1) * 5, 38 + i * 3), width: 32 - i * 3, height: 1.3), const Radius.circular(1)), paint..color = light.withValues(alpha: .85 - .1 * i));
    }
    layer(0xFF4436A2, 0xFF24245A, Path()
      ..moveTo(0, 20)..quadraticBezierTo(71, 32, 126, 42)
      ..lineTo(43, 48)..lineTo(215, 65)..lineTo(194, 50)..lineTo(236, 44)..lineTo(208, 41)..lineTo(360, 20));
    layer(0xFF252063, 0xFF111731, Path()
      ..moveTo(0, 37)..quadraticBezierTo(82, 48, 149, 66)
      ..lineTo(236, 66)..quadraticBezierTo(294, 45, 360, 38));
    for (final x in [3,10,18,27,34,44,57,68,89,278,295,312,319,331,341,355]) {
      final y = 41 + (x < 180 ? x : 360 - x) * .18;
      final height = 10 + (x * 17 % 28) * (x < 50 || x > 310 ? 1.0 : .42);
      for (int j = 0; j < 3; j++) {
        final top = y - height + j * height * .22;
        final r = height * (.11 + .04 * j);
        canvas.drawPath(Path()..moveTo(x.toDouble(), top)..lineTo(x - r, top + height * .58)..lineTo(x + r, top + height * .58)..close(), paint);
      }
    }
    // Small sailboat crosses the lake as the daily ratio increases.
    canvas.translate(126 + progress * 70, 44);
    canvas.drawPath(Path()..moveTo(-10,0)..lineTo(10,0)..lineTo(6,3)..lineTo(-6,3)..close(), paint..color=const Color(0xFF20194C));
    canvas.drawPath(Path()..moveTo(-1,-17)..lineTo(-1,-2)..lineTo(-9,-2)..close(), paint..color=const Color(0xFFFFF9EA));
    canvas.drawPath(Path()..moveTo(0,-14)..lineTo(8,-2)..lineTo(0,-2)..close(), paint..color=const Color(0xFFFFBB70));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DawnLandscape oldDelegate) => oldDelegate.night != night || oldDelegate.progress != progress;
}
