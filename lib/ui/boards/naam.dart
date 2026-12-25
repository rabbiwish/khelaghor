import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../engine/engine.dart';
import '../kit.dart';
import 'base.dart';

class NaamBoard extends BoardW {
  const NaamBoard(super.x, {super.key});
  @override
  State<NaamBoard> createState() => _Naam();
}

class _Naam extends BoardS<NaamBoard> {
  final c = List.generate(4, (_) => TextEditingController());
  late final Timer _t = Timer.periodic(const Duration(milliseconds: 300), (_) {
    final d = x.deadline;
    // সময় ফুরানোর ঠিক আগে যা লেখা আছে জমা দিই
    if (d != null && v['phase'] == 'write' && x.mine && d.difference(DateTime.now()).inMilliseconds < 1300) submit();
  });

  @override
  void initState() {
    super.initState();
    _t.isActive;
  }

  @override
  void onStep() {
    if (v['phase'] == 'write') {
      for (final e in c) {
        e.clear();
      }
    }
    Snd.play('turn');
  }

  void submit() => x.send([for (final e in c) e.text]);

  @override
  void dispose() {
    _t.cancel();
    for (final e in c) {
      e.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('অক্ষর  ', style: hs(22, inkSoft)),
            Container(
              width: 74, height: 74, alignment: Alignment.center,
              decoration: BoxDecoration(color: red, borderRadius: BorderRadius.circular(8)),
              child: Text(v['letter'] as String, style: hs(48, Colors.white).copyWith(height: 1.2)),
            ),
          ]),
          const SizedBox(height: 10),
          v['phase'] == 'write' ? write() : review(),
        ]),
      );

  Widget write() {
    if (v['ans'][x.me] != null) {
      final n = (v['ans'] as List).where((a) => a == null).length;
      return Padding(padding: const EdgeInsets.all(20), child: Text('জমা হয়েছে! আর ${bn(n)} জনের লেখা বাকি।', style: hs(22)));
    }
    return Column(children: [
      for (var i = 0; i < 4; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Row(children: [
            SizedBox(width: 54, child: Text(Naam.cats[i], style: hs(22))),
            Expanded(
              child: TextField(
                controller: c[i], maxLength: 24, decoration: field('${v['letter']}…'), style: const TextStyle(fontSize: 18),
                textInputAction: i == 3 ? TextInputAction.done : TextInputAction.next,
              ),
            ),
          ]),
        ),
      Go('জমা দাও', submit),
    ]);
  }

  Widget review() {
    final m = Naam.marks(v), l = v['letter'] as String;
    final n = (v['ans'] as List).length;
    return Column(children: [
      const Text('ভুল মনে হলে উত্তরে চাপ দিয়ে আপত্তি জানাও', textAlign: TextAlign.center, style: TextStyle(color: inkSoft)),
      const SizedBox(height: 6),
      for (var p = 0; p < n; p++)
        Container(
          margin: const EdgeInsets.only(bottom: 7),
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6), border: Border.all(color: p == x.me ? ink : line, width: p == x.me ? 2 : 1)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(p == x.me && !x.pass ? 'আপনি' : x.names[p], style: const TextStyle(fontWeight: FontWeight.w600))),
              if ((v['ok'] as List).contains(p)) const Icon(Icons.check, size: 18, color: green),
              Text('  ${bn(m[p].fold<int>(0, (a, b) => a + b))}', style: hs(20, blue)),
            ]),
            Row(children: [
              for (var k = 0; k < 4; k++)
                Expanded(
                  child: InkWell(
                    onTap: '${v['ans'][p][k]}'.isEmpty || !x.mine ? null : () => x.send(['flag', p, k]),
                    child: Column(children: [
                      Text('${v['ans'][p][k]}'.isEmpty ? '—' : '${v['ans'][p][k]}',
                          maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                          style: TextStyle(height: 1.35, fontSize: 15, decoration: Naam.isVoid(v, p, k) ? TextDecoration.lineThrough : null)),
                      Text(bn(m[p][k]), style: hs(16, m[p][k] == 0 ? red : m[p][k] == 5 ? gold : green)),
                      if ((v['flag'][p][k] as List).isNotEmpty)
                        Text('আপত্তি ${bn((v['flag'][p][k] as List).length)}', style: const TextStyle(fontSize: 12, color: red, height: 1.2))
                      else if (p == x.me && m[p][k] > 0 && !Naam.known(l, k, '${v['ans'][p][k]}'))
                        const Text('তালিকায় নেই', style: TextStyle(fontSize: 12, color: inkSoft, height: 1.2)),
                    ]),
                  ),
                ),
            ]),
          ]),
        ),
      if (x.mine) Go('ঠিক আছে, এগোও', () => x.send('ok')) else const Text('বাকিদের অপেক্ষা…', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 12),
    ]);
  }
}
