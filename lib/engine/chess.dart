import 'dart:math';
import 'core.dart';

/// দাবার বোর্ড। ঘর ০ = a8 … ৬৩ = h1। সাদা +, কালো −।
/// ১ বোড়ে, ২ ঘোড়া, ৩ গজ, ৪ নৌকা, ৫ মন্ত্রী, ৬ রাজা।
class Pos {
  Pos(this.b, this.w, this.cas, this.ep);
  final List<int> b;
  bool w;
  int cas; // ১ সাদা রাজার দিক, ২ সাদা মন্ত্রীর দিক, ৪ ও ৮ কালো
  int ep;

  static Pos initial() => Pos([
        -4, -2, -3, -5, -6, -3, -2, -4, ...List.filled(8, -1), ...List.filled(32, 0),
        ...List.filled(8, 1), 4, 2, 3, 5, 6, 3, 2, 4,
      ], true, 15, -1);

  static const _kn = [[1, 2], [2, 1], [2, -1], [1, -2], [-1, -2], [-2, -1], [-2, 1], [-1, 2]];
  static const _dg = [[1, 1], [1, -1], [-1, 1], [-1, -1]];
  static const _st = [[1, 0], [-1, 0], [0, 1], [0, -1]];

  bool attacked(int sq, bool byWhite) {
    final x = sq & 7, y = sq >> 3, s = byWhite ? 1 : -1;
    final py = y + (byWhite ? 1 : -1);
    if (py >= 0 && py < 8) {
      if (x > 0 && b[py * 8 + x - 1] == s) return true;
      if (x < 7 && b[py * 8 + x + 1] == s) return true;
    }
    for (final d in _kn) {
      final a = x + d[0], c = y + d[1];
      if (a >= 0 && a < 8 && c >= 0 && c < 8 && b[c * 8 + a] == 2 * s) return true;
    }
    for (var k = 0; k < 2; k++) {
      for (final d in k == 0 ? _dg : _st) {
        var a = x + d[0], c = y + d[1], first = true;
        while (a >= 0 && a < 8 && c >= 0 && c < 8) {
          final p = b[c * 8 + a] * s;
          if (p != 0) {
            if (p == 5 || p == (k == 0 ? 3 : 4) || (first && p == 6)) return true;
            break;
          }
          a += d[0];
          c += d[1];
          first = false;
        }
      }
    }
    return false;
  }

  bool get check => attacked(b.indexOf(w ? 6 : -6), !w);

  /// চাল = from | to<<6 | promo<<12
  List<int> pseudo({bool capsOnly = false}) {
    final out = <int>[], s = w ? 1 : -1;
    for (var f = 0; f < 64; f++) {
      final p = b[f] * s;
      if (p <= 0) continue;
      final x = f & 7, y = f >> 3;
      if (p == 1) {
        final dy = w ? -1 : 1, t = f + dy * 8, last = y + dy == 0 || y + dy == 7;
        void add(int to) {
          if (last) {
            for (final q in const [5, 4, 3, 2]) {
              out.add(f | to << 6 | q << 12);
            }
          } else {
            out.add(f | to << 6);
          }
        }

        if (b[t] == 0 && (!capsOnly || last)) {
          add(t);
          if (!capsOnly && y == (w ? 6 : 1) && b[t + dy * 8] == 0) add(t + dy * 8);
        }
        if (x > 0 && (b[t - 1] * s < 0 || t - 1 == ep)) add(t - 1);
        if (x < 7 && (b[t + 1] * s < 0 || t + 1 == ep)) add(t + 1);
        continue;
      }
      final slide = p >= 3 && p <= 5;
      final dirs = p == 2 ? _kn : p == 3 ? _dg : p == 4 ? _st : const [..._dg, ..._st];
      for (final d in dirs) {
        var a = x + d[0], c = y + d[1];
        while (a >= 0 && a < 8 && c >= 0 && c < 8) {
          final t = c * 8 + a, q = b[t] * s;
          if (q > 0) break;
          if (q < 0 || !capsOnly) out.add(f | t << 6);
          if (q < 0 || !slide) break;
          a += d[0];
          c += d[1];
        }
      }
      if (p == 6 && !capsOnly) {
        final k = w ? 1 : 4, q = w ? 2 : 8;
        if (cas & k != 0 && b[f + 1] == 0 && b[f + 2] == 0 && !attacked(f, !w) && !attacked(f + 1, !w)) out.add(f | (f + 2) << 6);
        if (cas & q != 0 && b[f - 1] == 0 && b[f - 2] == 0 && b[f - 3] == 0 && !attacked(f, !w) && !attacked(f - 1, !w)) {
          out.add(f | (f - 2) << 6);
        }
      }
    }
    return out;
  }

