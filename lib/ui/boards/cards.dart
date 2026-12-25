import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../engine/engine.dart';
import '../art.dart';
import '../kit.dart';
import 'base.dart';

/// রং, মান
(int, String) face(String game, int c) => game == 'c29'
    ? (c ~/ 8, const ['7', '8', 'Q', 'K', '10', 'A', '9', 'J'][c % 8])
    : (c ~/ 13, const ['2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K', 'A'][c % 13]);

class CardW extends StatelessWidget {
  const CardW(this.game, this.card, {super.key, this.w = 52, this.dim = false, this.onTap});
  final String game;
  final int card;
  final double w;
  final bool dim;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final (s, r) = face(game, card);
    final col = s == 1 || s == 2 ? red : dark;
    return Semantics(
      button: onTap != null,
      label: '${suitNames[s]} $r',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: w, height: w * 1.4,
          decoration: BoxDecoration(
            color: dim ? const Color(0xffdfe4ee) : Colors.white,
            borderRadius: BorderRadius.circular(w * .12),
            border: Border.all(color: onTap != null ? const Color(0xffe09a10) : line, width: onTap != null ? 2 : 1),
            boxShadow: const [BoxShadow(color: Color(0x441d2b5c), blurRadius: 3, offset: Offset(0, 1))],
          ),
          child: Stack(children: [
            Positioned(
              left: w * .09, top: w * .02,
              child: Text(r, style: TextStyle(fontFamily: 'Siliguri', fontWeight: FontWeight.w600, fontSize: w * .4, height: 1.2, color: col, letterSpacing: r == '10' ? -1.5 : 0)),
            ),
            Positioned(left: w * .1, top: w * .5, child: Art((c, q) => drawSuit(c, s, q), size: w * .26)),
            Positioned(right: w * .08, bottom: w * .08, child: Art((c, q) => drawSuit(c, s, q), size: w * .5)),
          ]),
        ),
      ),
    );
  }
}

class CardsBoard extends BoardW {
  const CardsBoard(super.x, {super.key});
  @override
  State<CardsBoard> createState() => _Cards();
}

class _Cards extends BoardS<CardsBoard> {
  bool get t29 => x.g.id == 'c29';
  int call = 2;

  @override
  void onStep() {
    if (v['phase'] == 'play' || v['phase'] == 'trick') Snd.play('card');
    if (x.mine && v['phase'] == 'bid') Snd.play('turn');
  }

  String under(int s) {
    if (t29) {
      if (v['phase'] == 'bid') return v['said'][s] == null ? '' : v['said'][s] == 'pass' ? 'পাস' : 'ডাক ${bn(v['said'][s])}';
      return v['bidder'] == s ? 'ডাক ${bn(v['bid'])}' : '';
    }
    final b = v['bids'][s];
    return b == null ? '' : v['phase'] == 'bid' ? 'কল ${bn(b)}' : '${bn(v['won'][s])}/${bn(b)}';
  }

