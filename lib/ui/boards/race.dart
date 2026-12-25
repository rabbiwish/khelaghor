import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../engine/engine.dart';
import '../kit.dart';
import 'base.dart';

const ludoColors = [red, green, Color(0xffe0a21b), blue];

void drawDice(Canvas c, Rect r, int f, Color edge) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(r.width * .2));
  c.drawRRect(rr.shift(Offset(0, r.width * .05)), fill(const Color(0x55000000)));
  c.drawRRect(rr, fill(Colors.white));
  c.drawRRect(rr, pen(edge, r.width * .06));
  const at = {
    1: [[1, 1]], 2: [[0, 0], [2, 2]], 3: [[0, 0], [1, 1], [2, 2]], 4: [[0, 0], [0, 2], [2, 0], [2, 2]],
    5: [[0, 0], [0, 2], [1, 1], [2, 0], [2, 2]], 6: [[0, 0], [0, 1], [0, 2], [2, 0], [2, 1], [2, 2]],
  };
  for (final p in at[f] ?? const <List<int>>[]) {
    c.drawCircle(r.topLeft + Offset((p[0] + 1) * r.width / 4, (p[1] + 1) * r.width / 4), r.width * .085, fill(f == 1 ? red : ink));
  }
}

/// ছক্কা আর তার বোতাম
class DiceBar extends StatelessWidget {
  const DiceBar({super.key, required this.face, required this.anim, required this.rolling, required this.color, required this.onRoll, required this.text});
  final int face;
  final Animation<double> anim;
  final bool Function() rolling;
  final Color color;
  final VoidCallback? onRoll;
  final String text;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 74,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Semantics(
            button: true,
            label: 'ছক্কা চালুন',
            child: GestureDetector(
              onTap: onRoll,
              child: SizedBox(
                width: 66, height: 66,
                child: AnimatedBuilder(
                  animation: anim,
                  builder: (_, _) {
                    final ro = rolling();
                    final f = ro ? Random((anim.value * 60).floor()).nextInt(6) + 1 : face;
                    return Transform.rotate(
                      angle: ro ? anim.value * 14 : 0,
                      child: CustomPaint(painter: _Dice(f, onRoll != null ? const Color(0xfff0a81c) : color)),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Flexible(child: onRoll != null ? Go('ছক্কা চালো', onRoll) : Text(text, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}

class _Dice extends CustomPainter {
  _Dice(this.f, this.c);
  final int f;
  final Color c;
  @override
  void paint(Canvas k, Size s) => drawDice(k, Rect.fromLTWH(5, 5, s.width - 10, s.width - 10), f == 0 ? 1 : f, c);
  @override
  bool shouldRepaint(_Dice o) => o.f != f || o.c != c;
}

class LudoBoard extends BoardW {
  const LudoBoard(super.x, {super.key});
  @override
  State<LudoBoard> createState() => _Ludo();
}

class _Ludo extends BoardS<LudoBoard> {
  static final List<List<int>> path = () {
    final p = <List<int>>[];
    void go(int x, int y, int dx, int dy, int n) {
      for (var i = 0; i < n; i++) {
        p.add([x + dx * i, y + dy * i]);
      }
    }

    go(6, 13, 0, -1, 5);
    go(5, 8, -1, 0, 6);
    go(0, 7, 0, -1, 1);
    go(0, 6, 1, 0, 6);
    go(6, 5, 0, -1, 6);
    go(7, 0, 1, 0, 1);
    go(8, 0, 0, 1, 6);
    go(9, 6, 1, 0, 6);
    go(14, 7, 0, 1, 1);
    go(14, 8, -1, 0, 6);
    go(8, 9, 0, 1, 6);
    go(7, 14, -1, 0, 1);
    go(6, 14, 0, -1, 1);
    return p;
  }();

  int get spin => (4 - (v['col'][x.bottom] as int)) % 4;

  static Offset rot(Offset o, int k) {
    for (var i = 0; i < k % 4; i++) {
      o = Offset(15 - o.dy, o.dx);
    }
    return o;
  }

  /// গুটির জায়গা, ১৫×১৫ মাপে (ঘরের মাঝখান)
  Offset at(int col, int tok, int pos) {
    Offset o;
    if (pos < 0) {
      o = Offset(3 + (tok.isEven ? -1.05 : 1.05), 12 + (tok < 2 ? -1.05 : 1.05));
    } else if (pos <= 50) {
      final c = path[pos];
      o = Offset(c[0] + .5, c[1] + .5);
    } else if (pos < 56) {
      o = Offset(7.5, 13.5 - (pos - 51));
    } else {
      o = Offset(7.5 + (tok - 1.5) * .5, 8.55);
    }
    return rot(o, (col + spin) % 4);
  }

  double get t0 => v['last']?['quick'] == true ? 0 : 650;

  @override
  void onStep() {
    final l = v['last'];
    if (l == null) return;
    if (l['quick'] != true) Snd.play('dice');
    if (l['tok'] != null) {
      Future.delayed(Duration(milliseconds: ms - 150), () {
        if (mounted) Snd.play((l['cap'] as List).isNotEmpty ? 'take' : 'tap');
      });
    }
  }

  void draw(Canvas c, double w) {
    final u = w / 15;
    Offset p(Offset o) => o * u;
    c.drawRect(Offset.zero & Size(w, w), fill(Colors.white));
    for (var k = 0; k < 4; k++) {
      final col = ludoColors[k], r = (k + spin) % 4;
      Rect rc(double x, double y, double s, [double? h]) =>
          Rect.fromPoints(p(rot(Offset(x, y), r)), p(rot(Offset(x + s, y + (h ?? s)), r)));
      c.drawRect(rc(0, 9, 6), fill(col));
      c.drawRRect(RRect.fromRectAndRadius(rc(.9, 9.9, 4.2), Radius.circular(u * .5)), fill(Colors.white));
      for (var t = 0; t < 4; t++) {
        c.drawCircle(p(at(k, t, -1)), u * .62, fill(Color.lerp(col, Colors.white, .72)!));
      }
      c.drawRect(rc(6, 13, 1), fill(col));
      c.drawRect(rc(7, 9, 1, 5), fill(col));
      c.drawPath(
          Path()
            ..moveTo(p(rot(const Offset(6, 9), r)).dx, p(rot(const Offset(6, 9), r)).dy)
            ..lineTo(p(rot(const Offset(9, 9), r)).dx, p(rot(const Offset(9, 9), r)).dy)
            ..lineTo(w / 2, w / 2)
            ..close(),
          fill(col));
    }
    final g = pen(const Color(0xff8593b5), 1);
    for (var i = 0; i < 52; i++) {
      final o = rot(Offset(path[i][0] + .5, path[i][1] + .5), spin);
      c.drawRect(Rect.fromCenter(center: p(o), width: u, height: u), g);
      if (Ludo.safe.contains(i)) star(c, p(o), u * .36, i % 13 == 0 ? Colors.white : const Color(0xff8593b5));
    }
    for (var k = 0; k < 4; k++) {
      for (var i = 1; i < 6; i++) {
        c.drawRect(Rect.fromCenter(center: p(rot(Offset(7.5, 8.5 + i), k)), width: u, height: u), g);
      }
    }
    c.drawRect(Offset.zero & Size(w, w), pen(ink, 2));

    final l = v['last'];
    final moving = l?['tok'] != null && a.value < 1;
    final spots = <String, List<List<dynamic>>>{};
    final list = <List<dynamic>>[]; // [col, center, glow]
    final n = (v['pos'] as List).length;
    for (var s = 0; s < n; s++) {
      final col = v['col'][s] as int;
      for (var t = 0; t < 4; t++) {
        var pos = v['pos'][s][t] as int;
        Offset? o;
        if (moving && l['seat'] == s && l['tok'] == t) {
          final from = l['from'] as int, to = l['to'] as int;
          final steps = from < 0 ? 1 : to - from;
          final k = seg(t0, t0 + steps * 150) * steps;
          final f = k.floor().clamp(0, steps - 1), e = k - f;
          final p0 = at(col, t, from < 0 ? -1 : from + f), p1 = at(col, t, from < 0 ? 0 : from + f + 1);
          o = Offset.lerp(p0, p1, e)! - Offset(0, sin(e * pi) * .35);
        } else if (moving && (l['cap'] as List).any((q) => q[0] == s && q[1] == t)) {
          final q = (l['cap'] as List).firstWhere((q) => q[0] == s && q[1] == t);
          final k = seg(ms - 450.0, ms.toDouble());
          o = Offset.lerp(at(col, t, q[2] as int), at(col, t, -1), k);
        }
        final glow = x.mine && a.value == 1 && v['phase'] == 'move' && x.me == s && (v['can'] as List).contains(t);
        final e = [col, o ?? at(col, t, pos), glow];
        list.add(e);
        if (o == null && pos >= 0 && pos < 56) (spots['${(e[1] as Offset).dx.round()},${(e[1] as Offset).dy.floor()}'] ??= []).add(e);
      }
    }
    for (final g in spots.values) {
      if (g.length < 2) continue;
      for (var i = 0; i < g.length; i++) {
        g[i][1] = (g[i][1] as Offset) + Offset((i - (g.length - 1) / 2) * (.5 / (g.length - 1) + .08), (i.isEven ? -.1 : .1));
      }
    }
    list.sort((a, b) => (a[2] ? 1 : 0) - (b[2] ? 1 : 0));
    for (final e in list) {
      final col = ludoColors[e[0] as int];
      c.drawCircle(p(e[1] as Offset), u * .44, fill(Colors.white));
      disc(c, p(e[1] as Offset), u * .38, Color.lerp(col, Colors.black, .18)!, glow: e[2] as bool);
    }
  }

  static void star(Canvas c, Offset o, double r, Color col) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final q = i.isEven ? r : r * .45, t = -pi / 2 + i * pi / 5;
      i == 0 ? p.moveTo(o.dx + q * cos(t), o.dy + q * sin(t)) : p.lineTo(o.dx + q * cos(t), o.dy + q * sin(t));
    }
    c.drawPath(p..close(), fill(col));
  }

  void tap(Offset o) {
    if (!x.mine || v['phase'] != 'move' || a.isAnimating) return;
    var best = 1.3, tok = -1;
    for (final t in v['can'] as List) {
      final d = (at(v['col'][x.me] as int, t as int, v['pos'][x.me][t] as int) - o * 15).distance;
      if (d < best) {
        best = d;
        tok = t;
      }
    }
    if (tok >= 0) x.send(tok);
  }

  @override
  Widget build(BuildContext context) {
    final l = v['last'];
    return Column(children: [
      Expanded(child: Pad(draw, onTap: tap, repaint: a, label: 'লুডুর বোর্ড')),
      AnimatedBuilder(
        animation: a,
        builder: (_, _) => DiceBar(
          face: (l?['dice'] ?? 1) as int,
          anim: a,
          rolling: () => a.isAnimating && l != null && l['quick'] != true && a.value * ms < 500,
          color: ludoColors[v['col'][(l?['seat'] ?? v['turn']) as int] as int],
          onRoll: x.mine && v['phase'] == 'roll' && !a.isAnimating ? () => x.send('roll') : null,
          text: x.mine && v['phase'] == 'move' ? 'জ্বলজ্বলে গুটিতে চাপ দাও' : (l?['note'] ?? '') as String,
        ),
      ),
    ]);
  }
}

class SnakesBoard extends BoardW {
  const SnakesBoard(super.x, {super.key});
  @override
  State<SnakesBoard> createState() => _Snakes();
}

class _Snakes extends BoardS<SnakesBoard> {
  @override
  void onStep() {
    final l = v['last'];
    if (l == null) return;
    Snd.play('dice');
    if (l['to'] != l['mid']) {
      Future.delayed(Duration(milliseconds: max(0, ms - 700)), () {
        if (mounted) Snd.play(l['to'] > l['mid'] ? 'turn' : 'bad');
      });
    }
  }

  static Offset cell(num n) {
    if (n <= 0) return const Offset(-.1, 9.5);
    final k = n.toInt() - 1, r = k ~/ 10, c = k % 10;
    return Offset((r.isEven ? c : 9 - c) + .5, 9.5 - r);
  }

  void draw(Canvas c, double w) {
    final u = w / 10.6;
    c.translate(u * .6, 0);
    const tint = [Color(0xfffdf3d3), Color(0xffe3f0e6), Color(0xffe4ebf8), Color(0xfff8e4e4)];
    for (var n = 1; n <= 100; n++) {
      final o = cell(n) * u;
      final r = Rect.fromCenter(center: o, width: u, height: u);
      c.drawRect(r, fill(tint[(n * 7 + n ~/ 10) % 4]));
      c.drawRect(r, pen(const Color(0xffb9c6df), 1));
      drawText(c, bn(n), o + Offset(-u * .22, -u * .28), TextStyle(fontFamily: 'Siliguri', fontSize: u * .27, color: inkSoft, height: 1.1));
    }
    Snakes.jumps.forEach((f, t) {
      final p = cell(f) * u, q = cell(t) * u, d = q - p, l = d.distance, nx = Offset(-d.dy, d.dx) / l;
      if (t > f) {
        final wd = nx * u * .17;
        final wood = pen(const Color(0xff8a5a24), u * .075);
        c.drawLine(p + wd, q + wd, wood);
        c.drawLine(p - wd, q - wd, wood);
        final k = (l / (u * .42)).floor();
        for (var i = 1; i < k; i++) {
          final m = p + d * (i / k);
          c.drawLine(m + wd, m - wd, pen(const Color(0xffb27a3a), u * .06));
        }
      } else {
        final col = [const Color(0xff2f7d4f), const Color(0xff8d3a6b), const Color(0xffb3541e)][f % 3];
        final path = Path()..moveTo(p.dx, p.dy);
        const seg = 26;
        for (var i = 1; i <= seg; i++) {
          final k = i / seg;
          final m = p + d * k + nx * sin(k * pi * max(2, (l / u / 1.4).round())) * u * .24 * (1 - k * .4);
          path.lineTo(m.dx, m.dy);
        }
        c.drawPath(path, pen(Color.lerp(col, Colors.black, .3)!, u * .2));
        c.drawPath(path, pen(col, u * .14));
        c.drawCircle(p, u * .19, fill(col));
        c.drawCircle(p + nx * u * .08, u * .045, fill(Colors.white));
        c.drawCircle(p - nx * u * .08, u * .045, fill(Colors.white));
        c.drawLine(p - d / l * u * .19, p - d / l * u * .32, pen(red, u * .035));
      }
    });
    c.drawRect(Rect.fromLTWH(0, 0, u * 10, u * 10), pen(ink, 2));
    final l = v['last'], ps = v['pos'] as List;
    for (var s = 0; s < ps.length; s++) {
      var o = cell(ps[s] as int);
      if (a.value < 1 && l != null && l['seat'] == s) {
        final from = l['from'] as int, mid = l['mid'] as int, st = mid - from;
        if (st > 0) {
          final k = seg(700, 700 + st * 170.0) * st, f = k.floor().clamp(0, st - 1);
          o = Offset.lerp(cell(from + f), cell(from + f + 1), k - f)! - Offset(0, sin((k - f) * pi) * .3);
        }
        if (l['to'] != mid) {
          final k = seg(700 + st * 170.0 + 150, ms.toDouble());
          if (k > 0) o = Offset.lerp(cell(mid), cell(l['to'] as int), k)!;
        }
      }
      final same = [for (var q = 0; q < ps.length; q++) if (ps[q] == ps[s]) q];
      final sh = ps[s] == 0 ? Offset(-.1, -.55 * s) : (same.length > 1 ? Offset((same.indexOf(s) - (same.length - 1) / 2) * .24, .1) : const Offset(0, .08));
      disc(c, (o + sh) * u, u * .27, seatColors[s], glow: x.mine && s == x.me && !a.isAnimating);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = v['last'];
    return Column(children: [
      Expanded(child: Pad(draw, repaint: a, ratio: 1.06, label: 'সাপলুডুর বোর্ড')),
      const SizedBox(height: 6),
      AnimatedBuilder(
        animation: a,
        builder: (_, _) => DiceBar(
          face: (l?['dice'] ?? 1) as int, anim: a,
          rolling: () => a.isAnimating && a.value * ms < 550,
          color: seatColors[(l?['seat'] ?? v['turn']) as int],
          onRoll: x.mine && !a.isAnimating ? () => x.send('roll') : null,
          text: (l?['note'] ?? '') as String,
        ),
      ),
    ]);
  }
}
