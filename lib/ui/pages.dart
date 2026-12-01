import 'dart:math';
import 'package:flutter/material.dart';
import '../core/store.dart';
import '../core/voice.dart';
import '../data/content.dart';
import '../data/vocab.dart';
import 'accent.dart';
import 'common.dart';
import 'listening.dart';
import 'placement.dart';
import 'quiz.dart';
import 'reading.dart';
import 'speak.dart';
import 'tprs.dart';
import 'vocab_ui.dart';
import 'writing.dart';

// ============================ HOME ============================
class HomePage extends StatelessWidget {
  final void Function(int tab) goTab;
  const HomePage({super.key, required this.goTab});

  (int, int)? _nextUnit() {
    final b = Store.level.clamp(0, 5);
    for (var u = 0; u < Vocab.unitCount(b); u++) {
      if (Store.unitStars(b, u) == 0) return (b, u);
    }
    if (b < 5) return (b + 1, 0);
    return null;
  }

  Story _nextStory() {
    for (final s in Content.stories) {
      if (s.level >= Store.level - 1 && !Store.done('tprs_${s.id}')) return s;
    }
    return Content.stories[min(Store.level + 2, Content.stories.length - 1)];
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Store.tick,
      builder: (context, _, __) {
        final due = Store.dueIds().where((e) => Vocab.byId.containsKey(e)).length;
        final goal = Store.dailyGoal;
        final today = Store.todayXp;
        final nu = _nextUnit();
        final st = _nextStory();
        final week = Store.week();
        final wmax = max(goal, week.reduce(max));
        final dayIdx = Store.today() % 4;
        final hour = DateTime.now().hour;
        final greet = hour < 12 ? 'صبح بخیر' : (hour < 18 ? 'روز بخیر' : 'عصر بخیر');
        return Scaffold(
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [kBrand, kBrand2], begin: Alignment.topRight, end: Alignment.bottomLeft),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('$greet${Store.name.isEmpty ? '' : '، ${Store.name}'} 👋', style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text('سطح ${Store.levelName(Store.level)} • ${Store.levelFa(Store.level)}', style: const TextStyle(color: Colors.white70)),
                      const SizedBox(height: 10),
                      Row(children: [
                        _pill('🔥 ${Store.streak} روز'),
                        const SizedBox(width: 6),
                        _pill('⭐ ${Store.xp} XP'),
                        const SizedBox(width: 6),
                        _pill('📚 ${Store.learnedCount}'),
                      ]),
                    ]),
                  ),
                  SizedBox(
                    width: 78,
                    height: 78,
                    child: Stack(fit: StackFit.expand, children: [
                      CircularProgressIndicator(value: (today / goal).clamp(0.0, 1.0), strokeWidth: 8, color: kAccent, backgroundColor: Colors.white24),
                      Center(child: Text('$today\n/$goal', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))),
                    ]),
                  ),
                ]),
              ),
              if (!Store.placed)
                MenuTile(
                  icon: Icons.psychology_alt_rounded,
                  color: kAccent,
                  title: 'آزمون تعیین سطح (۸ دقیقه)',
                  subtitle: 'تا برنامه دقیقاً برای سطح تو تنظیم شود',
                  onTap: () => push(context, const PlacementTest()),
                ),
              const SectionTitle('برنامه امروز'),
              MenuTile(
                icon: Icons.replay_circle_filled_rounded,
                color: due > 0 ? kBad : kGood,
                title: due > 0 ? 'مرور $due کارت' : 'مرورهای امروز تمام شد ✅',
                subtitle: 'جعبه لایتنر هوشمند — مهم‌ترین ۵ دقیقه روزت',
                onTap: () {
                  if (due == 0) {
                    goTab(1);
                    return;
                  }
                  final ids = Store.dueIds().where((e) => Vocab.byId.containsKey(e)).take(60);
                  push(context, FlashcardsPage(title: 'مرور امروز', words: ids.map((e) => Vocab.byId[e]!).toList()));
                },
              ),
              if (nu != null)
                MenuTile(
                  icon: Icons.add_circle_rounded,
                  title: '۲۰ کلمه جدید: کتاب ${nu.$1 + 1}، درس ${nu.$2 + 1}',
                  subtitle: Vocab.unit(nu.$1, nu.$2).take(5).map((w) => w.en).join(' • '),
                  onTap: () => push(context, UnitPage(book: nu.$1, unit: nu.$2)),
                ),
              MenuTile(
                icon: Icons.auto_stories_rounded,
                color: Colors.teal,
                title: 'داستان TPRS: ${st.titleFa}',
                subtitle: 'شنیدن، پاسخ به سؤال‌های چرخشی و بازگویی',
                onTap: () => push(context, TprsSession(story: st)),
              ),
              [
                MenuTile(icon: Icons.pin_rounded, color: Colors.indigo, title: 'چالش روز: باشگاه اعداد', subtitle: 'thirteen یا thirty؟',
                    onTap: () => push(context, QuizRunner(title: 'باشگاه اعداد', items: ListeningHub.numbers(), skill: 'listening'))),
                MenuTile(icon: Icons.warning_amber_rounded, color: kBad, title: 'چالش روز: تله فینگلیش', subtitle: 'اشتباهات رایج فارسی‌زبان‌ها',
                    onTap: () => push(context, QuizRunner(title: 'تله فینگلیش', items: WritingHub.traps(), skill: 'writing'))),
                MenuTile(icon: Icons.record_voice_over_rounded, color: Colors.deepOrange, title: 'چالش روز: سایه‌خوانی', subtitle: 'تکرار جملات و نمره تلفظ',
                    onTap: () => push(context, SpeakDrill(title: 'سایه‌خوانی', items: (List<SpeakItem>.from(Content.shadow)..shuffle()).take(6).toList()))),
                MenuTile(icon: Icons.edit_note_rounded, color: Colors.pink, title: 'چالش روز: دیکته', subtitle: 'بشنو و بنویس',
                    onTap: () => push(context, QuizRunner(title: 'دیکته', items: ListeningHub.dictation(n: 6), skill: 'listening'))),
              ][dayIdx],
              const SectionTitle('هفته اخیر'),
              Card(
                elevation: 0,
                color: kBrand.withAlpha(15),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: SizedBox(
                    height: 110,
                    child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      for (var k = 0; k < 7; k++)
                        Expanded(
                          child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                            Text('${week[k]}', style: const TextStyle(fontSize: 10)),
                            const SizedBox(height: 2),
                            Container(
                              height: 4 + 70 * (week[k] / max(1, wmax)),
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                color: week[k] >= goal ? kGood : kBrand.withAlpha(k == 6 ? 255 : 140),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(k == 6 ? 'امروز' : '${6 - k}ر', style: const TextStyle(fontSize: 10)),
                          ]),
                        ),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: _quick(context, Icons.headphones_rounded, 'شنیدن', Colors.indigo, () => push(context, const ListeningHub()))),
                Expanded(child: _quick(context, Icons.mic_rounded, 'گفتن', Colors.deepOrange, () => push(context, const SpeakingHub()))),
                Expanded(child: _quick(context, Icons.menu_book_rounded, 'خواندن', Colors.teal, () => push(context, const ReadingHub()))),
                Expanded(child: _quick(context, Icons.edit_rounded, 'نوشتن', Colors.pink, () => push(context, const WritingHub()))),
              ]),
              const SizedBox(height: 8),
              MenuTile(icon: Icons.video_call_rounded, color: kBrand2, title: 'کلاس آنلاین استاد ${Store.teacherName}', subtitle: 'ورود سریع به کلاس زنده', onTap: () => goTab(3)),
            ]),
          ),
        );
      },
    );
  }

  Widget _pill(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 12)),
      );

  Widget _quick(BuildContext c, IconData ic, String t, Color col, VoidCallback f) => Padding(
        padding: const EdgeInsets.all(4),
        child: InkWell(
          onTap: f,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(color: col.withAlpha(30), borderRadius: BorderRadius.circular(16)),
            child: Column(children: [Icon(ic, color: col), const SizedBox(height: 4), Text(t, style: const TextStyle(fontSize: 13))]),
          ),
        ),
      );
}

