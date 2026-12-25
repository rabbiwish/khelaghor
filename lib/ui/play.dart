import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../engine/engine.dart';
import '../info.dart';
import '../session.dart';
import 'art.dart';
import 'boards/cards.dart';
import 'boards/carrom.dart';
import 'boards/chor.dart';
import 'boards/grid.dart';
import 'boards/lines.dart';
import 'boards/naam.dart';
import 'boards/race.dart';
import 'kit.dart';
import 'setup.dart';

const site = Api.site;

Widget boardFor(Session x, Key k) => switch (x.g.id) {
      'ludo' => LudoBoard(x, key: k),
      'snakes' => SnakesBoard(x, key: k),
      'guti' || 'bagh' => GeoBoard(x, key: k),
      'chess' => ChessBoard(x, key: k),
      'tic' => TicBoard(x, key: k),
      'boxes' => BoxesBoard(x, key: k),
      'carrom' => CarromBoard(x, key: k),
      'naam' => NaamBoard(x, key: k),
      'chor' => ChorBoard(x, key: k),
      _ => CardsBoard(x, key: k),
    };

class Play extends StatefulWidget {
  const Play(this.x, {super.key});
  final Session x;
  @override
  State<Play> createState() => _Play();
}

class _Play extends State<Play> {
  Session get x => widget.x;
  OnlineSession? get net => x is OnlineSession ? x as OnlineSession : null;
  bool end = false, _was = false, leaving = false;
  int match = 0;
  Timer? sec;

  @override
  void initState() {
    super.initState();
    x.addListener(change);
    sec = Timer.periodic(const Duration(seconds: 1), (_) => x.deadline != null && mounted ? setState(() {}) : null);
  }

  void change() {
    if (!mounted) return;
    if (net?.gone == true && !leaving) {
      leaving = true;
      toast(context, 'রুমটা আর নেই।');
      Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    if (x.error != null) {
      toast(context, x.error!);
      x.error = null;
    }
    if (x.over && !_was) {
      Future.delayed(Duration(milliseconds: ((x.v!['anim'] ?? 0) as int) + 900), () {
        if (!mounted || !x.over) return;
        final won = (x.v!['over']['place'] as List)[x.me] == 1;
        Snd.play(x.pass || won ? 'win' : 'bad');
        setState(() => end = true);
      });
    }
    if (!x.over && _was) {
      end = false;
      match++;
    }
    _was = x.over;
    setState(() {});
  }

  @override
  void dispose() {
    x.removeListener(change);
    sec?.cancel();
    x.dispose();
    super.dispose();
  }

  Future<void> quit() async {
    if (!x.over && !(net?.lobby == true && net!.players.length < 2)) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: paper,
          title: Text('খেলা ছেড়ে যাবে?', style: hs(25)),
          content: Text(x.online ? 'তোমার জায়গায় কম্পিউটার খেলবে।' : 'এই খেলাটা মুছে যাবে।'),
          actions: [
            Chip2('থাকি', () => Navigator.pop(c, false)),
            Chip2('ছেড়ে যাই', () => Navigator.pop(c, true), on: true),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    leaving = true;
    net?.leave();
    if (mounted) Navigator.of(context).pop();
  }

  void rules() => showModalBottomSheet(
        context: context, backgroundColor: paper, isScrollControlled: true,
        builder: (_) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${infoOf(x.g.id).name}: নিয়ম', style: hs(25)), const SizedBox(height: 8), Rules(infoOf(x.g.id))]),
          ),
        ),
      );

