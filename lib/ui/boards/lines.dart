import 'package:material_ui/material_ui.dart';
import '../../engine/engine.dart';
import '../art.dart';
import '../kit.dart';
import 'base.dart';

/// ষোলো গুটি আর বাঘবন্দি: দুটোই দাগ-কাটা বোর্ড
class GeoBoard extends BoardW {
  const GeoBoard(super.x, {super.key});
  @override
  State<GeoBoard> createState() => _Geo();
}

class _Geo extends BoardS<GeoBoard> {
  int? sel;
  bool get bagh => x.g.id == 'bagh';
  Geo get geo => bagh ? Geo.square : Geo.sholo;
  bool get flip => !bagh && x.bottom == 1;
  double get ratio => bagh ? 1 : .64;

  Offset at(int i, double w) {
    final p = geo.pts[i];
    var o = bagh ? Offset((p[0] + .6) / 5.2, (p[1] + .6) / 5.2) : Offset((p[0] + .55) / 5.1, (p[1] + 2.5) / 5.76);
    if (flip) o = Offset(1 - o.dx, 1 / ratio - o.dy);
    return o * w;
  }

  List<int> to(int i) => bagh ? Bagh.targets(v, i) : Guti.targets(v, i);

  @override
  void onStep() {
    sel = v['chain'] as int?;
    final l = v['last'];
    Snd.play(l?['over'] != null ? 'take' : 'tap');
  }

  void tap(Offset o) {
    if (!x.mine || a.isAnimating) return;
    var best = .1, hit = -1;
    for (var i = 0; i < geo.pts.length; i++) {
      final d = (at(i, 1) - o).distance;
      if (d < best) {
        best = d;
        hit = i;
      }
    }
    if (hit < 0) return setState(() => sel = v['chain'] as int?);
    final b = v['b'] as List;
    if (bagh && v['tiger'] != x.me && v['hand'] > 0) {
      if (b[hit] == -1) x.send(hit);
      return;
    }
    if (sel != null && to(sel!).contains(hit)) {
      x.send([sel, hit]);
    } else if (to(hit).isNotEmpty) {
      setState(() => sel = hit);
    }
  }