// ============================ SKILLS ============================
class SkillsPage extends StatelessWidget {
  const SkillsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مهارت‌ها')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.15,
          children: [
            _big(context, Icons.headphones_rounded, 'Listening', 'شنیدن', Colors.indigo, 'listening', const ListeningHub()),
            _big(context, Icons.mic_rounded, 'Speaking', 'گفتن', Colors.deepOrange, 'speaking', const SpeakingHub()),
            _big(context, Icons.menu_book_rounded, 'Reading', 'خواندن', Colors.teal, 'reading', const ReadingHub()),
            _big(context, Icons.edit_rounded, 'Writing', 'نوشتن', Colors.pink, 'writing', const WritingHub()),
          ],
        ),
        const SizedBox(height: 8),
        MenuTile(icon: Icons.auto_stories_rounded, color: kBrand, title: 'داستان‌گویی TPRS', subtitle: 'یادگیری طبیعی زبان با داستان و سؤال‌های چرخشی', onTap: () => push(context, const TprsHub())),
        MenuTile(icon: Icons.healing_rounded, color: Colors.deepOrange, title: 'دکتر لهجه 🩺', subtitle: 'درمان لهجه ایرانی: W/V، TH، i/ee، خوشه صامت، تکیه', onTap: () => push(context, const AccentHub())),
        const SectionTitle('آزمون‌ها'),
        MenuTile(icon: Icons.psychology_alt_rounded, color: kAccent, title: 'آزمون تعیین سطح', subtitle: Store.placed ? 'سطح فعلی: ${Store.levelName(Store.level)} — دوباره بسنج' : 'هنوز انجام نشده', onTap: () => push(context, const PlacementTest())),
        MenuTile(
          icon: Icons.workspace_premium_rounded,
          color: Colors.brown,
          title: 'آزمون جامع مهارت‌ها',
          subtitle: 'ترکیبی از واژگان، شنیدن، نوشتن و گرامر سطح تو (۲۰ سؤال)',
          onTap: () {
            final r = Random();
            final b = Store.level.clamp(0, 5);
            final items = <QItem>[
              ...wordQuiz(Vocab.books[b], 8, rnd: r),
              ...ListeningHub.dictation(n: 3),
              ...WritingHub.traps(n: 4),
              ...ListeningHub.numbers(n: 2),
              ...WritingHub.translation(tiles: false, n: 3),
            ];
            push(context, QuizRunner(title: 'آزمون جامع', items: items, skill: 'exam'));
          },
        ),
      ]),
    );
  }

  Widget _big(BuildContext c, IconData ic, String en, String fa, Color col, String skill, Widget page) => InkWell(
        onTap: () => push(c, page),
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [col, col.withAlpha(170)], begin: Alignment.topRight, end: Alignment.bottomLeft),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(ic, color: Colors.white, size: 34),
            const Spacer(),
            Text(fa, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
            Text(en, style: const TextStyle(color: Colors.white70)),
            Text('${Store.skillXp(skill)} XP', style: const TextStyle(color: Colors.white, fontSize: 12)),
          ]),
        ),
      );
}