  void talk() => showModalBottomSheet(
        context: context, backgroundColor: paper,
        builder: (c) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < says.length; i++)
                Chip2(says[i], () {
                  Navigator.pop(c);
                  net!.say(i);
                }),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (did, _) => did || leaving ? null : quit(),
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(children: [bar(), Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 8), child: body()))]),
              ),
            ),
          ),
        ),
      );

  Widget btn(IconData i, String t, VoidCallback f) => IconButton(onPressed: f, tooltip: t, icon: Icon(i, color: Colors.white));

  Widget bar() => SizedBox(
        height: 50,
        child: Row(children: [
          btn(Icons.arrow_back, 'বের হও', quit),
          Expanded(child: Text(net?.room == null && x.online ? 'রুম' : infoOf(x.g.id).name, maxLines: 1, overflow: TextOverflow.ellipsis, style: hs(20, Colors.white))),
          if (x.online && net!.players.length > 1) btn(Icons.chat_bubble_outline, 'কিছু বলো', talk),
          btn(Snd.on ? Icons.volume_up : Icons.volume_off, Snd.on ? 'শব্দ বন্ধ করো' : 'শব্দ চালু করো', () {
            prefs.setBool('snd', !Snd.on);
            setState(() {});
          }),
          if (!(x.online && net!.lobby)) btn(Icons.menu_book, 'নিয়ম', rules),
        ]),
      );

  Widget body() {
    if (x.online) {
      if (net!.room == null) return const Center(child: CircularProgressIndicator(color: Colors.white));
      if (net!.lobby) return Lobby(net!);
    }
    if (x.v == null) return const Center(child: CircularProgressIndicator(color: Colors.white));
    return Sheet(
      margin: 0,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      child: Stack(children: [
        Column(children: [
          players(),
          status(),
          Expanded(child: boardFor(x, ValueKey('${x.g.id}$match'))),
        ]),
        if (end) Positioned.fill(child: Center(child: SingleChildScrollView(child: finish()))),
      ]),
    );
  }

  String nameOf(int i) => i == x.me && !x.pass ? 'আপনি' : x.names[i];

  Widget status() {
    final v = x.v!, act = x.g.active(v);
    final d = x.deadline?.difference(DateTime.now()).inSeconds;
    String t;
    if (net?.lost == true) {
      t = 'নেট নেই, আবার চেষ্টা করছি…';
    } else if (x.over) {
      t = 'খেলা শেষ';
    } else if (x.g.id == 'chor' || x.g.id == 'naam') {
      t = x.g.id == 'naam' ? 'দান ${bn(v['round'])}/${bn(v['rounds'])}' : '';
    } else if (act.length != 1) {
      t = '';
    } else {
      t = !x.pass && act.first == x.me ? 'এবার আপনার চাল' : 'চাল: ${x.names[act.first]}';
      if (v['check'] == true) t += '  •  কিস্তি!';
    }
    final showT = d != null && d >= 0 && !x.over && (x.g.id == 'naam' || (d <= 20 && act.length == 1));
    if (t.isEmpty && !showT) return const SizedBox(height: 4);
    final mine = !x.over && act.contains(x.me) && !x.pass && act.length == 1;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: hs(19, net?.lost == true ? red : mine ? green : ink))),
        if (showT) Text('   ${bn(d)} সে.', style: hs(19, d <= 10 ? red : inkSoft)),
      ]),
    );
  }

  Widget players() {
    final v = x.v!, act = x.g.active(v), n = v['seats'] as int;
    String? score(int i) {
      if (x.g.id == 'c29') return bn(v['team'][i % 2]);
      final s = v['score'];
      return s == null ? null : bn(s[i]);
    }

    Color col(int i) => switch (x.g.id) {
          'ludo' => ludoColors[v['col'][i] as int],
          'c29' => i % 2 == x.me % 2 ? green : red,
          'chess' => i == v['white'] ? Colors.white : dark,
          'bagh' => i == v['tiger'] ? const Color(0xffe58a1f) : const Color(0xffdce8d8),
          _ => seatColors[i],
        };
    final talkers = {
      for (final p in net?.players ?? const [])
        if (p['say'] != null) p['seat'] as int: says[(p['say'] as int) % says.length]
    };
    return Row(children: [
      for (var i = 0; i < n; i++)
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            decoration: BoxDecoration(
              color: act.contains(i) && act.length < n ? const Color(0xfffff0c9) : Colors.white, borderRadius: BorderRadius.circular(6),
              border: Border.all(color: act.contains(i) && act.length < n ? const Color(0xffe09a10) : rule, width: 2),
            ),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: col(i), shape: BoxShape.circle, border: x.g.id == 'chess' || x.g.id == 'bagh' ? Border.all(color: ink) : null)),
                const SizedBox(width: 4),
                Flexible(child: Text(nameOf(i) + (x.g.id == 'bagh' ? (i == v['tiger'] ? ' (বাঘ)' : ' (ছাগল)') : ''), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, height: 1.35))),
                if (x.bots.contains(i) && x.online) const Icon(Icons.smart_toy_outlined, size: 14, color: inkSoft),
              ]),
              if (talkers[i] != null)
                Text(talkers[i]!, maxLines: 1, overflow: TextOverflow.ellipsis, style: hs(14, red))
              else if (score(i) != null)
                Text(score(i)!, style: hs(18, blue).copyWith(height: 1.15)),
            ]),
          ),
        ),
    ]);
  }

  Widget finish() {
    final o = x.v!['over'], place = (o['place'] as List).cast<int>();
    final order = List.generate(place.length, (i) => i)..sort((a, b) => place[a] != place[b] ? place[a] - place[b] : a - b);
    final win = order.where((i) => place[i] == 1).toList();
    final String title;
    if (win.length == place.length) {
      title = 'ড্র!';
    } else if (!x.pass && win.contains(x.me)) {
      title = win.length > 1 && x.g.id == 'c29' ? 'আপনার দল জিতেছে!' : 'আপনি জিতেছেন!';
    } else {
      title = '${win.map((i) => x.names[i]).join(' ও ')} জিতেছে!';
    }
    final sc = x.g.id == 'c29' ? null : x.v!['score'] as List?;
    final host = net?.host ?? true;
    return Container(
      margin: const EdgeInsets.all(14),
      constraints: const BoxConstraints(maxWidth: 400),
      foregroundDecoration: BoxDecoration(border: Border.all(color: ink, width: 2), borderRadius: BorderRadius.circular(4)),
      decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x88000000), blurRadius: 24)]),
      child: Sheet(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: hs(30, gold)),
          Text(o['why'] as String),
          const SizedBox(height: 10),
          for (final i in order)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 5),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: line))),
              child: Row(children: [
                SizedBox(width: 30, child: Text(bn(place[i]), style: hs(20, place[i] == 1 ? gold : inkSoft))),
                Expanded(child: Text(nameOf(i), style: const TextStyle(fontWeight: FontWeight.w600))),
                if (sc != null) Text(bn(sc[i]), style: hs(20, blue)),
              ]),
            ),
          const SizedBox(height: 16),
          if (host)
            Wrap(spacing: 10, runSpacing: 10, children: [
              Go('আবার খেলি', x.again, size: 19),
              if (x.online) Go('অন্য গেম', () => pickGame(context, net!), color: ink, size: 19) else Chip2('ফিরে যাই', quit),
            ])
          else
            const Text('রুমের মালিক আবার শুরু করলে খেলা চলবে।', style: TextStyle(color: inkSoft)),
          const SizedBox(height: 6),
          TextButton(onPressed: () => setState(() => end = false), child: const Text('বোর্ড দেখি')),
        ]),
      ),
    );
  }
}

