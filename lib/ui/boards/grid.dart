import 'package:material_ui/material_ui.dart';
import '../../engine/engine.dart';
import '../kit.dart';
import 'base.dart';

class TicBoard extends BoardW {
  const TicBoard(super.x, {super.key});
  @override
  State<TicBoard> createState() => _Tic();
}

class _Tic extends BoardS<TicBoard> {
  @override
  void onStep() {
    Snd.play('tap');
    if (v['last'] != null) {
      a.duration = const Duration(milliseconds: 280);
      WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? a.forward(from: 0) : null);
    }
  }

  void draw(Canvas c, double w) {
    final n = v['w'] as int, u = w / n, b = v['b'] as List;
    for (var i = 1; i < n; i++) {
      c.drawPath(Path()..moveTo(u * i, u * .1)..quadraticBezierTo(u * i + (i.isEven ? 4 : -4), w / 2, u * i, w - u * .1), pen(ink, w * .011));
      c.drawPath(Path()..moveTo(u * .1, u * i)..quadraticBezierTo(w / 2, u * i + (i.isEven ? -4 : 4), w - u * .1, u * i), pen(ink, w * .011));
    }
    for (var i = 0; i < b.length; i++) {
      if (b[i] == -1) continue;
      final o = Offset((i % n + .5) * u, (i ~/ n + .5) * u), k = i == v['last'] ? a.value : 1.0, r = u * .27;
      if (b[i] == 0) {
        final p = pen(red, u * .1);
        c.drawLine(o - Offset(r, r), o - Offset(r, r) + Offset(2 * r, 2 * r) * (k * 2).clamp(0, 1).toDouble(), p);
        if (k > .5) c.drawLine(o + Offset(r, -r), o + Offset(r, -r) + Offset(-2 * r, 2 * r) * (k * 2 - 1), p);
      } else {
        c.drawArc(Rect.fromCircle(center: o, radius: r), -1.5, 6.29 * k, false, pen(blue, u * .1));
      }
    }
    final l = v['line'] as List?;
    if (l != null) {
      Offset p(int i) => Offset((i % n + .5) * u, (i ~/ n + .5) * u);
      final p0 = p(l.first as int), p1 = p(l.last as int), d = (p1 - p0) / (p1 - p0).distance * u * .35;
      c.drawLine(p0 - d, Offset.lerp(p0 - d, p1 + d, a.value)!, pen(green, u * .07));
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(14),
        child: Pad(draw, repaint: a, label: 'কাটাকুটির ঘর', onTap: (o) {
          final n = v['w'] as int;
          final i = (o.dy * n).floor().clamp(0, n - 1) * n + (o.dx * n).floor().clamp(0, n - 1);
          if (x.mine && v['b'][i] == -1) x.send(i);
        }),
      );
}

class BoxesBoard extends BoardW {
  const BoxesBoard(super.x, {super.key});
  @override
  State<BoxesBoard> createState() => _Boxes();
}

class _Boxes extends BoardS<BoxesBoard> {
  @override
  void onStep() => Snd.play(v['last'] != null && Boxes.boxesOf(v['g'] as int, v['last'] as int).any((b) => v['box'][b] != -1) ? 'take' : 'tap');

  static const pad = .06;
  (Offset, Offset) edge(int e) {
    final g = v['g'] as int, u = (1 - pad * 2) / g, h = g * (g + 1);
    if (e < h) {
      final o = Offset(pad + (e % g) * u, pad + (e ~/ g) * u);
      return (o, o + Offset(u, 0));
    }
    e -= h;
    final o = Offset(pad + (e % (g + 1)) * u, pad + (e ~/ (g + 1)) * u);
    return (o, o + Offset(0, u));
  }

  void tap(Offset o) {
    if (!x.mine) return;
    var best = .09, hit = -1;
    for (var e = 0; e < (v['e'] as List).length; e++) {
      if (v['e'][e] != -1) continue;
      final (p, q) = edge(e);
      final d = ((p + q) / 2 - o).distance;
      if (d < best) {
        best = d;
        hit = e;
      }
    }
    if (hit >= 0) x.send(hit);
  }

  void draw(Canvas c, double w) {
    final g = v['g'] as int, u = (1 - pad * 2) / g * w;
    for (var b = 0; b < g * g; b++) {
      final o = v['box'][b] as int;
      if (o == -1) continue;
      final r = Rect.fromLTWH(pad * w + (b % g) * u, pad * w + (b ~/ g) * u, u, u);
      c.drawRect(r, fill(seatColors[o].withValues(alpha: .24)));
      drawText(c, x.names[o].characters.first, r.center, hs(u * .42, seatColors[o]));
    }
    for (var e = 0; e < (v['e'] as List).length; e++) {
      final o = v['e'][e] as int;
      final (p, q) = edge(e);
      if (o == -1) {
        c.drawLine(Offset.lerp(p, q, .2)! * w, Offset.lerp(p, q, .8)! * w, pen(const Color(0xffc7d2e6), w * .006));
      } else {
        if (e == v['last']) c.drawLine(p * w, q * w, pen(const Color(0x88f0a81c), w * .034));
        c.drawLine(p * w, q * w, pen(seatColors[o], w * .014));
      }
    }
    for (var i = 0; i < (g + 1) * (g + 1); i++) {
      c.drawCircle(Offset(pad * w + (i % (g + 1)) * u, pad * w + (i ~/ (g + 1)) * u), w * .015, fill(ink));
    }
  }

  @override
  Widget build(BuildContext context) => Pad(draw, onTap: tap, label: 'ঘর দখলের বোর্ড');
}
