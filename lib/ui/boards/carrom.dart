import 'dart:math';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import '../../engine/engine.dart';
import '../kit.dart';
import 'base.dart';

class CarromBoard extends BoardW {
  const CarromBoard(super.x, {super.key});
  @override
  State<CarromBoard> createState() => _Carrom();
}

class _Carrom extends BoardS<CarromBoard> {
  static const frame = 46.0, full = Sim.w + frame * 2;
  Sim? sim;
  Ticker? tk;
  int view = 0; // কার দিক থেকে দেখছি
  double sx = 370;
  Offset? from, pull;
  final rep = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    view = Carrom.side(v, x.me);
  }

  @override
  void onStep() {
    final l = v['last'];
    from = pull = null;
    if (l == null) {
      sim = null;
      view = Carrom.side(v, x.me);
      return;
    }
    final seat = l['seat'] as int;
    view = Carrom.side(v, x.pass ? seat : x.me);
    final s = Carrom.simOf(v, seat, l['m'] as List, l['before'] as List);
    sim = s;
    tk?.dispose();
    var lastHit = 0;
    tk = createTicker((e) {
      final want = e.inMicroseconds / 1e6 / Sim.dt;
      var on = true;
      double hit = 0;
      while (on && s.steps < want) {
        on = s.step();
        hit = max(hit, s.hit);
      }
      if (hit > 120 && s.steps - lastHit > 18) {
        lastHit = s.steps;
        Snd.play('tap');
      }
      rep.value++;
      if (!on) {
        tk?.stop();
        if (s.inn.any((i) => i)) Snd.play(s.inn[0] ? 'bad' : 'take');
        Future.delayed(const Duration(milliseconds: 250), () {
          if (!mounted || sim != s) return;
          setState(() {
            sim = null;
            view = Carrom.side(v, x.me);
            sx = 370;
          });
        });
      }
    })
      ..start();
  }

  @override
  void dispose() {
    tk?.dispose();
    super.dispose();
  }

  bool get can => x.mine && sim == null;
  bool get clear {
    final p = Carrom.toBoard(sx, Carrom.base, view);
    return Carrom.clear(v['coins'] as List, p[0], p[1], Sim.rs);
  }

  /// টানার উল্টো দিকে মার; দৈর্ঘ্য ০-১
  Offset? get aim {
    if (pull == null) return null;
    var d = -pull! / 260;
    if (d.distance > 1) d = d / d.distance;
    return d.distance < .07 || d.dy > -.03 ? null : d;
  }

  void draw(Canvas c, double w) {
    c.scale(w / full);
    c.drawRRect(RRect.fromLTRBR(0, 0, full, full, const Radius.circular(26)), fill(const Color(0xff5a3216)));
    c.translate(frame, frame);
    const k = Sim.w;
    c.drawRect(const Rect.fromLTWH(0, 0, k, k), fill(const Color(0xffecd09a)));
    for (final p in const [Offset(Sim.pc, Sim.pc), Offset(k - Sim.pc, Sim.pc), Offset(Sim.pc, k - Sim.pc), Offset(k - Sim.pc, k - Sim.pc)]) {
      c.drawCircle(p, Sim.pocket + 3, fill(const Color(0xff1d120a)));
    }
    final thin = pen(const Color(0xff3b2412), 2.4);
    for (var i = 0; i < 4; i++) {
      c.save();
      c.translate(k / 2, k / 2);
      c.rotate(i * pi / 2);
      c.translate(-k / 2, -k / 2);
      c.drawLine(const Offset(Carrom.lo, 638), const Offset(Carrom.hi, 638), thin);
      c.drawLine(const Offset(Carrom.lo, 606), const Offset(Carrom.hi, 606), thin);
      for (final e in const [Carrom.lo, Carrom.hi]) {
        c.drawCircle(Offset(e, Carrom.base), 16, fill(const Color(0xffba2b2b)));
        c.drawCircle(Offset(e, Carrom.base), 16, thin);
      }
      c.drawLine(const Offset(92, 648), const Offset(210, 530), thin);
      c.restore();
    }
    c.drawCircle(const Offset(k / 2, k / 2), 84, thin);
    c.drawCircle(const Offset(k / 2, k / 2), 17, fill(const Color(0xffd98a7a)));

    void coin(int t, double bx, double by) {
      final e = Carrom.toEye(bx, by, view), o = Offset(e[0], e[1]);
      const cols = [Color(0xff2a2430), Color(0xfffaf3df), Color(0xffc22a3a), Color(0xff2f6fb0)];
      final r = t == 3 ? Sim.rs : Sim.rc;
      c.drawCircle(o + const Offset(1.5, 3), r, fill(const Color(0x55000000)));
      c.drawCircle(o, r, fill(cols[t]));
      c.drawCircle(o, r - 1, pen(const Color(0xaa2a1a0c), 1.6));
      c.drawCircle(o, r * .58, pen(Color.lerp(cols[t], t == 1 ? Colors.black : Colors.white, .4)!, 2));
    }

    final s = sim;
    if (s != null) {
      for (var i = s.t.length - 1; i >= 0; i--) {
        if (!s.inn[i]) coin(s.t[i], s.x[i], s.y[i]);
      }
      return;
    }
    for (final q in v['coins'] as List) {
      coin(q[0] as int, (q[1] as num).toDouble(), (q[2] as num).toDouble());
    }
    if (!x.mine) return;
    final o = Offset(sx, Carrom.base), d = aim;
    if (d != null) {
      // প্রথম যে গুটিতে বা দেয়ালে লাগবে সেই পর্যন্ত
      final u = d / d.distance;
      var far = 2000.0;
      Offset? hit;
      for (final q in v['coins'] as List) {
        final e = Carrom.toEye((q[1] as num).toDouble(), (q[2] as num).toDouble(), view);
        final r = Offset(e[0], e[1]) - o, al = r.dx * u.dx + r.dy * u.dy, pe2 = r.distanceSquared - al * al;
        const rr = Sim.rs + Sim.rc;
        if (al > 0 && pe2 < rr * rr && al - sqrt(rr * rr - pe2) < far) {
          far = al - sqrt(rr * rr - pe2);
          hit = Offset(e[0], e[1]);
        }
      }
      for (final (p, q) in [(o.dx, u.dx), (o.dy, u.dy)]) {
        if (q.abs() > 1e-6) {
          final m = ((q > 0 ? k - Sim.rs : Sim.rs) - p) / q;
          if (m < far) {
            far = m;
            hit = null;
          }
        }
      }
      final e = o + u * far;
      for (var t = 30.0; t < far; t += 22) {
        c.drawCircle(o + u * t, 3, fill(const Color(0xcc1d2b5c)));
      }
      c.drawCircle(e, Sim.rs, pen(const Color(0xcc1d2b5c), 2.5));
      if (hit != null) c.drawLine(hit, hit + (hit - e) / (hit - e).distance * 70, pen(red, 4));
      final col = Color.lerp(green, red, d.distance)!;
      c.drawLine(o, o - d * 90, pen(col, 9));
    }
    c.drawCircle(o + const Offset(1.5, 3), Sim.rs, fill(const Color(0x55000000)));
    c.drawCircle(o, Sim.rs, fill(clear ? const Color(0xff2f6fb0) : red));
    c.drawCircle(o, Sim.rs * .58, pen(Colors.white, 2.5));
    c.drawCircle(o, Sim.rs + 5, pen(const Color(0xfff0a81c), 3.5));
  }

  @override
  Widget build(BuildContext context) {
    final l = v['last'];
    final note = sim == null && l != null ? '${l['note'] ?? ''}' : '';
    return Column(children: [
      Expanded(
        child: LayoutBuilder(builder: (_, k) {
          final w = min(k.maxWidth, k.maxHeight), z = full / w;
          return Center(
            child: SizedBox(
              width: w, height: w,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (d) {
                  if (!can) return;
                  setState(() {
                    from = d.localPosition * z;
                    pull = Offset.zero;
                  });
                },
                onPanUpdate: (d) => can && from != null ? setState(() => pull = d.localPosition * z - from!) : null,
                onPanCancel: () => setState(() => from = pull = null),
                onPanEnd: (_) {
                  final d = aim;
                  setState(() => from = pull = null);
                  if (d == null || !can) return;
                  if (!clear) return toast(context, 'এখানে গুটি আছে, স্ট্রাইকার সরাও।');
                  double q(double a) => (a * 10000).truncate() / 10000;
                  x.send([q(sx), q(d.dx), q(d.dy)]);
                },
                child: Pad(draw, repaint: rep, label: 'ক্যারম বোর্ড'),
              ),
            ),
          );
        }),
      ),
      SizedBox(
        height: 78,
        child: can
            ? Column(children: [
                SizedBox(
                  height: 44,
                  child: SliderTheme(
                    data: const SliderThemeData(activeTrackColor: line, inactiveTrackColor: line, thumbColor: Color(0xff2f6fb0), trackHeight: 8,
                        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 15)),
                    child: Slider(value: sx, min: Carrom.lo, max: Carrom.hi, onChanged: (e) => setState(() => sx = e), semanticFormatterCallback: (_) => 'স্ট্রাইকারের জায়গা'),
                  ),
                ),
                Text(note.isNotEmpty ? note : 'পট্টি ধরে স্ট্রাইকার সরাও, বোর্ড পেছনে টেনে ছাড়ো',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, color: inkSoft, fontWeight: FontWeight.w600)),
              ])
            : Center(child: Text(note, style: const TextStyle(fontWeight: FontWeight.w600))),
      ),
    ]);
  }
}
