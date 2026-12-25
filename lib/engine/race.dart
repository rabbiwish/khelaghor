import 'dart:math';
import 'core.dart';

/// লুডু
class Ludo extends Game {
  @override
  String get id => 'ludo';
  @override
  List<int> get counts => [2, 3, 4];
  static const safe = {0, 8, 13, 21, 26, 34, 39, 47};

  /// রঙের ঘর থেকে বোর্ডের ঘর (০-৫১); ঘরের ভেতরে হলে -1।
  static int cell(int color, int pos) => pos < 0 || pos > 50 ? -1 : (color * 13 + pos) % 52;

  @override
  S init(int n, S o, Random r) => {
        'n': 0, 'turn': r.nextInt(n), 'phase': 'roll', 'dice': 0, 'six': 0,
        'col': n == 2 ? [0, 2] : List.generate(n, (i) => i),
        'pos': List.generate(n, (_) => [-1, -1, -1, -1]),
        'done': [], 'can': [], 'last': null, 'anim': 0,
      };

  List<int> movable(S s, int seat, int d) => [
        for (var i = 0; i < 4; i++)
          if (s['pos'][seat][i] == -1 ? d == 6 : (s['pos'][seat][i] as int) + d <= 56) i
      ];

  void _next(S s) {
    s['phase'] = 'roll';
    s['six'] = 0;
    s['can'] = [];
    var t = s['turn'] as int;
    final n = (s['pos'] as List).length;
    do {
      t = (t + 1) % n;
    } while ((s['done'] as List).contains(t));
    s['turn'] = t;
    bump(s);
  }

  @override
  String? apply(S s, int seat, dynamic m, Random r) {
    if (s['phase'] == 'roll') {
      if (m != 'roll') return 'আগে ছক্কা চালুন।';
      final d = r.nextInt(6) + 1;
      s['dice'] = d;
      s['last'] = <String, dynamic>{'seat': seat, 'dice': d};
      s['anim'] = 650;
      s['six'] = d == 6 ? s['six'] + 1 : 0;
      if (s['six'] == 3) {
        s['last']['note'] = 'পরপর তিন ছক্কা, দান বাতিল';
        _next(s);
        return null;
      }
      final can = movable(s, seat, d);
      if (can.isEmpty) {
        s['last']['note'] = 'চালার মতো গুটি নেই';
        s['anim'] = 1100;
        if (d == 6) {
          bump(s);
        } else {
          _next(s);
        }
        return null;
      }
      s['phase'] = 'move';
      s['can'] = can;
      bump(s);
      if (can.map((i) => s['pos'][seat][i]).toSet().length == 1) _move(s, seat, can.first);
      return null;
    }
    if (m is! int || !(s['can'] as List).contains(m)) return 'এই গুটি চালা যাবে না।';
    _move(s, seat, m);
    s['last']['quick'] = true;
    s['anim'] = s['anim'] - 650;
    return null;
  }

  void _move(S s, int seat, int tok) {
    final pos = s['pos'][seat] as List;
    final d = s['dice'] as int, from = pos[tok] as int;
    final to = from == -1 ? 0 : from + d;
    pos[tok] = to;
    final cap = <List<int>>[];
    final c = cell(s['col'][seat] as int, to);
    if (c >= 0 && !safe.contains(c)) {
      for (var p = 0; p < (s['pos'] as List).length; p++) {
        if (p == seat) continue;
        for (var i = 0; i < 4; i++) {
          if (cell(s['col'][p] as int, s['pos'][p][i] as int) == c) {
            cap.add([p, i, s['pos'][p][i] as int]);
            s['pos'][p][i] = -1;
          }
        }
      }
    }
    s['last'] = <String, dynamic>{'seat': seat, 'dice': d, 'tok': tok, 'from': from, 'to': to, 'cap': cap};
    s['anim'] = 750 + (from == -1 ? 1 : d) * 150 + (cap.isEmpty ? 0 : 400);
    if (pos.every((x) => x == 56)) {
      (s['done'] as List).add(seat);
      final n = (s['pos'] as List).length;
      if ((s['done'] as List).length >= n - 1) {
        finish(s, [for (var i = 0; i < n; i++) (s['done'] as List).contains(i) ? (s['done'] as List).indexOf(i) + 1 : n],
            'সব গুটি ঘরে তুলেছে');
        return;
      }
      _next(s);
      return;
    }
    if (d == 6 || cap.isNotEmpty || to == 56) {
      s['phase'] = 'roll';
      s['can'] = [];
      if (d != 6) s['six'] = 0;
      bump(s);
    } else {
      _next(s);
    }
  }

