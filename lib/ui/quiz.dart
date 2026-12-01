import 'dart:math';
import 'package:flutter/material.dart';
import '../core/match.dart';
import '../core/store.dart';
import '../core/voice.dart';
import 'common.dart';

class QItem {
  final String prompt;
  final bool promptEn;
  final String? sub;
  final String? audio;
  final double? rate;
  final List<String> options;
  final int answer;
  final bool optionsEn;
  final List<String>? accept; // typed mode when not null
  final bool tiles; // word-bank mode for typed items
  final List<String> tilePool;
  final String? explain;
  const QItem({
    this.prompt = '',
    this.promptEn = true,
    this.sub,
    this.audio,
    this.rate,
    this.options = const [],
    this.answer = 0,
    this.optionsEn = true,
    this.accept,
    this.tiles = false,
    this.tilePool = const [],
    this.explain,
  });

  bool get typed => accept != null;
  String get correctText => typed ? accept!.first : (options.isEmpty ? '' : options[answer]);

  /// Multiple choice; the first entry of [opts] is the correct one.
  static QItem mcq({
    String prompt = '',
    bool promptEn = true,
    String? sub,
    String? audio,
    double? rate,
    required List<String> opts,
    bool optionsEn = true,
    String? explain,
    Random? r,
  }) {
    final o = List<String>.from(opts)..shuffle(r ?? Random());
    return QItem(
        prompt: prompt, promptEn: promptEn, sub: sub, audio: audio, rate: rate,
        options: o, answer: o.indexOf(opts.first), optionsEn: optionsEn, explain: explain);
  }
}

class QuizRunner extends StatefulWidget {
  final String title;
  final List<QItem> items;
  final String skill;
  final bool returnResults; // pop immediately with results (no summary)
  const QuizRunner({super.key, required this.title, required this.items, this.skill = 'mix', this.returnResults = false});
  @override
  State<QuizRunner> createState() => _QuizRunnerState();
}

class _QuizRunnerState extends State<QuizRunner> {
  int i = 0;
  int? sel;
  bool checked = false;
  bool lastOk = false;
  double lastSim = 0;
  final ctrl = TextEditingController();
  final results = <bool>[];
  List<String> pool = [];
  List<int> chosen = [];
  bool finished = false;
  int xpGained = 0;

  QItem get q => widget.items[i];

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void dispose() {
    ctrl.dispose();
    Voice.stop();
    super.dispose();
  }