class SpeakingHub extends StatelessWidget {
  const SpeakingHub({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مهارت گفتن (Speaking)')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const InfoBox('تشخیص گفتار از سرویس گفتار گوشی استفاده می‌کند. برای استفاده بدون اینترنت: تنظیمات ← Google ← Voice ← Offline speech recognition ← English را دانلود کن.'),
        MenuTile(
          icon: Icons.record_voice_over_rounded,
          color: Colors.deepOrange,
          title: 'سایه‌خوانی (Shadowing)',
          subtitle: 'بشنو، همزمان تکرار کن، نمره کلمه‌به‌کلمه بگیر',
          onTap: () => push(context, SpeakDrill(title: 'سایه‌خوانی', items: (List<SpeakItem>.from(Content.shadow)..shuffle()).take(8).toList())),
        ),
        MenuTile(icon: Icons.healing_rounded, color: kBad, title: 'دکتر لهجه', subtitle: 'تمرین صداهای سخت برای فارسی‌زبان‌ها', onTap: () => push(context, const AccentHub())),
        const SectionTitle('نقش‌آفرینی (مکالمه واقعی)'),
        for (final r in Content.roleplays)
          MenuTile(
            icon: Icons.theater_comedy_rounded,
            color: Colors.indigo,
            title: '${r.titleFa} — ${r.title}',
            subtitle: r.scene,
            onTap: () => push(context, SpeakDrill(title: r.titleFa, intro: r.scene, items: r.turns)),
          ),
        const SectionTitle('۶۰ ثانیه صحبت آزاد'),
        for (final t in Content.talks)
          MenuTile(
            icon: Icons.timer_rounded,
            color: Colors.teal,
            title: t[0],
            subtitle: t[1],
            onTap: () => push(context, TalkPage(topic: t)),
          ),
      ]),
    );
  }
}

