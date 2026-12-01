import 'package:flutter/material.dart';
import '../core/store.dart';
import '../core/voice.dart';

const kBrand = Color(0xFF5B3FD9);
const kBrand2 = Color(0xFF8E6BFF);
const kAccent = Color(0xFFFFB020);
const kGood = Color(0xFF1FA971);
const kBad = Color(0xFFE5484D);

/// English text (always left-to-right inside the RTL app).
class En extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? align;
  const En(this.text, {super.key, this.style, this.align});
  @override
  Widget build(BuildContext context) =>
      Text(text, textDirection: TextDirection.ltr, style: style, textAlign: align ?? TextAlign.left);
}

class SpeakButton extends StatelessWidget {
  final String text;
  final double? rate;
  final double size;
  final Color? color;
  const SpeakButton(this.text, {super.key, this.rate, this.size = 24, this.color});
  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'پخش',
        iconSize: size,
        color: color ?? kBrand,
        icon: Icon(rate != null && rate! < 0.35 ? Icons.slow_motion_video_rounded : Icons.volume_up_rounded),
        onPressed: () => Voice.say(text, rate: rate),
      );
}

Future<T?> push<T>(BuildContext c, Widget w) => Navigator.of(c).push<T>(MaterialPageRoute(builder: (_) => w));

class MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color color;
  final VoidCallback onTap;
  final Widget? trailing;
  const MenuTile({super.key, required this.icon, required this.title, this.subtitle, this.color = kBrand, required this.onTap, this.trailing});
  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: color.withAlpha(22),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(subtitle!, style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
                ],
              ]),
            ),
            trailing ?? const Icon(Icons.chevron_left_rounded),
          ]),
        ),
      ),
    );
  }
}

class InfoBox extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  const InfoBox(this.text, {super.key, this.icon = Icons.lightbulb_outline_rounded, this.color = kAccent});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(color: color.withAlpha(30), borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(height: 1.6))),
        ]),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      );
}

/// Colored word chips: green = matched, red = missed.
class WordDiff extends StatelessWidget {
  final List<String> words;
  final List<bool> ok;
  const WordDiff(this.words, this.ok, {super.key});
  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Wrap(spacing: 6, runSpacing: 6, children: [
          for (var i = 0; i < words.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: (ok[i] ? kGood : kBad).withAlpha(36),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(words[i], style: TextStyle(color: ok[i] ? kGood : kBad, fontWeight: FontWeight.w600)),
            ),
        ]),
      );
}

/// Shows a result dialog and awards XP.
Future<void> showResult(BuildContext context,
    {required int correct, required int total, required String skill, String? note}) async {
  final pct = total == 0 ? 0 : (correct * 100 / total).round();
  final xp = correct * 2 + (pct == 100 ? 5 : 0);
  await Store.addXp(xp, skill: skill);
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(pct >= 80 ? 'عالی بود! 🎉' : (pct >= 50 ? 'خوب بود! 👏' : 'ادامه بده، داری یاد می‌گیری 💪')),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('$correct از $total درست ($pct٪)', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text('+$xp امتیاز تجربه (XP)', style: const TextStyle(color: kBrand, fontWeight: FontWeight.bold)),
        if (note != null) ...[const SizedBox(height: 10), Text(note, textAlign: TextAlign.center)],
      ]),
      actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('باشه'))],
    ),
  );
}

class MicButton extends StatelessWidget {
  final bool active;
  final VoidCallback onTap;
  final double size;
  const MicButton({super.key, required this.active, required this.onTap, this.size = 74});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? kBad : kBrand,
            boxShadow: [BoxShadow(color: (active ? kBad : kBrand).withAlpha(90), blurRadius: active ? 24 : 10, spreadRadius: active ? 4 : 0)],
          ),
          child: Icon(active ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: size * 0.48),
        ),
      );
}

void toast(BuildContext c, String msg) {
  ScaffoldMessenger.of(c).hideCurrentSnackBar();
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
}
