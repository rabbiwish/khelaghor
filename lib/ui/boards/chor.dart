import 'package:material_ui/material_ui.dart';
import '../../engine/engine.dart';
import '../../session.dart';
import '../art.dart';
import '../kit.dart';
import 'base.dart';

const roleNames = {'babu': 'বাবু', 'police': 'পুলিশ', 'dakat': 'ডাকাত', 'chor': 'চোর'};
const roleColors = {'babu': gold, 'police': blue, 'dakat': red, 'chor': grey};
const _hint = {
  'babu': 'আরাম করো, তোমার ৯০ পয়েন্ট পাকা।',
  'police': 'চোরকে খুঁজে বের করতে হবে তোমাকেই।',
  'dakat': 'তোমার ৬০ পাকা, পুলিশ ধরলেও কমবে না।',
  'chor': 'মুখ স্বাভাবিক রাখো! ধরা না পড়লে ৮০।',
};

class ChorBoard extends BoardW {
  const ChorBoard(super.x, {super.key});
  @override
  State<ChorBoard> createState() => _Chor();
}

class _Chor extends BoardS<ChorBoard> {
  @override
  void onStep() => Snd.play(v['phase'] == 'result' ? (v['caught'] == true ? 'win' : 'bad') : 'card');

  LocalSession? get local => x is LocalSession ? x as LocalSession : null;
  bool get holding => x.pass && local!.hold;

  void tap(int i) {
    final ph = v['phase'], by = v['by'][i];
    if (ph == 'pick' && x.mine && by == null && !holding) {
      if (x.pass) local!.hold = true;
      Snd.play('card');
      x.send(i);
    } else if (ph == 'guess' && x.mine && !holding && v['chits'][i] == null) {
      x.send(by);
    }
  }

  String who(int s) => s == x.me && !x.pass ? 'আপনি' : x.names[s];

  @override
  Widget build(BuildContext context) {
    final ph = v['phase'], mineRole = Chor.roleOf(v, x.me);
    String big, small = '';
    if (holding) {
      big = '${x.names[x.me]}, তুমি ${roleNames[mineRole]}!';
      small = _hint[mineRole]!;
    } else if (ph == 'pick') {
      big = x.mine ? (x.pass ? '${x.names[x.me]}, একটা চিরকুট তোলো' : 'একটা চিরকুট তোলো') : 'তুমি ${roleNames[mineRole]}!';
      small = x.mine ? (x.pass ? 'বাকিরা চোখ বন্ধ করো!' : '') : '${_hint[mineRole]} বাকিরা তুলছে…';
    } else if (ph == 'guess') {
      final p = Chor.seatOf(v, 'police');
      big = x.mine ? (x.pass ? 'পুলিশ ${x.names[p]}, চোর কে?' : 'তুমি পুলিশ! চোর কে?') : 'পুলিশ ${x.names[p]} ভাবছে…';
      small = x.mine ? 'যাকে চোর মনে হয় তার চিরকুটে চাপ দাও' : (x.pass ? '' : _hint[mineRole] ?? '');
    } else {
      big = v['caught'] == true ? 'চোর ধরা পড়েছে!' : 'চোর পালিয়েছে!';
      small = 'চোর ছিল ${who(Chor.seatOf(v, 'chor'))}';
    }
    return Column(children: [
      Text('দান ${bn(v['round'])}/${bn(v['rounds'])}', style: const TextStyle(color: inkSoft, fontWeight: FontWeight.w600)),
      Text(big, textAlign: TextAlign.center, style: hs(26)),
      Text(small, textAlign: TextAlign.center),
      Expanded(
        child: LayoutBuilder(builder: (_, k) {
          final w = ((k.maxHeight - 60) / 2 * 1.1).clamp(90.0, (k.maxWidth - 40) / 2).clamp(90.0, 210.0);
          return Center(
            child: SingleChildScrollView(
              child: Wrap(spacing: 18, runSpacing: 12, alignment: WrapAlignment.center, children: [
                for (var i = 0; i < 4; i++) SizedBox(width: w, child: chit(i, w)),
              ]),
            ),
          );
        }),
      ),
      if (holding) Go('লুকিয়ে ফোন দাও', () => local!.release()),
      if (ph == 'result' && !x.over) Go(v['round'] >= v['rounds'] ? 'ফল দেখো' : 'পরের দান', () => x.send('next')),
      const SizedBox(height: 6),
    ]);
  }

  Widget chit(int i, double w) {
    final by = v['by'][i] as int?;
    var role = v['chits'][i] as String?;
    // এক ফোনে অন্যদের সামনে শুধু পুলিশ আর বাবু খোলা
    if (x.pass && !holding && v['phase'] == 'guess' && (role == 'chor' || role == 'dakat')) role = null;
    if (x.pass && !holding && v['phase'] == 'pick') role = null;
    final suspect = v['phase'] == 'guess' && x.mine && !holding && role == null;
    final can = suspect || (v['phase'] == 'pick' && x.mine && by == null && !holding);
    final picked = v['guess'] != null && v['guess'] == by;
    return Column(children: [
      Transform.rotate(
        angle: i.isEven ? -.035 : .03,
        child: Semantics(
          button: can,
          label: role != null ? roleNames[role] : 'ভাঁজ করা চিরকুট',
          child: GestureDetector(
            onTap: can ? () => tap(i) : null,
            child: TweenAnimationBuilder<double>(
              key: ValueKey('${v['round']}$i${role != null}'),
              tween: Tween(begin: role != null ? .1 : 1, end: 1),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutBack,
              builder: (_, e, c) => Transform.scale(scaleY: e, child: c),
              child: Opacity(
                opacity: role == null && by != null && !suspect ? .55 : 1,
                child: Container(
                  height: w / 1.25,
                  decoration: BoxDecoration(
                    gradient: role != null
                        ? null
                        : const LinearGradient(begin: Alignment(-1, -.6), end: Alignment(1, .6), stops: [0, .49, .5, .53, 1],
                            colors: [Colors.white, Colors.white, Color(0xffcfd6e4), Color(0xffedf0f7), Color(0xffedf0f7)]),
                    color: role != null ? Colors.white : null,
                    border: suspect || picked
                        ? Border.all(color: suspect ? const Color(0xfff0a81c) : red, width: 3)
                        : role != null ? Border(bottom: BorderSide(color: roleColors[role]!, width: 6)) : null,
                    boxShadow: const [BoxShadow(color: Color(0x551d2b5c), blurRadius: 8, offset: Offset(0, 3))],
                  ),
                  alignment: Alignment.center,
                  child: role == null
                      ? Text('?', style: hs(38, const Color(0xff7f8bb0)))
                      : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Art((c, r) => drawFace(c, role!, r), size: w * .44),
                          Text(roleNames[role]!, style: hs(w * .13, roleColors[role]!)),
                        ]),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Text(by == null ? '' : who(by) + (v['phase'] == 'result' ? '  +${bn((v['hist'] as List).last[by])}' : ''),
          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
    ]);
  }
}
