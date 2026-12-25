import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const desk = Color(0xff2d6a58), deskDark = Color(0xff235545), paper = Color(0xfff8fafd), rule = Color(0xffd9e4f2);
const marginRed = Color(0xffe58a94), ink = Color(0xff1d2b5c), inkSoft = Color(0xff56618a), line = Color(0xffa9b6d3);
const gold = Color(0xff96650a), blue = Color(0xff1b52bd), red = Color(0xffba2b2b), grey = Color(0xff454757), green = Color(0xff1f7a4d);

/// খেলোয়াড়দের রং, আসন ধরে
const seatColors = [red, blue, green, gold, Color(0xff7a3b9a), grey];

const head = 'Atma';

String bn(Object n) => '$n'.replaceAllMapped(RegExp('[0-9]'), (m) => String.fromCharCode(0x9e6 + int.parse(m[0]!))).replaceAll('-', '−');

TextStyle hs(double size, [Color c = ink]) =>
    TextStyle(fontFamily: head, fontWeight: FontWeight.w700, fontSize: size, height: 1.3, color: c);

late SharedPreferences prefs;

class Snd {
  static final _p = <String, AudioPlayer>{};
  static bool get on => prefs.getBool('snd') ?? true;
  static Future<void> play(String n) async {
    if (!on) return;
    try {
      final p = _p[n] ??= AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
      await p.stop();
      await p.play(AssetSource('snd/$n.wav'));
    } catch (_) {
      // শব্দ না বাজলেও খেলা চলবে
    }
  }
}

/// স্কুলের খাতার পাতা
class PaperPainter extends CustomPainter {
  const PaperPainter({this.margin = 28});
  final double margin;
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = paper);
    final p = Paint()..color = rule;
    for (var y = 31.0; y < s.height; y += 32) {
      c.drawLine(Offset(0, y), Offset(s.width, y), p);
    }
    if (margin > 0) c.drawLine(Offset(margin, 0), Offset(margin, s.height), Paint()..color = marginRed);
  }

  @override
  bool shouldRepaint(PaperPainter o) => o.margin != margin;
}

class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.child, this.margin = 28, this.padding});
  final Widget child;
  final double margin;
  final EdgeInsets? padding;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x660c2f25), blurRadius: 18, offset: Offset(0, 6))]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: CustomPaint(
            painter: PaperPainter(margin: margin),
            child: Padding(padding: padding ?? EdgeInsets.fromLTRB(margin + 14, 24, 16, 28), child: child),
          ),
        ),
      );
}

/// প্রধান বোতাম
class Go extends StatelessWidget {
  const Go(this.label, this.onTap, {super.key, this.color = red, this.size = 21});
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onTap == null ? .55 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            boxShadow: [BoxShadow(color: Color.lerp(color, Colors.black, .35)!, offset: const Offset(0, 3))],
          ),
          child: Material(
            color: color,
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 46),
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                child: Center(widthFactor: 1, heightFactor: 1, child: Text(label, textAlign: TextAlign.center, style: hs(size, Colors.white))),
              ),
            ),
          ),
        ),
      );
}

/// ছোট বোতাম / বাছাই
class Chip2 extends StatelessWidget {
  const Chip2(this.label, this.onTap, {super.key, this.on = false, this.icon});
  final String label;
  final VoidCallback? onTap;
  final bool on;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Semantics(
        selected: on,
        button: true,
        child: Material(
          color: on ? ink : Colors.white,
          shape: RoundedRectangleBorder(side: BorderSide(color: on ? ink : line, width: 2), borderRadius: BorderRadius.circular(6)),
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
              child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                if (icon != null) Padding(padding: const EdgeInsets.only(right: 6), child: Icon(icon, size: 20, color: on ? Colors.white : ink)),
                Flexible(child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: on ? Colors.white : ink, fontWeight: FontWeight.w600, height: 1.4))),
              ]),
            ),
          ),
        ),
      );
}

InputDecoration field(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: inkSoft),
      filled: true,
      fillColor: Colors.white,
      counterText: '',
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: line, width: 2), borderRadius: BorderRadius.circular(6)),
      focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: ink, width: 2), borderRadius: BorderRadius.circular(6)),
    );

/// ক্যানভাসে লেখা, মাঝ বরাবর
void drawText(Canvas c, String t, Offset at, TextStyle st, {double max = 400}) {
  final p = TextPainter(text: TextSpan(text: t, style: st), textDirection: TextDirection.ltr, textAlign: TextAlign.center)..layout(maxWidth: max);
  p.paint(c, at - Offset(p.width / 2, p.height / 2));
}

Paint fill(Color c) => Paint()..color = c;
Paint pen(Color c, double w) => Paint()
  ..color = c
  ..strokeWidth = w
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void toast(BuildContext c, String t) => ScaffoldMessenger.of(c)
  ..clearSnackBars()
  ..showSnackBar(SnackBar(
    content: Text(t, style: const TextStyle(fontFamily: 'Siliguri', fontSize: 16, color: Colors.white)),
    backgroundColor: ink, behavior: SnackBarBehavior.floating, duration: const Duration(milliseconds: 2200),
  ));
