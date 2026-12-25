import 'dart:convert';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:khelaghor/engine/engine.dart';

void main() {
  const reps = {'chess': 4, 'carrom': 4, 'bagh': 6, 'guti': 6, 'naam': 20, 'callbridge': 40, 'c29': 60, 'chor': 60};
  for (final g in games.values) {
    test('${g.id}: bots play whole games', () {
      final seen = <String, int>{};
      for (var k = 0; k < (reps[g.id] ?? 60); k++) {
        final r = Random(k);
        final n = g.counts[k % g.counts.length];
        var now = 1000, steps = 0, worst = 0;
        final bots = {for (var i = 0; i < n; i++) i};
        final opts = <String, dynamic>{'flip': k.isOdd, if (g.id == 'tic' && k % 4 > 1) 'size': 5, '_bots': bots.toList(), '_humans': 0};
        var t = Table.start(g, n, opts, r, now, bots, true);
        while (!t.over) {
          expect(++steps < 6000, true, reason: 'never ends');
          now = max(now, t.due);
          expect(t.due > 0, true);
          final w = Stopwatch()..start();
          expect(t.tick(r, now, bots, true), true);
          worst = max(worst, w.elapsedMilliseconds);
          t = Table.from(g, jsonDecode(jsonEncode(t.toJson())) as S);
          check(g, t.s, n);
        }
        final place = t.s['over']['place'] as List;
        expect(place.length, n);
        expect(place.contains(1), true);
        final key = '${place.join()} ${t.s['over']['why']}';
        seen[key] = (seen[key] ?? 0) + 1;
        if (k < 2) print('${g.id} n=$n steps=$steps worst=${worst}ms');
      }
      print('${g.id} $seen');
    }, timeout: const Timeout(Duration(minutes: 4)));
  }

  test('garbage moves are refused, state unharmed', () {
    final r = Random(3);
    const junk = [null, 'x', -1, 99, 5000, 1.5, [1], [0, 0], [99, 99], [-1, 3], ['a', 'b'], {'a': 1}, true, [1, 2, 3], ['flag', 9, 9]];
    for (final g in games.values) {
      final n = g.counts.first;
      final t = Table.start(g, n, {}, r, 0, {}, true);
      for (final j in junk) {
        final before = jsonEncode(t.s..['anim'] = 0);
        String? e;
        try {
          e = t.move(g.active(t.s).first, j, r, 0, {}, true);
        } catch (x) {
          e = 'threw';
          print('${g.id} threw on $j: $x');
        }
        if (g.id == 'chess' && j == 5000) continue;
        if (e == null) print('${g.id} accepted $j');
        if (e != null) expect(jsonEncode(t.s), before, reason: '${g.id} $j');
      }
    }
  });

  test('hidden information stays hidden', () {
    for (var k = 0; k < 30; k++) {
      final r = Random(k);
      for (final id in ['callbridge', 'c29', 'chor', 'naam']) {
        final g = games[id]!;
        final n = 4;
        final bots = {0, 1, 2, 3};
        final t = Table.start(g, n, {}, r, 0, bots, true);
        var now = 0;
        while (!t.over) {
          for (var i = 0; i < n; i++) {
            final v = g.view(t.s, i);
            if (id == 'callbridge' || id == 'c29') {
              expect(v.containsKey('rest'), false);
              for (var j = 0; j < 4; j++) {
                if (j != i) expect((v['hands'][j] as List).every((c) => c == -1), true);
              }
              if (id == 'c29' && t.s['shown'] != true && t.s['bidder'] != i) expect(v['trump'], null);
            }
            if (id == 'chor' && t.s['phase'] == 'guess') {
              final mine = Chor.roleOf(v, i);
              expect(mine != null, true);
              final hiddenRoles = (v['chits'] as List).where((c) => c == null).length;
              expect(hiddenRoles, mine == 'babu' || mine == 'police' ? 2 : 1);
            }
            if (id == 'naam' && t.s['phase'] == 'write') {
              for (var j = 0; j < 4; j++) {
                if (j != i) expect(v['ans'][j] == null || v['ans'][j] == 'done', true);
              }
            }
          }
          now = max(now, t.due);
          t.tick(r, now, bots, true);
        }
      }
    }
  });

  test('chess perft', () {
    expect(Pos.initial().perft(4), 197281);
    // Kiwipete: রোক, অঁ পাসঁ, পদোন্নতি সব আছে
    final p = fen('r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R', true, 15, -1);
    expect(p.perft(1), 48);
    expect(p.perft(2), 2039);
    expect(p.perft(3), 97862);
    expect(fen('8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8', true, 0, -1).perft(4), 43238);
    expect(fen('r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1', true, 12, -1).perft(3), 9467);
  });

  test('chor points follow the rules', () {
    expect([for (final x in ['babu', 'police', 'dakat', 'chor']) Chor.points(x, true)], [90, 80, 60, 0]);
    expect([for (final x in ['babu', 'police', 'dakat', 'chor']) Chor.points(x, false)], [90, 0, 60, 80]);
  });

  test('sholo guti board', () {
    expect(Geo.sholo.pts.length, 37);
    final b = Guti().init(2, {}, Random(1))['b'] as List;
    expect([b.where((x) => x == 0).length, b.where((x) => x == 1).length, b.where((x) => x == -1).length], [16, 16, 5]);
    expect(Geo.square.pts.length, 25);
    for (final g in [Geo.sholo, Geo.square]) {
      for (final a in g.adj) {
        expect(a.toSet().length, a.length, reason: 'duplicate line');
      }
    }
  });

  test('c29 pack has 28 points and rules', () {
    expect([for (var c = 0; c < 32; c++) Twenty9.pt[c % 8]].reduce((a, b) => a + b), 28);
    expect(Twenty9.best([[0, 7], [1, 8], [2, 6]], 1), 1);
    expect(Twenty9.best([[0, 0], [1, 15], [2, 6]], null), 2);
  });

  test('call bridge must follow, beat, and cut', () {
    // হরতন ১৩-২৫
    expect(CallBridge.legal([14, 20, 3], [[0, 18]]), [20]);
    expect(CallBridge.legal([14, 15, 3], [[0, 18]]), [14, 15]);
    expect(CallBridge.legal([3, 30], [[0, 18]]), [3]);
    expect(CallBridge.legal([3, 30], [[0, 18], [1, 5]]), [3, 30]);
  });

  test('ludo capture and safe squares', () {
    final g = Ludo(), s = g.init(2, {}, Random(1));
    s['turn'] = 0;
    s['phase'] = 'move';
    s['dice'] = 3;
    s['can'] = [0];
    s['pos'] = [[2, -1, -1, -1], [31, -1, -1, -1]]; // হলুদ(২৬)+৩১=৫৭%৫২=৫
    expect(g.apply(s, 0, 0, Random(1)), null);
    expect(s['pos'], [[5, -1, -1, -1], [-1, -1, -1, -1]]);
    expect([s['turn'], s['phase']], [0, 'roll']);
    s['phase'] = 'move';
    s['can'] = [0];
    s['pos'] = [[5, -1, -1, -1], [34, -1, -1, -1]]; // ঘর ৮ নিরাপদ
    g.apply(s, 0, 0, Random(1));
    expect(s['pos'][1][0], 34);
    expect(s['turn'], 1);
  });

  test('naam marks', () {
    final s = Naam().init(3, {'_humans': 2, '_bots': [2]}, Random(1));
    s['letter'] = 'ক';
    s['phase'] = 'review';
    s['ans'] = [['করিম', 'কানাডা', 'গোলাপ', 'কলা'], ['কামাল', 'কানাডা', '', 'কলা'], ['', '', 'কদম', 'ক']];
    expect(Naam.marks(s), [[10, 5, 0, 5], [10, 5, 0, 5], [0, 0, 10, 0]]);
    s['flag'][0][3].add(1);
    expect(Naam.marks(s)[0][3], 0);
    expect(Naam.marks(s)[1][3], 10);
    for (final l in Naam.letters) {
      for (final c in Naam.words(l)) {
        for (final w in c) {
          expect(Naam.starts(w, l), true, reason: w);
        }
      }
      print('$l ${Naam.words(l).map((w) => w.length).toList()}');
    }
  });

  test('carrom replay is identical', () {
    final g = Carrom();
    final s = g.init(2, {}, Random(1));
    final m = [370.0, 0.01, -0.95];
    final a = Carrom.simOf(s, 0, m)..run();
    final b = Carrom.simOf(jsonDecode(jsonEncode(s)) as S, 0, jsonDecode(jsonEncode(m)) as List)..run();
    expect(a.x, b.x);
    expect(a.steps > 100, true);
    print('carrom steps ${a.steps} moved, in: ${a.inn.where((e) => e).length}');
  });
}

