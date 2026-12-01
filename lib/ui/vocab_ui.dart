import 'dart:math';
import 'package:flutter/material.dart';
import '../core/store.dart';
import '../core/voice.dart';
import '../data/content.dart';
import '../data/vocab.dart';
import 'common.dart';
import 'quiz.dart';
import 'speak.dart';

/// Mixed vocabulary questions (meaning, reverse meaning, listening, spelling).
List<QItem> wordQuiz(List<Word> words, int n, {Random? rnd}) {
  final r = rnd ?? Random();
  final pool = List<Word>.from(words)..shuffle(r);
  final out = <QItem>[];
  for (var k = 0; k < n; k++) {
    final w = pool[k % pool.length];
    switch (k % 4) {
      case 0:
        out.add(QItem.mcq(sub: 'معنی این کلمه چیست؟', prompt: w.en, opts: [w.fa, ...Vocab.distractorsFa(w, 3, r)], optionsEn: false, r: r));
        break;
      case 1:
        out.add(QItem.mcq(sub: 'معادل انگلیسی کدام است؟', prompt: w.fa, promptEn: false, opts: [w.en, ...Vocab.distractorsEn(w, 3, r)], r: r));
        break;
      case 2:
        out.add(QItem.mcq(sub: 'بشنو و معنی را انتخاب کن', audio: w.en, opts: [w.fa, ...Vocab.distractorsFa(w, 3, r)], optionsEn: false, r: r));
        break;
      default:
        out.add(QItem(sub: 'بشنو و بنویس (معنی: ${w.fa})', audio: w.en, accept: [w.en]));
    }
  }
  out.shuffle(r);
  return out;
}

class VocabHome extends StatelessWidget {
  const VocabHome({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Store.tick,
      builder: (context, _, __) {
        final due = Store.dueIds().where((id) => Vocab.byId.containsKey(id)).toList();
        return Scaffold(
          appBar: AppBar(title: const Text('واژگان ۳۶۰۰ کلمه‌ای')),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            Card(
              elevation: 0,
              color: kBrand,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('جعبه مرور هوشمند', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${due.length} کارت برای امروز • ${Store.learnedCount} یادگرفته • ${Store.masteredCount} تسلط کامل',
                      style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: due.isEmpty
                        ? null
                        : () => push(context, FlashcardsPage(title: 'مرور امروز', words: due.take(60).map((e) => Vocab.byId[e]!).toList())),
                    child: Text(due.isEmpty ? 'امروز مروری نداری 🎉' : 'شروع مرور'),
                  ),
                ]),
              ),
            ),
            const InfoBox('الگوریتم مرور، فاصله تکرار هر کارت را بر اساس پاسخ تو تنظیم می‌کند (۱، ۳، ۶، ۱۵ روز ...) تا هر کلمه درست قبل از فراموش شدن دوباره ببینی.'),
            for (var b = 0; b < Vocab.books.length; b++)
              () {
                final total = Vocab.books[b].length;
                final learned = Vocab.books[b].where((w) => Store.known(w.id)).length;
                return MenuTile(
                  icon: Icons.menu_book_rounded,
                  color: [kBrand, Colors.teal, Colors.indigo, Colors.deepOrange, Colors.pink, Colors.brown][b],
                  title: Vocab.bookTitles[b],
                  subtitle: '$learned از $total کلمه • ${Vocab.unitCount(b)} درس',
                  trailing: SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(value: total == 0 ? 0 : learned / total, strokeWidth: 5),
                  ),
                  onTap: () => push(context, BookPage(book: b)),
                );
              }(),
          ]),
        );
      },
    );
  }
}