void pickGame(BuildContext context, OnlineSession x) => showModalBottomSheet(
      context: context, backgroundColor: paper, isScrollControlled: true,
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .75),
          child: ListView(padding: const EdgeInsets.all(12), shrinkWrap: true, children: [
            for (final i in infos)
              ListTile(
                enabled: i.game.counts.last >= x.players.length,
                leading: Art((k, r) => drawIcon(k, i.id, r), size: 38),
                title: Text(i.name, style: hs(20, i.game.counts.last >= x.players.length ? ink : line)),
                subtitle: i.game.counts.last < x.players.length ? Text('সর্বোচ্চ ${bn(i.game.counts.last)} জন') : null,
                onTap: () {
                  Navigator.pop(c);
                  x.setup(i.id, defOpts(i));
                },
              ),
          ]),
        ),
      ),
    );

class Lobby extends StatelessWidget {
  const Lobby(this.x, {super.key});
  final OnlineSession x;

  Future<void> invite(BuildContext context) async {
    final url = '$site/?room=${x.code}', t = 'এসো, ${infoOf(x.g.id).name} খেলি! রুম কোড ${x.code}\n$url';
    try {
      if (!kIsWeb || defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) {
        await SharePlus.instance.share(ShareParams(text: t));
        return;
      }
    } catch (_) {
      // শেয়ার না হলে কপি
    }
    await Clipboard.setData(ClipboardData(text: t));
    if (context.mounted) toast(context, 'লিংক কপি হয়েছে, বন্ধুদের পাঠিয়ে দাও।');
  }