  static int _mask(int sq) => switch (sq) { 60 => 3, 63 => 1, 56 => 2, 4 => 12, 7 => 4, 0 => 8, _ => 0 };

  /// চাল দেয়, ফেরাতে যা লাগে তা ফেরত দেয়।
  List<int> make(int m) {
    final f = m & 63, t = m >> 6 & 63, pr = m >> 12;
    final p = b[f], u = [cas, ep, b[t], p];
    b[t] = pr == 0 ? p : (w ? pr : -pr);
    b[f] = 0;
    if (p.abs() == 1 && t == ep) b[t + (w ? 8 : -8)] = 0;
    if (p.abs() == 6 && (t - f).abs() == 2) {
      final rf = t > f ? t + 1 : t - 2, rt = t > f ? t - 1 : t + 1;
      b[rt] = b[rf];
      b[rf] = 0;
    }
    cas &= ~(_mask(f) | _mask(t));
    ep = p.abs() == 1 && (t - f).abs() == 16 ? (f + t) >> 1 : -1;
    w = !w;
    return u;
  }

  void undo(int m, List<int> u) {
    w = !w;
    final f = m & 63, t = m >> 6 & 63, p = u[3];
    b[f] = p;
    b[t] = u[2];
    cas = u[0];
    ep = u[1];
    if (p.abs() == 1 && t == ep) b[t + (w ? 8 : -8)] = w ? -1 : 1;
    if (p.abs() == 6 && (t - f).abs() == 2) {
      final rf = t > f ? t + 1 : t - 2, rt = t > f ? t - 1 : t + 1;
      b[rf] = b[rt];
      b[rt] = 0;
    }
  }

  bool safeAfter(int m) {
    final u = make(m);
    final bad = attacked(b.indexOf(w ? -6 : 6), w);
    undo(m, u);
    return !bad;
  }

  List<int> legal() => pseudo().where(safeAfter).toList();

  int perft(int d) {
    if (d == 0) return 1;
    var t = 0;
    for (final m in legal()) {
      final u = make(m);
      t += perft(d - 1);
      undo(m, u);
    }
    return t;
  }
}

class Chess extends Game {
  @override
  String get id => 'chess';
  @override
  List<int> get counts => [2];

  @override
  S init(int n, S o, Random r) {
    final p = Pos.initial();
    return {
      'n': 0, 'white': o['flip'] == true ? 1 : 0, 'turn': o['flip'] == true ? 1 : 0,
      'b': p.b, 'w': true, 'cas': 15, 'ep': -1, 'half': 0, 'seen': <String, dynamic>{}, 'last': null, 'check': false, 'lost': [],
    };
  }

  static Pos pos(S s) => Pos((s['b'] as List).cast<int>().toList(), s['w'] as bool, s['cas'] as int, s['ep'] as int);

  @override
  int limit(S s) => 120000;

  @override
  String? apply(S s, int seat, dynamic m, Random r) {
    final p = pos(s);
    if (m is! int || !p.legal().contains(m)) return 'এই চাল দেওয়া যাবে না।';
    final f = m & 63, t = m >> 6 & 63;
    final taken = p.b[t] != 0 ? p.b[t] : (p.b[f].abs() == 1 && t == p.ep ? (p.w ? -1 : 1) : 0);
    s['half'] = p.b[f].abs() == 1 || taken != 0 ? 0 : s['half'] + 1;
    if (taken != 0) (s['lost'] as List).add(taken);
    p.make(m);
    s['b'] = p.b;
    s['w'] = p.w;
    s['cas'] = p.cas;
    s['ep'] = p.ep;
    s['last'] = {'from': f, 'to': t, 'take': taken};
    s['anim'] = 300;
    s['turn'] = 1 - seat;
    bump(s);
    final ck = p.check;
    s['check'] = ck;
    final ls = p.legal();
    final ep = ls.any((x) => p.b[x & 63].abs() == 1 && (x >> 6 & 63) == p.ep) ? p.ep : -1;
    final k = '${p.b.join(',')}${p.w}${p.cas}$ep';
    if (s['half'] == 0) s['seen'] = <String, dynamic>{};
    s['seen'][k] = (s['seen'][k] ?? 0) + 1;
    if (ls.isEmpty) {
      ck ? finish(s, seat == 0 ? [1, 2] : [2, 1], 'কিস্তিমাত') : finish(s, [1, 1], 'চাল নেই, কিস্তিও নেই (স্টেলমেট)');
    } else if (s['seen'][k] >= 3) {
      finish(s, [1, 1], 'একই অবস্থা তিনবার এসেছে');
    } else if (s['half'] >= 100) {
      finish(s, [1, 1], '৫০ চালে কেউ গুটি খায়নি, বোড়েও চলেনি');
    } else {
      final rest = p.b.where((x) => x != 0 && x.abs() != 6).map((x) => x.abs()).toList();
      if (rest.isEmpty || (rest.length == 1 && (rest[0] == 2 || rest[0] == 3))) {
        finish(s, [1, 1], 'মাত করার মতো গুটি নেই');
      }
    }
    return null;
  }