class BookPage extends StatelessWidget {
  final int book;
  const BookPage({super.key, required this.book});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Store.tick,
      builder: (context, _, __) => Scaffold(
        appBar: AppBar(title: Text(Vocab.bookTitles[book])),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: kAccent, foregroundColor: Colors.black),
              onPressed: () => push(context, QuizRunner(title: 'آزمون جامع کتاب ${book + 1}', items: wordQuiz(Vocab.books[book], 30), skill: 'exam')),
              icon: const Icon(Icons.workspace_premium_rounded),
              label: const Text('آزمون جامع کتاب (۳۰ سؤال)'),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10),
              itemCount: Vocab.unitCount(book),
              itemBuilder: (c, u) {
                final stars = Store.unitStars(book, u);
                final words = Vocab.unit(book, u);
                final learned = words.where((w) => Store.known(w.id)).length;
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => push(context, UnitPage(book: book, unit: u)),
                  child: Container(
                    decoration: BoxDecoration(
                      color: stars > 0 ? kGood.withAlpha(30) : kBrand.withAlpha(20),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('درس ${u + 1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 4),
                      Text('$learned/${words.length}', style: const TextStyle(fontSize: 12)),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        for (var s = 0; s < 3; s++) Icon(s < stars ? Icons.star_rounded : Icons.star_border_rounded, size: 18, color: kAccent),
                      ]),
                    ]),
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class UnitPage extends StatelessWidget {
  final int book, unit;
  const UnitPage({super.key, required this.book, required this.unit});

  Future<void> _exam(BuildContext context, List<Word> words) async {
    final res = await push<List<bool>>(context, QuizRunner(title: 'آزمون درس ${unit + 1}', items: wordQuiz(words, 12), skill: 'exam'));
    if (res == null || res.isEmpty) return;
    final pct = res.where((e) => e).length / res.length;
    Store.setUnitStars(book, unit, pct >= 0.95 ? 3 : (pct >= 0.8 ? 2 : (pct >= 0.6 ? 1 : 0)));
    Store.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final words = Vocab.unit(book, unit);
    return ValueListenableBuilder<int>(
      valueListenable: Store.tick,
      builder: (context, _, __) => Scaffold(
        appBar: AppBar(title: Text('کتاب ${book + 1} • درس ${unit + 1}')),
        body: ListView(padding: const EdgeInsets.all(14), children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            _act(context, Icons.style_rounded, 'یادگیری فلش‌کارت', kBrand, () => push(context, FlashcardsPage(title: 'درس ${unit + 1}', words: words))),
            _act(context, Icons.extension_rounded, 'بازی جفت‌سازی', Colors.teal, () => push(context, MatchGame(words: words))),
            _act(context, Icons.hearing_rounded, 'بشنو و انتخاب کن', Colors.indigo, () {
              final r = Random();
              push(context, QuizRunner(title: 'شنیداری لغات', skill: 'listening', items: [
                for (final w in (List<Word>.from(words)..shuffle(r)).take(10))
                  QItem.mcq(sub: 'بشنو و معنی را انتخاب کن', audio: w.en, opts: [w.fa, ...Vocab.distractorsFa(w, 3, r)], optionsEn: false, r: r),
              ]));
            }),
            _act(context, Icons.mic_rounded, 'تلفظ کلمات', Colors.deepOrange,
                () => push(context, SpeakDrill(title: 'تلفظ لغات', items: [for (final w in words) SpeakItem(w.en, w.fa)]))),
            _act(context, Icons.quiz_rounded, 'آزمون درس', kAccent, () => _exam(context, words)),
          ]),
          const SizedBox(height: 10),
          const InfoBox('روش «کلیدواژه»: برای هر کلمه یک تصویر ذهنی خنده‌دار با یک کلمه فارسیِ هم‌صدا بساز و بنویس. مثال: «pale» (رنگ‌پریده) ← «پیل» (فیل) رنگ‌پریده‌ای که ترسیده! روی ✏️ بزن.'),
          for (final w in words)
            Card(
              child: ListTile(
                leading: Icon(
                  Store.srs[w.id]?.mastered == true
                      ? Icons.workspace_premium_rounded
                      : (Store.known(w.id) ? Icons.check_circle_rounded : Icons.circle_outlined),
                  color: Store.known(w.id) ? kGood : Colors.grey,
                ),
                title: En(w.en, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                subtitle: Text(Store.hook(w.id).isEmpty ? w.fa : '${w.fa}\n🧠 ${Store.hook(w.id)}'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => _editHook(context, w)),
                  SpeakButton(w.en),
                ]),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _act(BuildContext c, IconData ic, String t, Color col, VoidCallback f) => ActionChip(
        avatar: Icon(ic, color: Colors.white, size: 18),
        backgroundColor: col,
        label: Text(t, style: const TextStyle(color: Colors.white)),
        onPressed: f,
      );

  Future<void> _editHook(BuildContext context, Word w) async {
    final ctrl = TextEditingController(text: Store.hook(w.id));
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('تصویر ذهنی برای «${w.en}»'),
        content: TextField(controller: ctrl, maxLines: 3, decoration: InputDecoration(hintText: 'مثلاً: ${w.fa} ...')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('انصراف')),
          FilledButton(
              onPressed: () {
                Store.setHook(w.id, ctrl.text.trim());
                Store.refresh();
                Navigator.pop(c);
              },
              child: const Text('ذخیره')),
        ],
      ),
    );
  }
}