// ============================ PROFILE ============================
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  void _r() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    Store.tick.addListener(_r);
  }

  @override
  void dispose() {
    Store.tick.removeListener(_r);
    super.dispose();
  }

  Future<void> _editName() async {
    final c = TextEditingController(text: Store.name);
    await showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('نام تو'),
        content: TextField(controller: c, autofocus: true),
        actions: [
          FilledButton(
              onPressed: () {
                Store.name = c.text.trim();
                Navigator.pop(d);
              },
              child: const Text('ذخیره')),
        ],
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    const skills = [
      ['vocab', 'واژگان'],
      ['listening', 'شنیدن'],
      ['speaking', 'گفتن'],
      ['reading', 'خواندن'],
      ['writing', 'نوشتن'],
      ['tprs', 'داستان'],
      ['exam', 'آزمون'],
    ];
    final maxSk = max(1, skills.map((s) => Store.skillXp(s[0])).reduce(max));
    return Scaffold(
      appBar: AppBar(title: const Text('پروفایل و تنظیمات')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(
          leading: const CircleAvatar(radius: 26, backgroundColor: kBrand, child: Icon(Icons.person, color: Colors.white)),
          title: Text(Store.name.isEmpty ? 'زبان‌آموز شاوکس' : Store.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          subtitle: Text('سطح ${Store.levelName(Store.level)} • ${Store.xp} XP'),
          trailing: IconButton(icon: const Icon(Icons.edit), onPressed: _editName),
        ),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _stat('🔥 زنجیره', '${Store.streak} روز'),
          _stat('🏆 بهترین', '${Store.bestStreak} روز'),
          _stat('📚 یادگرفته', '${Store.learnedCount}'),
          _stat('💎 تسلط', '${Store.masteredCount}'),
        ]),
        const SectionTitle('امتیاز مهارت‌ها'),
        for (final s in skills)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 70, child: Text(s[1])),
              Expanded(child: LinearProgressIndicator(value: Store.skillXp(s[0]) / maxSk, minHeight: 10, borderRadius: BorderRadius.circular(8))),
              SizedBox(width: 60, child: Text(' ${Store.skillXp(s[0])}', textAlign: TextAlign.left)),
            ]),
          ),
        const SectionTitle('تنظیمات صدا'),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'en-US', label: Text('آمریکایی 🇺🇸')),
            ButtonSegment(value: 'en-GB', label: Text('بریتانیایی 🇬🇧')),
          ],
          selected: {Store.accent},
          onSelectionChanged: (v) {
            setState(() => Store.accent = v.first);
            Voice.say('Hello! This is my accent.');
          },
        ),
        const SizedBox(height: 8),
        Text('سرعت گفتار: ${(Store.rate * 100).round()}'),
        Slider(
          value: Store.rate,
          min: 0.2,
          max: 0.7,
          divisions: 10,
          onChanged: (v) => setState(() => Store.rate = v),
          onChangeEnd: (v) => Voice.say('This is the new speaking speed.'),
        ),
        const SectionTitle('هدف روزانه'),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 30, label: Text('سبک ۳۰')),
            ButtonSegment(value: 60, label: Text('معمولی ۶۰')),
            ButtonSegment(value: 120, label: Text('جدی ۱۲۰')),
          ],
          selected: {Store.dailyGoal},
          onSelectionChanged: (v) {
            setState(() => Store.dailyGoal = v.first);
            Store.refresh();
          },
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          title: const Text('حالت تاریک'),
          value: Store.dark.value,
          onChanged: (v) => setState(() => Store.setDark(v)),
        ),
        ListTile(
          leading: const Icon(Icons.psychology_alt_rounded),
          title: const Text('آزمون تعیین سطح دوباره'),
          onTap: () => push(context, const PlacementTest()).then((_) {
            if (mounted) setState(() {});
          }),
        ),
        ListTile(
          leading: const Icon(Icons.layers_rounded),
          title: const Text('تغییر دستی سطح'),
          trailing: DropdownButton<int>(
            value: Store.level,
            items: [for (var i = 0; i < 6; i++) DropdownMenuItem(value: i, child: Text(Store.levelName(i)))],
            onChanged: (v) {
              if (v == null) return;
              setState(() => Store.level = v);
              Store.refresh();
            },
          ),
        ),
        ListTile(
          leading: const Icon(Icons.delete_forever_rounded, color: kBad),
          title: const Text('پاک کردن همه پیشرفت‌ها'),
          onTap: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('مطمئنی؟'),
                content: const Text('همه امتیازها، کارت‌های مرور و تنظیمات پاک می‌شوند.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('نه')),
                  FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('پاک کن')),
                ],
              ),
            );
            if (ok == true) {
              await Store.resetAll();
              if (mounted) setState(() {});
            }
          },
        ),
        const SectionTitle('درباره شاوکس'),
        const InfoBox(
            'Shavix — آموزش انگلیسی برای فارسی‌زبان‌ها.\n'
            '۳۶۰۰ واژه با معنی فارسی، مرور فاصله‌دار هوشمند، داستان‌گویی TPRS با موتور سؤال چرخشی، دکتر لهجه ویژه فارسی‌زبان‌ها، '
            'تله فینگلیش، دیکته و باشگاه اعداد، تندخوانی، نقش‌آفرینی گفتاری و کلاس آنلاین زنده.\n'
            'همه بخش‌های آموزشی بدون اینترنت کار می‌کنند؛ فقط کلاس آنلاین به اینترنت نیاز دارد.',
            icon: Icons.info_outline_rounded,
            color: kBrand),
      ]),
    );
  }

  Widget _stat(String a, String b) => Container(
        width: 160,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: kBrand.withAlpha(20), borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a), Text(b, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))]),
      );
}