  static const _val = [0, 100, 320, 330, 500, 900, 0];

  static int _pst(int p, int sq, bool end) {
    // সাদার চোখে: y=0 সবচেয়ে সামনে
    final x = sq & 7, y = sq >> 3;
    final cx = 3 - (x < 4 ? 3 - x : x - 4), cy = 3 - (y < 4 ? 3 - y : y - 4);
    return switch (p) {
      1 => (6 - y) * (end ? 14 : 5) + (x == 3 || x == 4 ? (y == 4 ? 22 : y == 5 ? 6 : 0) : 0),
      2 => (cx + cy) * 9 - 24,
      3 => (cx + cy) * 5 - (y == 7 ? 14 : 0),
      4 => (y == 1 ? 18 : 0) + cx * 3,
      5 => (cx + cy) * 2,
      _ => end ? (cx + cy) * 9 : (y == 7 && (x == 6 || x == 2) ? 32 : y == 7 && x != 3 && x != 5 ? 12 : y < 7 ? -30 : 0),
    };
  }

  static int eval(Pos p) {
    var mat = 0;
    for (final q in p.b) {
      if (q.abs() != 6) mat += _val[q.abs()];
    }
    final end = mat < 2800;
    var t = 0;
    for (var i = 0; i < 64; i++) {
      final q = p.b[i];
      if (q > 0) t += _val[q] + _pst(q, i, end);
      if (q < 0) t -= _val[-q] + _pst(-q, i ^ 56, end);
    }
    return p.w ? t : -t;
  }

  @override
  dynamic bot(S v, int seat, Random r) {
    final p = pos(v);
    var nodes = 0;
    int key(int m) {
      final c = p.b[m >> 6 & 63].abs();
      return (c == 0 ? 0 : _val[c] * 10 - _val[p.b[m & 63].abs()] + 10000) + (m >> 12) * 100;
    }

    int quiesce(int a, int z, int d) {
      nodes++;
      final st = eval(p);
      if (st >= z || d == 0) return st;
      if (st > a) a = st;
      for (final m in p.pseudo(capsOnly: true)..sort((x, y) => key(y) - key(x))) {
        if (p.b[m >> 6 & 63].abs() == 6) return 90000;
        final u = p.make(m);
        final bad = p.attacked(p.b.indexOf(p.w ? -6 : 6), p.w);
        final sc = bad ? -100000 : -quiesce(-z, -a, d - 1);
        p.undo(m, u);
        if (sc >= z) return sc;
        if (sc > a) a = sc;
      }
      return a;
    }

    int search(int d, int a, int z, int ply) {
      if (d == 0 || nodes > 40000) return quiesce(a, z, 5);
      nodes++;
      var any = false;
      for (final m in p.pseudo()..sort((x, y) => key(y) - key(x))) {
        final u = p.make(m);
        if (p.attacked(p.b.indexOf(p.w ? -6 : 6), p.w)) {
          p.undo(m, u);
          continue;
        }
        any = true;
        final sc = -search(d - 1, -z, -a, ply + 1);
        p.undo(m, u);
        if (sc >= z) return sc;
        if (sc > a) a = sc;
      }
      if (!any) return p.check ? -80000 + ply : 0;
      return a;
    }

    final ms = p.legal()..shuffle(r);
    ms.sort((x, y) => key(y) - key(x));
    var bs = -1000000000, bm = ms.first;
    for (final m in ms) {
      final u = p.make(m);
      final rep = (v['seen'] as Map)['${p.b.join(',')}${p.w}${p.cas}-1'] ?? 0;
      var sc = -search(2, -200000, -(max(bs, -200000)) + 14, 1) + r.nextInt(12);
      if (rep != 0 && sc > -150) sc -= 60;
      p.undo(m, u);
      if (sc > bs) {
        bs = sc;
        bm = m;
      }
    }
    return bm;
  }
}