  Widget seat(int s) {
    final act = x.g.active(v).contains(s) && v['phase'] != 'deal';
    final u = under(s);
    return Container(
      constraints: const BoxConstraints(maxWidth: 112),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: act ? const Color(0xfff0a81c) : const Color(0xdd1a4236), borderRadius: BorderRadius.circular(6),
        border: Border.all(color: t29 ? (s % 2 == x.me % 2 ? const Color(0xff9ed8ba) : const Color(0xfff0b0a8)) : Colors.transparent, width: 2),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(s == x.me ? 'আপনি' : x.names[s], maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: act ? ink : Colors.white, fontWeight: FontWeight.w600, fontSize: 14, height: 1.35)),
        if (u.isNotEmpty) Text(u, style: hs(16, act ? ink : const Color(0xffffdf8e)).copyWith(height: 1.2)),
      ]),
    );
  }

  Widget table() => LayoutBuilder(builder: (_, k) {
        final w = k.maxWidth, h = k.maxHeight, cw = min(56.0, min(w * .16, h * .22));
        const dir = [Offset(0, 1), Offset(-1, 0), Offset(0, -1), Offset(1, 0)];
        final trick = v['trick'] as List;
        final won = v['phase'] == 'trick' ? v['win'] : null;
        return Container(
          decoration: BoxDecoration(color: const Color(0xff2f7a63), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xff7a4b20), width: 5)),
          child: Stack(clipBehavior: Clip.none, children: [
            for (var i = 0; i < 4; i++)
              Align(alignment: Alignment(dir[i].dx * .97, dir[i].dy * .96), child: seat((x.me + i) % 4)),
            for (final t in trick)
              () {
                final i = ((t[0] as int) - x.me) % 4;
                return Align(
                  alignment: Alignment(dir[i].dx * min(.42, cw * 2.4 / w), dir[i].dy * .3),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('${v['round']}-${t[1]}'),
                    tween: Tween(begin: 1, end: 0),
                    duration: const Duration(milliseconds: 230),
                    curve: Curves.easeOut,
                    builder: (_, e, c) => Transform.translate(offset: dir[i] * (e * 70), child: c),
                    child: Container(
                      decoration: BoxDecoration(boxShadow: won == t[0] ? const [BoxShadow(color: Color(0xfff0c040), blurRadius: 14, spreadRadius: 4)] : null),
                      child: CardW(x.g.id, t[1] as int, w: cw),
                    ),
                  ),
                );
              }(),
            if (t29 && (v['phase'] == 'play' || v['phase'] == 'trick')) Align(alignment: const Alignment(-.96, -.96), child: trumpBox()),
            if (v['phase'] == 'deal') Center(child: result()),
          ]),
        );
      });

  Widget trumpBox() {
    final t = v['trump'] as int?, shown = v['shown'] == true;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: const Color(0xeef8fafd), borderRadius: BorderRadius.circular(6)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          Text(shown ? 'তুরুপ ' : t != null ? 'গোপন ' : 'তুরুপ ?', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          if (t != null) Art((c, r) => drawSuit(c, t, r), size: 20),
        ]),
        Text('${bn(v['pts'][x.me % 2])} : ${bn(v['pts'][1 - x.me % 2])}', style: const TextStyle(fontSize: 13)),
      ]),
    );
  }

  Widget result() {
    String txt;
    if (t29) {
      final r = v['res'];
      final mine = r['team'] == x.me % 2;
      txt = '${mine ? 'আপনার দল' : 'প্রতিপক্ষ'} ${bn(r['need'])} ডেকে ${bn(r['got'])} পেয়েছে\n${r['ok'] ? 'ডাক পূরণ, +১' : 'ডাক ফেল, −১'}';
    } else {
      final h = (v['hist'] as List).last as List;
      txt = [for (var i = 0; i < 4; i++) '${i == x.me ? 'আপনি' : x.names[i]}: ${h[i] > 0 ? '+' : ''}${bn(h[i])}'].join('\n');
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(8)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(txt, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.5)),
        const SizedBox(height: 10),
        Go('পরের দান', () => x.send('next'), size: 18),
      ]),
    );
  }

  Widget hand() => LayoutBuilder(builder: (_, k) {
        final h = (v['hands'][x.me] as List).cast<int>();
        final play = x.mine && v['phase'] == 'play';
        final ok = play ? (t29 ? Twenty9.legal(h, v['trick'] as List) : CallBridge.legal(h, v['trick'] as List)) : const <int>[];
        final two = h.length > 8, per = two ? (h.length + 1) ~/ 2 : h.length;
        final cw = min(62.0, (k.maxWidth - 4) / (two ? 7 : 8) - 4);
        Widget row(List<int> cs) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final c in cs)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: CardW(x.g.id, c, w: cw, dim: play && !ok.contains(c), onTap: ok.contains(c) ? () => x.send(c) : null),
                ),
            ]);
        return Column(mainAxisSize: MainAxisSize.min, children: [
          row(h.take(per).toList()),
          if (two) Padding(padding: const EdgeInsets.only(top: 4), child: row(h.skip(per).toList())),
        ]);
      });

  Widget? controls() {
    if (!x.mine) return null;
    if (v['phase'] == 'bid' && !t29) {
      return FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Chip2('−', call > 1 ? () => setState(() => call--) : null),
        SizedBox(width: 52, child: Text(bn(call), textAlign: TextAlign.center, style: hs(32))),
        Chip2('+', call < 13 ? () => setState(() => call++) : null),
        const SizedBox(width: 14),
        Go('কল দাও', () => x.send(call), size: 19),
      ]));
    }
    if (v['phase'] == 'bid') {
      final lo = max(16, (v['bid'] as int) + 1);
      return Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
        for (var b = lo; b <= min(28, lo + 3); b++) Chip2('ডাক ${bn(b)}', () => x.send(b)),
        Chip2('পাস', () => x.send('pass'), on: true),
      ]);
    }
    if (v['phase'] == 'trump') {
      return Wrap(spacing: 10, alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
        const Text('তুরুপ:', style: TextStyle(fontWeight: FontWeight.w600)),
        for (var s = 0; s < 4; s++)
          Semantics(
            button: true, label: suitNames[s],
            child: Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(side: const BorderSide(color: line, width: 2), borderRadius: BorderRadius.circular(6)),
              child: InkWell(onTap: () => x.send(s), child: Padding(padding: const EdgeInsets.all(9), child: Art((c, r) => drawSuit(c, s, r), size: 34))),
            ),
          ),
      ]);
    }
    if (t29 && Twenty9.canAsk(v, x.me)) return Go('তুরুপ দেখাও', () => x.send('show'), color: blue, size: 18);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = controls();
    return Column(children: [
      Expanded(child: table()),
      const SizedBox(height: 8),
      if (c != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: c),
      hand(),
    ]);
  }
}