// ============================ ONBOARDING ============================
class Onboarding extends StatefulWidget {
  final VoidCallback onDone;
  const Onboarding({super.key, required this.onDone});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final ctrl = TextEditingController();

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  void _finish({required bool test}) {
    Store.name = ctrl.text.trim();
    Store.onboarded = true;
    if (test) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlacementTest(onDone: () {
            Navigator.of(context).pop();
            widget.onDone();
          })));
    } else {
      Store.level = 0;
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const SizedBox(height: 30),
          Center(
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [kBrand, kBrand2]), borderRadius: BorderRadius.circular(32)),
              child: const Center(child: Text('S', style: TextStyle(color: Colors.white, fontSize: 64, fontWeight: FontWeight.w900))),
            ),
          ),
          const SizedBox(height: 16),
          const Center(child: En('Shavix', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: kBrand))),
          const Center(child: Text('انگلیسی را مثل زبان مادری‌ات یاد بگیر', style: TextStyle(fontSize: 16))),
          const SizedBox(height: 26),
          const InfoBox('شنیدن، گفتن، خواندن و نوشتن — با داستان، بازی و تمرین‌های مخصوص فارسی‌زبان‌ها. تقریباً همه چیز بدون اینترنت.', icon: Icons.auto_awesome_rounded, color: kBrand),
          const SizedBox(height: 10),
          TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'اسمت چیست؟', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person_rounded))),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
            onPressed: () => _finish(test: true),
            icon: const Icon(Icons.psychology_alt_rounded),
            label: const Text('آزمون تعیین سطح (پیشنهادی)'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: () => _finish(test: false),
            child: const Text('از صفر شروع می‌کنم'),
          ),
        ]),
      ),
    );
  }
}