/// Flashcards with spaced repetition (forgot / hard / good / easy).
class FlashcardsPage extends StatefulWidget {
  final String title;
  final List<Word> words;
  const FlashcardsPage({super.key, required this.title, required this.words});
  @override
  State<FlashcardsPage> createState() => _FlashcardsPageState();
}

class _FlashcardsPageState extends State<FlashcardsPage> {
  late List<Word> queue;
  bool flipped = false;
  bool reverse = false; // Persian -> English
  int done = 0, good = 0;

  @override
  void initState() {
    super.initState();
    queue = List<Word>.from(widget.words);
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakFront());
  }

  @override
  void dispose() {
    Store.saveSrs();
    super.dispose();
  }

  void _speakFront() {
    if (queue.isNotEmpty && !reverse) Voice.say(queue.first.en);
  }

  Future<void> _grade(int g) async {
    final w = queue.removeAt(0);
    Store.card(w.id).review(g);
    done++;
    if (g >= 2) good++;
    Store.refresh();
    if (g == 0) queue.add(w); // see it again in this session
    if (queue.isEmpty) {
      Store.saveSrs();
      await showResult(context, correct: good, total: done, skill: 'vocab');
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() => flipped = false);
    _speakFront();
  }

  @override
  Widget build(BuildContext context) {
    if (queue.isEmpty) return Scaffold(appBar: AppBar(title: Text(widget.title)), body: const Center(child: Text('کارتی نیست')));
    final w = queue.first;
    final hook = Store.hook(w.id);
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.title} • ${queue.length} مانده'),
        actions: [
          IconButton(
            tooltip: 'جهت کارت',
            icon: const Icon(Icons.swap_horiz_rounded),
            onPressed: () => setState(() {
              reverse = !reverse;
              flipped = false;
            }),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(children: [
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() => flipped = !flipped);
                  if (flipped && reverse) Voice.say(w.en);
                },
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                  child: Container(
                    key: ValueKey('${w.id}$flipped$reverse'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: flipped ? [kAccent.withAlpha(200), Colors.orange] : [kBrand, kBrand2],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      if (!flipped && !reverse || flipped && reverse) ...[
                        En(w.en, align: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900)),
                        SpeakButton(w.en, color: Colors.white, size: 34),
                      ],
                      if (flipped && !reverse || !flipped && reverse)
                        Text(w.fa, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
                      if (flipped && hook.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text('🧠 $hook', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 16)),
                      ],
                      const SizedBox(height: 18),
                      if (!flipped) const Text('برای دیدن پاسخ لمس کن', style: TextStyle(color: Colors.white70)),
                    ]),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (flipped)
              Row(children: [
                _g('یادم نبود', kBad, 0),
                _g('سخت', Colors.orange, 1),
                _g('خوب', kGood, 2),
                _g('آسان', Colors.blue, 3),
              ])
            else
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(onPressed: () {
                  setState(() => flipped = true);
                  if (reverse) Voice.say(w.en);
                }, child: const Text('نمایش پاسخ')),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _g(String t, Color c, int g) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: c, minimumSize: const Size.fromHeight(54), padding: EdgeInsets.zero),
            onPressed: () => _grade(g),
            child: Text(t),
          ),
        ),
      );
}

