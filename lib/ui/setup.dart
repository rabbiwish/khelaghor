import 'package:material_ui/material_ui.dart';
import '../engine/engine.dart';
import '../info.dart';
import '../session.dart';
import 'art.dart';
import 'kit.dart';
import 'play.dart';

const botNames = ['রফিক', 'সুমি', 'টুটুল', 'মিনা', 'করিম'];

Widget optRow(Opt o, dynamic val, void Function(dynamic)? set) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(o.label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 5),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final e in o.values) Chip2(e.$2, set == null ? null : () => set(e.$1), on: val == e.$1)]),
      ]),
    );

S defOpts(Info i) => {for (final o in i.opts) o.key: o.def};

class Rules extends StatelessWidget {
  const Rules(this.i, {super.key});
  final Info i;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final r in i.rules)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('•  '), Expanded(child: Text(r))]),
          ),
      ]);
}

class Setup extends StatefulWidget {
  const Setup(this.i, {super.key});
  final Info i;
  @override
  State<Setup> createState() => _Setup();
}

class _Setup extends State<Setup> {
  late final S opts = defOpts(i);
  Info get i => widget.i;
  String mode = 'solo';
  late int n = i.game.counts.contains(4) ? 4 : i.game.counts.last;
  final names = List.generate(6, (_) => TextEditingController());
  late final my = TextEditingController(text: prefs.getString('name') ?? '');
  String err = '';
  bool wait = false;

  Future<void> go() async {
    final me = my.text.trim();
    if (mode == 'online') {
      if (me.isEmpty) return setState(() => err = 'আগে নিজের নামটা লিখুন।');
      setState(() {
        err = '';
        wait = true;
      });
      try {
        final s = await OnlineSession.create(me, i.id, opts);
        if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => Play(s)));
      } on NetError catch (e) {
        if (mounted) {
          setState(() {
            err = e.text;
            wait = false;
          });
        }
      }
      return;
    }
    final pass = mode == 'pass';
    final ns = pass
        ? [for (var k = 0; k < n; k++) names[k].text.trim().isEmpty ? 'বন্ধু ${bn(k + 1)}' : names[k].text.trim()]
        : [me.isEmpty ? 'আপনি' : me, ...botNames.take(n - 1)];
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.push(context, MaterialPageRoute(builder: (_) => Play(LocalSession(i.game, n, {...opts}, ns, passMode: pass))));
  }

  @override
  Widget build(BuildContext context) {
    final c = i.game.counts;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                TextButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  label: const Text('সূচিপত্র', style: TextStyle(color: Colors.white, fontSize: 17)),
                ),
                Sheet(
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Art((k, r) => drawIcon(k, i.id, r), size: 74),
                        const SizedBox(width: 14),
                        Expanded(child: Text(i.name, style: hs(33).copyWith(height: 1.2))),
                      ]),
                      const SizedBox(height: 16),
                      const Text('কার সঙ্গে খেলবে?', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 5),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final (k, l, ic) in [
                          ('solo', 'কম্পিউটারের সঙ্গে', Icons.smart_toy_outlined),
                          if (i.pass) ('pass', 'বন্ধুরা, এক ফোনে', Icons.smartphone),
                          ('online', 'অনলাইনে, যার যার ফোনে', Icons.wifi),
                        ])
                          Chip2(l, () => setState(() => mode = k), on: mode == k, icon: ic),
                      ]),
                      const SizedBox(height: 14),
                      if (mode == 'online') ...[
                        TextField(controller: my, maxLength: 16, decoration: field('তোমার নাম'), onChanged: (t) => prefs.setString('name', t.trim())),
                        const SizedBox(height: 12),
                      ],
                      if (mode != 'online' && c.length > 1)
                        optRow(Opt('n', 'কতজন?', [for (final k in c) (k, bn(k))], n), n, (e) => setState(() => n = e as int)),
                      if (mode == 'pass') ...[
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          for (var k = 0; k < n; k++)
                            SizedBox(width: 150, child: TextField(controller: names[k], maxLength: 16, decoration: field('বন্ধু ${bn(k + 1)}'))),
                        ]),
                        const SizedBox(height: 12),
                      ],
                      for (final o in i.opts)
                        if (!(mode == 'pass' && o.key == 'flip')) optRow(o, opts[o.key], (e) => setState(() => opts[o.key] = e)),
                      const SizedBox(height: 4),
                      Go(wait ? 'খুলছি…' : mode == 'online' ? 'রুম খোলো' : 'খেলা শুরু', wait ? null : go),
                      if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err, style: const TextStyle(color: red, fontWeight: FontWeight.w600))),
                      const SizedBox(height: 22),
                      Text('নিয়ম', style: hs(23)),
                      Rules(i),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    for (final e in [...names, my]) {
      e.dispose();
    }
    super.dispose();
  }
}