  @override
  int limit(S s) => 30000;

  @override
  dynamic bot(S v, int seat, Random r) {
    if (v['phase'] == 'roll') return 'roll';
    final d = v['dice'] as int, col = v['col'][seat] as int;
    int danger(int c) {
      if (c < 0 || safe.contains(c)) return 0;
      var k = 0;
      for (var p = 0; p < (v['pos'] as List).length; p++) {
        if (p == seat) continue;
        for (final q in v['pos'][p]) {
          final qc = cell(v['col'][p] as int, q as int);
          if (qc >= 0) {
            final gap = (c - qc) % 52;
            if (gap >= 1 && gap <= 6) k++;
          }
        }
      }
      return k;
    }

    var best = -1e9;
    var pickTok = (v['can'] as List).first as int;
    for (final t in v['can'] as List) {
      final from = v['pos'][seat][t] as int, to = from == -1 ? 0 : from + d;
      final c = cell(col, to);
      var sc = to * .3 + r.nextDouble();
      if (c >= 0 && !safe.contains(c)) {
        for (var p = 0; p < (v['pos'] as List).length; p++) {
          if (p == seat) continue;
          for (final q in v['pos'][p]) {
            if (cell(v['col'][p] as int, q as int) == c) sc += 45 + q * .5;
          }
        }
      }
      if (to == 56) sc += 35;
      if (from == -1) sc += 28;
      if (to > 50 && from <= 50) sc += 15;
      if (safe.contains(c)) sc += 9;
      sc += 12.0 * (danger(cell(col, from)) - danger(c));
      if (sc > best) {
        best = sc;
        pickTok = t as int;
      }
    }
    return pickTok;
  }
}

/// সাপলুডু
class Snakes extends Game {
  @override
  String get id => 'snakes';
  @override
  List<int> get counts => [2, 3, 4];
  static const jumps = {
    4: 25, 13: 46, 33: 49, 42: 63, 50: 69, 62: 81, 74: 92, // মই
    27: 5, 40: 3, 43: 18, 54: 31, 66: 45, 76: 58, 89: 53, 99: 41, // সাপ
  };

  @override
  S init(int n, S o, Random r) => {
        'n': 0, 'turn': r.nextInt(n), 'pos': List.filled(n, 0).toList(), 'six': 0, 'dice': 0, 'last': null, 'anim': 0,
      };

  @override
  String? apply(S s, int seat, dynamic m, Random r) {
    if (m != 'roll') return 'ছক্কা চালুন।';
    final d = r.nextInt(6) + 1;
    final from = s['pos'][seat] as int;
    final mid = from + d <= 100 ? from + d : from;
    final to = jumps[mid] ?? mid;
    s['dice'] = d;
    s['pos'][seat] = to;
    s['last'] = <String, dynamic>{'seat': seat, 'dice': d, 'from': from, 'mid': mid, 'to': to};
    if (mid == from) s['last']['note'] = 'ঠিক ১০০-তে পৌঁছাতে কম পয়েন্ট লাগবে';
    s['anim'] = 700 + (mid - from) * 170 + (to != mid ? 800 : 0);
    s['six'] = d == 6 ? s['six'] + 1 : 0;
    if (to == 100) {
      finish(s, placeByScore(s['pos'] as List), 'আগে ১০০-তে পৌঁছেছে');
      return null;
    }
    if (d != 6 || s['six'] == 3) {
      s['six'] = 0;
      s['turn'] = (seat + 1) % (s['pos'] as List).length;
    }
    bump(s);
    return null;
  }

  @override
  int limit(S s) => 25000;
  @override
  dynamic bot(S v, int seat, Random r) => 'roll';
}
