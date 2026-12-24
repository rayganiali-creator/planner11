// پومودورو: حلقه‌ی زمان، فازها، نقطه‌های دور، شروع/مکث/ریست/رد، زمان‌های دلخواه (پرو).
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/pro_features.dart';
import '../../ui/pro_widgets.dart';
import '../../app/i18n.dart';
import '../../core/calendar.dart';
import '../../data/actions.dart';
import '../../data/app_store.dart';
import '../../data/notifier.dart';
import '../../data/pomodoro_ops.dart';
import '../../ui/tokens.dart';
import '../onboarding/onboarding.dart';
import '../../ui/widgets.dart';

String pomoFmt(int ms, bool fa) {
  final t = (ms / 1000).ceil(), m = t ~/ 60, s = t % 60;
  final str = '${pad2(m)}:${pad2(s)}';
  return fa ? toPersianDigits(str) : str;
}

class PomodoroScreen extends StatefulWidget {
  const PomodoroScreen({super.key});
  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final a = context.read<AppActions>();
      if (a.pomoTick()) SystemSound.play(SystemSoundType.alert);
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppStore>();
    final a = context.read<AppActions>();
    final n = context.read<Notifier>();
    final p = context.rp;
    final fa = context.isFa;
    final st = a.pomoState();
    final phase = '${st['phase']}';
    final rem = a.pomoRemaining(), total = a.pomoDurationMs(phase);
    final running = st['running'] == true;
    final pro = a.store.state['isPremium'] == true;
    final done = (((st['cycle'] as num?) ?? 0).toInt()) % 4;
    return ListView(
      padding: EdgeInsets.fromLTRB(RpSpace.s4, RpSpace.s3, RpSpace.s4, rpBottomPad(context)),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(context.tr('پومودورو', 'Pomodoro'), style: rpText(RpType.titleL, weight: 800, color: p.text)),
            ),
            HelpButton('pomodoro'),
          ],
        ),
        const SizedBox(height: RpSpace.s4),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            for (final ph in const ['focus', 'short', 'long'])
              ChoiceChip(
                showCheckmark: false,
                selectedColor: p.primarySoft,
                labelStyle: rpText(RpType.label, weight: 700, color: phase == ph ? p.primary : p.muted),
                label: Text(pomoLabel[ph]![fa ? 0 : 1]),
                selected: phase == ph,
                onSelected: (_) => a.pomoSetPhase(ph, notifier: n),
              ),
          ],
        ),
        const SizedBox(height: RpSpace.s5),
        Center(
          child: Semantics(
            liveRegion: false,
            child: Container(
              width: 266,
              height: 266,
              decoration: BoxDecoration(
                color: p.surface,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (phase == 'focus' ? p.primary : p.ok).withValues(alpha: .15),
                    blurRadius: 32,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: CustomPaint(
                painter: _Dial(
                  total <= 0 ? 0.0 : (rem / total).clamp(0.0, 1.0).toDouble(),
                  phase == 'focus' ? p.primary : p.okInk,
                  phase == 'focus' ? p.blue : p.ok,
                  p.line,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(45),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(phase == 'focus' ? LucideIcons.target : LucideIcons.coffee, color: phase == 'focus' ? p.primary : p.okInk),
                        const SizedBox(height: 6),
                        Text(
                          pomoFmt(rem, fa),
                          textDirection: TextDirection.ltr,
                          style: rpText(
                            RpType.display,
                            weight: 800,
                            color: p.text,
                            height: 1.2,
                          ).copyWith(fontSize: 50, fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                        Text(pomoLabel[phase]![fa ? 0 : 1], style: rpText(RpType.body, weight: 600, color: p.muted)),
                        const SizedBox(height: 13),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0; i < 4; i++)
                              AnimatedContainer(
                                duration: RpMotion.base,
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                width: i == done ? 20 : 8,
                                height: 7,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  color: i < done
                                      ? p.ok
                                      : i == done
                                      ? p.primary
                                      : p.line,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: RpSpace.s5),
        Row(
          children: [
            IconButton.filledTonal(
              tooltip: context.tr('ریست', 'Reset'),
              style: IconButton.styleFrom(
                backgroundColor: p.surface,
                foregroundColor: p.primary,
                minimumSize: const Size(52, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: const Icon(LucideIcons.rotateCcw, size: 21),
              onPressed: () => a.pomoSetPhase(phase, notifier: n),
            ),
            const SizedBox(width: RpSpace.s3),
            Expanded(
              flex: 2,
              child: RpButton(
                running
                    ? context.tr('⏸ مکث', '⏸ Pause')
                    : (rem < total ? context.tr('▶ ادامه', '▶ Resume') : context.tr('▶ شروع', '▶ Start')),
                onTap: () => running ? a.pomoPause(notifier: n) : a.pomoStart(notifier: n),
              ),
            ),
            const SizedBox(width: RpSpace.s3),
            IconButton.filledTonal(
              tooltip: context.tr('رد', 'Skip'),
              style: IconButton.styleFrom(
                backgroundColor: p.surface,
                foregroundColor: p.primary,
                minimumSize: const Size(52, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: const Icon(LucideIcons.skipForward, size: 21),
              onPressed: () => a.pomoSkip(notifier: n),
            ),
          ],
        ),
        const SizedBox(height: RpSpace.s5),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('زمان‌ها (دقیقه)', 'Durations (min)'), style: rpText(RpType.body, weight: 800, color: p.text)),
              const SizedBox(height: RpSpace.s2),
              Row(
                children: [
                  for (final k in const [('focus', 'تمرکز', 'Focus', 180), ('short', 'کوتاه', 'Short', 60), ('long', 'بلند', 'Long', 90)])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _MinField(
                          key: ValueKey('${k.$1}-${a.pomoMinutes(k.$1)}'),
                          label: fa ? k.$2 : k.$3,
                          value: pro ? a.pomoMinutes(k.$1) : pomoDefaults[k.$1]!,
                          enabled: pro,
                          onTapDisabled: () => showProBlocked(context, ProFeature.pomodoroCustom),
                          onChanged: (v) => a.pomoSetMinutes(k.$1, v, k.$4),
                        ),
                      ),
                    ),
                ],
              ),
              const ProNotice(ProFeature.pomodoroCustom),
            ],
          ),
        ),
      ],
    );
  }
}

class _MinField extends StatelessWidget {
  final String label;
  final int value;
  final bool enabled;
  final VoidCallback onTapDisabled;
  final ValueChanged<int> onChanged;
  const _MinField({
    super.key,
    required this.label,
    required this.value,
    required this.enabled,
    required this.onTapDisabled,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) {
    final c = TextEditingController(text: '$value');
    return GestureDetector(
      onTap: enabled ? null : onTapDisabled,
      child: TextField(
        controller: c,
        enabled: enabled,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: label),
        onSubmitted: (v) => onChanged(int.tryParse(v) ?? value),
        onTapOutside: (_) => onChanged(int.tryParse(c.text) ?? value),
      ),
    );
  }
}

class _Dial extends CustomPainter {
  const _Dial(this.value, this.start, this.end, this.track);
  final double value;
  final Color start, end, track;

  @override
  void paint(Canvas c, Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 10;
    final rect = Rect.fromCircle(center: center, radius: r);
    final pen = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;
    c.drawCircle(center, r, pen);
    final angle = math.pi * 2 * value;
    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(-math.pi / 2);
    for (int i = 0; i < 60; i++) {
      final major = i % 5 == 0;
      c.drawLine(
        Offset(r - 15, 0),
        Offset(r - (major ? 24 : 19), 0),
        Paint()
          ..strokeWidth = major ? 2.5 : 1.4
          ..strokeCap = StrokeCap.round
          ..color = major ? start.withValues(alpha: .65) : track,
      );
      c.rotate(math.pi / 30);
    }
    c.restore();
    if (value <= 0) return;
    pen
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(colors: [start, end], endAngle: angle, transform: const GradientRotation(-math.pi / 2)).createShader(rect);
    c.drawArc(rect, -math.pi / 2, angle, false, pen);
    final point = center + Offset(math.sin(angle), -math.cos(angle)) * r;
    c.drawCircle(point, 9, Paint()..color = end);
    c.drawCircle(point, 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_Dial old) => old.value != value || old.start != start || old.end != end || old.track != track;
}