  @override
  Widget build(BuildContext context) {
    final i = infoOf(x.g.id), c = i.game.counts, n = x.players.length;
    final opts = x.room!['opts'] as S;
    final seats = c.firstWhere((k) => k >= n, orElse: () => c.last), bots = seats - n;
    return SingleChildScrollView(
      child: Sheet(
        child: SizedBox(
          width: double.infinity,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Art((k, r) => drawIcon(k, i.id, r), size: 52),
              const SizedBox(width: 12),
              Expanded(child: Text(i.name, style: hs(27).copyWith(height: 1.2))),
              if (x.host) Chip2('গেম বদলাও', () => pickGame(context, x)),
            ]),
            const SizedBox(height: 12),
            const Text('রুম কোড', style: TextStyle(fontWeight: FontWeight.w600)),
            SelectableText(bn(x.code), style: hs(54).copyWith(height: 1.2, letterSpacing: 3)),
            const SizedBox(height: 6),
            Go('বন্ধুদের ডাকো', () => invite(context), color: ink, size: 19),
            const SizedBox(height: 18),
            Text('এসেছে ${bn(n)} জন', style: hs(22)),
            for (final p in x.players)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Icon(Icons.circle, size: 12, color: p['on'] == true ? green : line),
                  const SizedBox(width: 9),
                  Flexible(child: Text('${p['name']}${p['seat'] == x.me ? ' (আপনি)' : ''}', style: const TextStyle(fontWeight: FontWeight.w600))),
                  if (p['host'] == true) const Text('   রুমের মালিক', style: TextStyle(color: inkSoft, fontSize: 14)),
                ]),
              ),
            const SizedBox(height: 14),
            for (final o in i.opts) optRow(o, opts[o.key], x.host ? (e) => x.setup(i.id, {...opts, o.key: e}) : null),
            if (n > c.last)
              Text('এই খেলায় সর্বোচ্চ ${bn(c.last)} জন। অন্য গেম বেছে নাও।', style: const TextStyle(color: red, fontWeight: FontWeight.w600))
            else ...[
              if (bots > 0) Text('এখন শুরু করলে বাকি ${bn(bots)} জায়গায় কম্পিউটার খেলবে।', style: const TextStyle(color: inkSoft)),
              const SizedBox(height: 8),
              if (x.host) Go('খেলা শুরু', x.start) else Text('রুমের মালিক শুরু করলেই খেলা চলবে…', style: hs(20, green)),
            ],
            if (x.lost) const Padding(padding: EdgeInsets.only(top: 8), child: Text('নেট নেই, আবার চেষ্টা করছি…', style: TextStyle(color: red, fontWeight: FontWeight.w600))),
          ]),
        ),
      ),
    );
  }
}