  void draw(Canvas c, double w) {
    final h = w / ratio;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, h), const Radius.circular(6)), fill(const Color(0xfff6e8c9)));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(1, 1, w - 2, h - 2), const Radius.circular(6)), pen(const Color(0xff8a5a24), 3));
    final p = pen(const Color(0xff6d4a22), w * .007);
    for (final l in geo.lines) {
      c.drawLine(at(l.first, w), at(l.last, w), p);
    }
    final b = v['b'] as List, r = w * (bagh ? .072 : .062), l = v['last'];
    final anim = a.value < 1 && l?['from'] != null;
    final tg = sel != null && !a.isAnimating && x.mine ? to(sel!) : const <int>[];
    if (l != null && l['from'] != null) c.drawCircle(at(l['from'] as int, w), r * .5, fill(const Color(0x66e0a21b)));
    void piece(int who, Offset o, bool glow) {
      if (!bagh) return disc(c, o, r * .8, who == 0 ? red : blue, glow: glow);
      if (glow) c.drawCircle(o, r * 1.2, fill(const Color(0xfff0a81c)));
      final q = Rect.fromCircle(center: o, radius: r * (who == 1 ? 1.08 : .85));
      if (who == 0) c.drawCircle(o, r * .95, fill(const Color(0xffdce8d8)));
      who == 1 ? drawTiger(c, q) : drawGoat(c, q);
    }

    for (var i = 0; i < b.length; i++) {
      if (b[i] == -1) {
        c.drawCircle(at(i, w), w * .011, fill(const Color(0xff6d4a22)));
        continue;
      }
      if (anim && l['to'] == i) continue;
      final movable = x.mine && !a.isAnimating && sel == null && to(i).isNotEmpty && (!bagh || v['turn'] == v['tiger']);
      if (movable) c.drawCircle(at(i, w), r * 1.05, pen(const Color(0xaaf0a81c), 3));
      piece(b[i] as int, at(i, w), sel == i);
    }
    if (anim) {
      final k = Curves.easeInOut.transform(a.value);
      if (l['over'] != null && k < .7) piece(bagh ? 0 : 1 - (b[l['to']] as int), at(l['over'] as int, w), false);
      piece(b[l['to']] as int, Offset.lerp(at(l['from'] as int, w), at(l['to'] as int, w), k)!, false);
    }
    for (final t in tg) {
      c.drawCircle(at(t, w), w * .03, fill(green));
      c.drawCircle(at(t, w), w * .03, pen(Colors.white, 2));
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = v['b'] as List;
    int cnt(int k) => b.where((e) => e == k).length;
    return Column(children: [
      Expanded(child: Pad(draw, onTap: tap, repaint: a, ratio: ratio)),
      SizedBox(
        height: 54,
        child: Center(
          child: x.mine && v['chain'] != null
              ? Chip2('আর খাব না, থামি', () => x.send('stop'), icon: Icons.front_hand)
              : Text(
                  bagh
                      ? 'হাতে ছাগল ${bn(v['hand'])}টা   •   বাঘ খেয়েছে ${bn(v['eaten'])}/${bn(5)}   •   বন্দি বাঘ ${bn(Bagh.trapped(b))}'
                      : 'লাল গুটি ${bn(cnt(0))}   •   নীল গুটি ${bn(cnt(1))}',
                  textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ),
    ]);
  }
}

class ChessBoard extends BoardW {
  const ChessBoard(super.x, {super.key});
  @override
  State<ChessBoard> createState() => _Chess();
}

class _Chess extends BoardS<ChessBoard> {
  int? sel;
  late List<int> legal = Chess.pos(v).legal();
  bool get flip => x.bottom != v['white'];

  @override
  void onStep() {
    sel = null;
    legal = Chess.pos(v).legal();
    Snd.play(v['check'] == true ? 'turn' : v['last']?['take'] != 0 ? 'take' : 'tap');
  }

  Offset at(int q) => flip ? Offset(7.0 - (q & 7), 7.0 - (q >> 3)) : Offset((q & 7) + 0.0, (q >> 3) + 0.0);

  Future<void> tap(Offset o) async {
    if (!x.mine || a.isAnimating) return;
    var cx = (o.dx * 8).floor().clamp(0, 7), cy = (o.dy * 8).floor().clamp(0, 7);
    if (flip) {
      cx = 7 - cx;
      cy = 7 - cy;
    }
    final q = cy * 8 + cx;
    final ms = legal.where((m) => m & 63 == sel && (m >> 6 & 63) == q).toList();
    if (ms.isEmpty) {
      setState(() => sel = legal.any((m) => m & 63 == q) ? q : null);
      return;
    }
    if (ms.length == 1) {
      x.send(ms.first);
      return;
    }
    final w = v['w'] == true;
    final p = await showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: paper,
        title: Text('বোড়ে কী হবে?', style: hs(24)),
        content: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final k in const [5, 4, 3, 2])
            InkWell(onTap: () => Navigator.pop(c, k), child: Art((g, r) => drawChess(g, w ? k : -k, r), size: 58)),
        ]),
      ),
    );
    if (p != null && mounted && x.mine) x.send(ms.firstWhere((m) => m >> 12 == p));
  }

  void draw(Canvas c, double w) {
    final u = w / 8, b = v['b'] as List, l = v['last'];
    Rect rc(int q) => (at(q) * u) & Size(u, u);
    final king = v['check'] == true ? b.indexOf(v['w'] == true ? 6 : -6) : -1;
    for (var q = 0; q < 64; q++) {
      final lightSq = (q + (q >> 3)).isEven;
      c.drawRect(rc(q), fill(lightSq ? const Color(0xffeef2f7) : const Color(0xff7fa595)));
      if (l != null && (l['from'] == q || l['to'] == q)) c.drawRect(rc(q), fill(const Color(0x66e0b62b)));
      if (q == sel) c.drawRect(rc(q), fill(const Color(0xaaf0a81c)));
      if (q == king) c.drawRect(rc(q), fill(const Color(0x99ba2b2b)));
    }
    final anim = a.value < 1 && l != null;
    for (var q = 0; q < 64; q++) {
      if (b[q] == 0 || (anim && q == l['to'])) continue;
      drawChess(c, b[q] as int, rc(q));
    }
    if (anim) {
      final k = Curves.easeInOut.transform(a.value);
      if (l['take'] != 0 && k < .8 && b[l['to']] != 0) drawChess(c, l['take'] as int, rc(l['to'] as int));
      drawChess(c, b[l['to']] as int, Rect.lerp(rc(l['from'] as int), rc(l['to'] as int), k)!);
    }
    if (sel != null && x.mine) {
      for (final m in legal.where((m) => m & 63 == sel)) {
        final q = m >> 6 & 63;
        b[q] == 0 ? c.drawCircle(rc(q).center, u * .15, fill(const Color(0xcc1f7a4d))) : c.drawCircle(rc(q).center, u * .44, pen(const Color(0xcc1f7a4d), u * .08));
      }
    }
    c.drawRect(Offset.zero & Size(w, w), pen(ink, 2));
  }

  @override
  Widget build(BuildContext context) {
    final lost = (v['lost'] as List).cast<int>().toList()..sort((a, b) => b.abs() - a.abs());
    Widget row(bool white) => SizedBox(
          height: 26,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final p in lost.where((p) => p > 0 == white)) Flexible(child: Art((c, r) => drawChess(c, p, r), size: 24)),
          ]),
        );
    return Column(children: [
      row(!flip),
      Expanded(child: Pad(draw, onTap: tap, repaint: a, label: 'দাবার বোর্ড')),
      row(flip),
    ]);
  }
}
