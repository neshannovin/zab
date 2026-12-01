import 'dart:math';
import 'package:flutter/material.dart';
import '../core/store.dart';
import '../data/content.dart';
import 'accent.dart';
import 'common.dart';
import 'quiz.dart';
import 'reading.dart';

class ListeningHub extends StatelessWidget {
  const ListeningHub({super.key});

  static List<QItem> dictation({int n = 8}) {
    final r = Random();
    final lv = Store.level;
    final pool = <String>[
      for (final s in Content.stories)
        if ((s.level - lv).abs() <= 1) ...s.lines.map((l) => l.en),
      ...Content.shadow.map((e) => e.en),
    ]..shuffle(r);
    return [
      for (final t in pool.take(n))
        QItem(sub: 'جمله‌ای را که می‌شنوی کامل بنویس (علائم نگارشی مهم نیست).', audio: t, accept: [t]),
    ];
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// Endless generator — numbers are a classic weak point for Persian speakers.
  static List<QItem> numbers({int n = 12}) {
    final r = Random();
    final out = <QItem>[];
    for (var k = 0; k < n; k++) {
      switch (r.nextInt(5)) {
        case 0:
          final teen = 13 + r.nextInt(7);
          final ty = (teen - 10) * 10;
          final pick = r.nextBool() ? teen : ty;
          out.add(QItem(sub: 'عدد را با رقم بنویس (teen یا ty؟ به تکیه دقت کن)', audio: '$pick', accept: ['$pick']));
          break;
        case 1:
          final d = 1 + r.nextInt(99), c = r.nextInt(4) * 25;
          final ok = '\$$d.${_two(c)}';
          final d2 = d < 20 && d > 12 ? (d - 10) * 10 : d + 1;
          final opts = <String>{ok, '\$$d2.${_two(c)}', '\$$d.${_two((c + 50) % 100)}'}.toList();
          out.add(QItem.mcq(sub: 'قیمت را انتخاب کن', audio: 'It costs $d dollars${c > 0 ? ' and $c cents' : ''}.', opts: opts, r: r));
          break;
        case 2:
          final y = 1950 + r.nextInt(80);
          out.add(QItem(sub: 'سال را با رقم بنویس', audio: 'in $y', accept: ['$y', 'in $y']));
          break;
        case 3:
          final h = 1 + r.nextInt(12), m = r.nextInt(12) * 5;
          final ok = '$h:${_two(m)}';
          final o2 = '$h:${_two((m + 30) % 60)}';
          final o3 = '${h == 12 ? 1 : h + 1}:${_two(m)}';
          final say = m == 0 ? "It's $h o'clock." : "It's $h ${m < 10 ? 'oh $m' : '$m'}.";
          out.add(QItem.mcq(sub: 'ساعت چند است؟', audio: say, opts: <String>{ok, o2, o3}.toList(), r: r));
          break;
        default:
          final digits = List<int>.generate(7, (_) => r.nextInt(10)).join();
          out.add(QItem(sub: 'شماره تلفن را بنویس (فقط رقم)', audio: digits.split('').join(' '), accept: [digits], rate: 0.45));
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مهارت شنیدن (Listening)')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const InfoBox('همه تمرین‌های این بخش آفلاین هستند و با موتور صوتی خود گوشی پخش می‌شوند. لهجه آمریکایی/بریتانیایی و سرعت را از «پروفایل» تنظیم کن.'),
        MenuTile(
          icon: Icons.edit_note_rounded,
          title: 'دیکته هوشمند',
          subtitle: 'بشنو، بنویس، مقایسه کلمه‌به‌کلمه ببین',
          onTap: () => push(context, QuizRunner(title: 'دیکته', items: dictation(), skill: 'listening')),
        ),
        MenuTile(
          icon: Icons.pin_rounded,
          color: Colors.teal,
          title: 'باشگاه اعداد',
          subtitle: 'thirteen یا thirty؟ قیمت، ساعت، سال، تلفن — بی‌نهایت سؤال',
          onTap: () => push(context, QuizRunner(title: 'باشگاه اعداد', items: numbers(), skill: 'listening')),
        ),
        MenuTile(
          icon: Icons.hearing_rounded,
          color: Colors.deepOrange,
          title: 'دکتر لهجه (جفت‌های کمینه)',
          subtitle: 'ship/sheep, west/vest, think/sink',
          onTap: () => push(context, const AccentHub()),
        ),
        const SectionTitle('داستان شنیداری (اول بشنو، بعد ببین)'),
        for (final s in Content.stories)
          MenuTile(
            icon: Icons.headphones_rounded,
            color: Colors.indigo,
            title: s.title,
            subtitle: 'سطح ${Store.levelName(s.level)}',
            onTap: () => push(context, Reader(story: s, listenMode: true)),
          ),
      ]),
    );
  }
}