/// Tap-to-match game, 5 pairs per round.
class MatchGame extends StatefulWidget {
  final List<Word> words;
  const MatchGame({super.key, required this.words});
  @override
  State<MatchGame> createState() => _MatchGameState();
}

class _MatchGameState extends State<MatchGame> {
  final r = Random();
  late List<Word> all;
  int round = 0;
  List<Word> cur = [];
  List<Word> left = [], right = [];
  final matched = <String>{};
  Word? selL, selR;
  int mistakes = 0;
  String? flashBad;
  final sw = Stopwatch()..start();

  @override
  void initState() {
    super.initState();
    all = List<Word>.from(widget.words)..shuffle(r);
    _setup();
  }

  int get rounds => (all.length / 5).ceil();

  void _setup() {
    cur = all.skip(round * 5).take(5).toList();
    left = List<Word>.from(cur)..shuffle(r);
    right = List<Word>.from(cur)..shuffle(r);
    matched.clear();
    selL = selR = null;
  }

  Future<void> _try() async {
    if (selL == null || selR == null) return;
    if (selL!.id == selR!.id) {
      matched.add(selL!.id);
      Voice.say(selL!.en);
      selL = selR = null;
      setState(() {});
      if (matched.length == cur.length) {
        if (round + 1 < rounds) {
          await Future.delayed(const Duration(milliseconds: 400));
          setState(() {
            round++;
            _setup();
          });
        } else {
          final total = all.length;
          final secs = sw.elapsed.inSeconds;
          await showResult(context, correct: max(0, total - mistakes), total: total, skill: 'vocab', note: 'زمان: $secs ثانیه • اشتباه: $mistakes');
          if (mounted) Navigator.pop(context);
        }
      }
    } else {
      mistakes++;
      setState(() => flashBad = '${selL!.id}|${selR!.id}');
      await Future.delayed(const Duration(milliseconds: 450));
      if (!mounted) return;
      setState(() {
        flashBad = null;
        selL = selR = null;
      });
    }
  }

  Widget _cell(Word w, bool isLeft) {
    final done = matched.contains(w.id);
    final sel = isLeft ? selL?.id == w.id : selR?.id == w.id;
    final bad = flashBad != null && sel;
    return Padding(
      padding: const EdgeInsets.all(5),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: done ? 0.25 : 1,
        child: InkWell(
          onTap: done
              ? null
              : () {
                  setState(() {
                    if (isLeft) {
                      selL = w;
                      Voice.say(w.en);
                    } else {
                      selR = w;
                    }
                  });
                  _try();
                },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 62,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: bad ? kBad.withAlpha(60) : (sel ? kBrand.withAlpha(50) : Colors.grey.withAlpha(25)),
              border: Border.all(color: bad ? kBad : (sel ? kBrand : Colors.transparent), width: 2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: isLeft
                ? En(w.en, align: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))
                : Text(w.fa, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('جفت‌سازی • مرحله ${round + 1} از $rounds')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Text('اشتباه: $mistakes', style: const TextStyle(color: kBad)),
          const SizedBox(height: 8),
          Expanded(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Column(children: [for (final w in right) _cell(w, false)])),
              Expanded(child: Column(children: [for (final w in left) _cell(w, true)])),
            ]),
          ),
        ]),
      ),
    );
  }
}