  void _prepare() {
    sel = null;
    checked = false;
    ctrl.clear();
    chosen = [];
    pool = [];
    if (q.typed && q.tiles) {
      final words = q.accept!.first.split(' ').where((e) => e.isNotEmpty).toList();
      final r = Random();
      final extra = q.tilePool.where((d) => !words.map((w) => w.toLowerCase()).contains(d)).toList()..shuffle(r);
      pool = [...words, ...extra.take(3)]..shuffle(r);
    }
    if (q.audio != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => Voice.say(q.audio!, rate: q.rate));
    }
  }

  String get typedAnswer => q.tiles ? chosen.map((k) => pool[k]).join(' ') : ctrl.text;

  bool get canCheck => q.typed ? typedAnswer.trim().isNotEmpty : sel != null;

  void _check() {
    bool ok;
    if (q.typed) {
      lastSim = TextMatch.best(typedAnswer, q.accept!);
      ok = lastSim >= 0.92;
    } else {
      ok = sel == q.answer;
    }
    setState(() {
      checked = true;
      lastOk = ok;
    });
    results.add(ok);
    if (q.audio == null && q.typed && q.accept!.isNotEmpty) {
      Voice.say(q.accept!.first);
    }
  }

  Future<void> _next() async {
    if (i + 1 < widget.items.length) {
      setState(() {
        i++;
        _prepare();
      });
      return;
    }
    if (widget.returnResults) {
      Navigator.pop(context, results);
      return;
    }
    final correct = results.where((e) => e).length;
    xpGained = correct * 2 + (correct == results.length ? 5 : 0);
    await Store.addXp(xpGained, skill: widget.skill);
    setState(() => finished = true);
  }

  @override
  Widget build(BuildContext context) {
    if (finished) return _summary();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: LinearProgressIndicator(value: (i + (checked ? 1 : 0)) / widget.items.length),
        ),
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(18), children: [
              Text('سؤال ${i + 1} از ${widget.items.length}', style: TextStyle(color: theme.hintColor)),
              const SizedBox(height: 8),
              if (q.sub != null) Text(q.sub!, style: const TextStyle(fontSize: 15, height: 1.6)),
              if (q.audio != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    _round(Icons.volume_up_rounded, 'پخش', () => Voice.say(q.audio!, rate: q.rate)),
                    const SizedBox(width: 22),
                    _round(Icons.slow_motion_video_rounded, 'آهسته', () => Voice.say(q.audio!, rate: (q.rate ?? Store.rate) * 0.6)),
                  ]),
                ),
              if (q.prompt.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: q.promptEn
                      ? Row(children: [
                          Expanded(child: En(q.prompt, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
                          if (q.audio == null) SpeakButton(q.prompt),
                        ])
                      : Text(q.prompt, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, height: 1.6)),
                ),
              const SizedBox(height: 6),
              if (!q.typed)
                for (var k = 0; k < q.options.length; k++) _option(k),
              if (q.typed && !q.tiles)
                TextField(
                  controller: ctrl,
                  enabled: !checked,
                  textDirection: TextDirection.ltr,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Type in English...', hintTextDirection: TextDirection.ltr),
                  style: const TextStyle(fontSize: 18),
                ),
              if (q.typed && q.tiles) _tiles(),
              if (checked) _feedback(),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: checked ? (lastOk ? kGood : kBad) : kBrand),
                onPressed: checked ? _next : (canCheck ? _check : null),
                child: Text(checked ? 'ادامه' : 'بررسی', style: const TextStyle(fontSize: 17)),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _round(IconData ic, String label, VoidCallback f) => Column(children: [
        InkWell(
          onTap: f,
          customBorder: const CircleBorder(),
          child: Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [kBrand, kBrand2])),
            child: Icon(ic, color: Colors.white, size: 36),
          ),
        ),
        const SizedBox(height: 4),
        Text(label),
      ]);

  Widget _option(int k) {
    Color border = Colors.grey.withAlpha(90);
    Color? fill;
    if (checked) {
      if (k == q.answer) {
        border = kGood;
        fill = kGood.withAlpha(30);
      } else if (k == sel) {
        border = kBad;
        fill = kBad.withAlpha(30);
      }
    } else if (k == sel) {
      border = kBrand;
      fill = kBrand.withAlpha(25);
    }
    final t = q.options[k];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: checked ? null : () => setState(() => sel = k),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(color: fill, border: Border.all(color: border, width: 1.6), borderRadius: BorderRadius.circular(14)),
          child: q.optionsEn
              ? En(t, style: const TextStyle(fontSize: 17))
              : Text(t, style: const TextStyle(fontSize: 17)),
        ),
      ),
    );
  }

  Widget _tiles() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        constraints: const BoxConstraints(minHeight: 70),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(border: Border.all(color: kBrand.withAlpha(120)), borderRadius: BorderRadius.circular(14)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (final k in chosen)
              ActionChip(
                label: Text(pool[k]),
                onPressed: checked ? null : () => setState(() => chosen.remove(k)),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      Directionality(
        textDirection: TextDirection.ltr,
        child: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          for (var k = 0; k < pool.length; k++)
            if (!chosen.contains(k))
              ActionChip(
                backgroundColor: kBrand.withAlpha(25),
                label: Text(pool[k], style: const TextStyle(fontSize: 16)),
                onPressed: checked ? null : () => setState(() => chosen.add(k)),
              ),
        ]),
      ),
    ]);
  }

  Widget _feedback() {
    final c = lastOk ? kGood : kBad;
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.withAlpha(28), borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(lastOk ? Icons.check_circle_rounded : Icons.cancel_rounded, color: c),
          const SizedBox(width: 8),
          Text(
              lastOk
                  ? (q.typed && lastSim < 0.999 ? 'تقریباً کامل! (یک غلط کوچک)' : 'درست است!')
                  : 'پاسخ درست:',
              style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 16)),
        ]),
        if (!lastOk || (q.typed && lastSim < 0.999)) ...[
          const SizedBox(height: 6),
          q.optionsEn || q.typed
              ? Row(children: [
                  Expanded(child: En(q.correctText, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
                  SpeakButton(q.correctText),
                ])
              : Text(q.correctText, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        ],
        if (q.typed && !lastOk) ...[
          const SizedBox(height: 8),
          const Text('مقایسه کلمه‌به‌کلمه:'),
          const SizedBox(height: 4),
          WordDiff(TextMatch.words(q.accept!.first), TextMatch.align(q.accept!.first, typedAnswer)),
        ],
        if (q.explain != null) ...[const SizedBox(height: 8), Text(q.explain!, style: const TextStyle(height: 1.6))],
      ]),
    );
  }

  Widget _summary() {
    final correct = results.where((e) => e).length;
    final pct = (correct * 100 / max(1, results.length)).round();
    final wrong = <int>[for (var k = 0; k < results.length; k++) if (!results[k]) k];
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const SizedBox(height: 10),
        Center(
          child: SizedBox(
            width: 150,
            height: 150,
            child: Stack(fit: StackFit.expand, children: [
              CircularProgressIndicator(value: pct / 100, strokeWidth: 12, color: pct >= 70 ? kGood : kAccent, backgroundColor: Colors.grey.withAlpha(50)),
              Center(child: Text('$pct٪', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900))),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Center(child: Text('$correct پاسخ درست از ${results.length}', style: const TextStyle(fontSize: 18))),
        Center(child: Text('+$xpGained XP', style: const TextStyle(fontSize: 18, color: kBrand, fontWeight: FontWeight.bold))),
        if (wrong.isNotEmpty) ...[
          const SectionTitle('مرور اشتباه‌ها'),
          for (final k in wrong)
            Card(
              child: ListTile(
                title: widget.items[k].prompt.isEmpty
                    ? Text(widget.items[k].sub ?? '')
                    : (widget.items[k].promptEn ? En(widget.items[k].prompt) : Text(widget.items[k].prompt)),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    widget.items[k].optionsEn || widget.items[k].typed
                        ? En('✔ ${widget.items[k].correctText}', style: const TextStyle(color: kGood, fontWeight: FontWeight.bold))
                        : Text('✔ ${widget.items[k].correctText}', style: const TextStyle(color: kGood, fontWeight: FontWeight.bold)),
                    if (widget.items[k].explain != null) Text(widget.items[k].explain!),
                  ]),
                ),
              ),
            ),
        ],
        const SizedBox(height: 20),
        FilledButton(onPressed: () => Navigator.pop(context, results), child: const Text('پایان')),
      ]),
    );
  }
}
