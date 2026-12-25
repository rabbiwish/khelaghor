// ব্যবহার: dart run tool/play.dart <গেম> <কতবার>
import 'dart:convert';
import 'dart:math';
import 'package:khelaghor/engine/engine.dart';
void main(List<String> a) {
  final g = games[a[0]]!;
  final res = <String, int>{};
  var worst = 0, tot = 0;
  for (var k = 0; k < int.parse(a[1]); k++) {
    final r = Random(k), n = g.counts[k % g.counts.length], bots = {for (var i = 0; i < n; i++) i};
    var now = 1, steps = 0;
    var t = Table.start(g, n, {'flip': k.isOdd, '_bots': bots.toList(), '_humans': 0}, r, now, bots, true);
    while (!t.over) {
      if (++steps > 5000) throw 'endless game $k ${jsonEncode(t.s)}';
      now = max(now, t.due);
      final w = Stopwatch()..start();
      if (!t.tick(r, now, bots, true)) throw 'stuck ${jsonEncode(t.toJson())}';
      worst = max(worst, w.elapsedMilliseconds);
    }
    tot += steps;
    final key = '${n}p ${t.s['over']['place']} ${t.s['over']['why']}';
    res[key] = (res[key] ?? 0) + 1;
  }
  print('${g.id} avgsteps=${tot ~/ int.parse(a[1])} worst=${worst}ms ${res.length < 9 ? res : res.length}');
}