void check(Game g, S s, int n) {
  if (g.id == 'c29' && s['phase'] != 'bid' && s['rest'] == null) {
    final left = (s['hands'] as List).expand((h) => h as List).toList();
    final p = s['pts'] as List;
    final inHand = left.fold<int>(0, (a, c) => a + Twenty9.pt[(c as int) % 8]);
    final inTrick = s['phase'] == 'trick' ? 0 : (s['trick'] as List).fold<int>(0, (a, t) => a + Twenty9.pt[(t[1] as int) % 8]);
    expect(p[0] + p[1] + inHand + inTrick, 28);
  }
  if (g.id == 'boxes') expect((s['score'] as List).fold<int>(0, (a, b) => a + (b as int)), (s['box'] as List).where((x) => x != -1).length);
  if (g.id == 'carrom') {
    expect(((s['coins'] as List).length) <= 19, true);
    for (final c in s['coins'] as List) {
      expect(c[1] > 10 && c[1] < 730 && c[2] > 10 && c[2] < 730, true);
    }
  }
  if (g.id == 'bagh') {
    final b = s['b'] as List;
    expect(b.where((x) => x == 1).length, 4);
    expect(b.where((x) => x == 0).length + s['hand'] + s['eaten'], 20);
  }
}

Pos fen(String f, bool w, int cas, int ep) {
  final b = <int>[];
  for (final c in f.split('')) {
    if (c == '/') continue;
    final d = int.tryParse(c);
    if (d != null) {
      b.addAll(List.filled(d, 0));
    } else {
      final k = '.pnbrqk'.indexOf(c.toLowerCase());
      b.add(c == c.toLowerCase() ? -k : k);
    }
  }
  return Pos(b, w, cas, ep);
}
