import 'dart:math';
import 'core.dart';

/// কাটাকুটি: ৩×৩ (৩ মেলাও) বা ৫×৫ (৪ মেলাও)
class Tic extends Game {
  @override
  String get id => 'tic';
  @override
  List<int> get counts => [2];

  @override
  S init(int n, S o, Random r) {
    final w = o['size'] == 5 ? 5 : 3;
    return {
      'n': 0, 'w': w, 'k': w == 5 ? 4 : 3, 'turn': o['flip'] == true ? 1 : 0, 'first': o['flip'] == true ? 1 : 0,
      'b': List.filled(w * w, -1).toList(), 'last': null, 'line': null,
    };
  }

  static final _cache = <int, List<List<int>>>{};
  static List<List<int>> lines(int w, int k) => _cache.putIfAbsent(w, () => [
        for (var y = 0; y < w; y++)
          for (var x = 0; x < w; x++)
            for (final d in const [[1, 0], [0, 1], [1, 1], [-1, 1]])
              if (x + d[0] * (k - 1) >= 0 && x + d[0] * (k - 1) < w && y + d[1] * (k - 1) < w)
                [for (var i = 0; i < k; i++) (y + d[1] * i) * w + x + d[0] * i]
      ]);

  static List<int>? _won(List b, int w, int k) {
    for (final l in lines(w, k)) {
      if (b[l[0]] != -1 && l.every((i) => b[i] == b[l[0]])) return l;
    }
    return null;
  }

  @override
  String? apply(S s, int seat, dynamic m, Random r) {
    final b = s['b'] as List;
    if (m is! int || m < 0 || m >= b.length || b[m] != -1) return 'ফাঁকা ঘর বেছে নিন।';
    b[m] = seat;
    s['last'] = m;
    s['turn'] = 1 - seat;
    bump(s);
    final l = _won(b, s['w'] as int, s['k'] as int);
    if (l != null) {
      s['line'] = l;
      finish(s, seat == 0 ? [1, 2] : [2, 1], 'এক সারিতে মিলিয়েছে');
    } else if (!b.contains(-1)) {
      finish(s, [1, 1], 'সব ঘর ভরে গেছে');
    }
    return null;
  }

  @override
  dynamic bot(S v, int seat, Random r) {
    final b = (v['b'] as List).cast<int>().toList();
    final w = v['w'] as int, k = v['k'] as int;
    final free = [for (var i = 0; i < b.length; i++) if (b[i] == -1) i]..shuffle(r);
    if (w == 3) {
      if (free.length == 9) return pick(const [0, 2, 4, 4, 6, 8], r);
      if (r.nextInt(7) == 0) return free.first; // মাঝে মাঝে ভুল করে, নইলে জেতা যায় না
      int solve(int me) {
        if (_won(b, 3, 3) != null) return -10;
        var best = -99;
        for (var i = 0; i < 9; i++) {
          if (b[i] != -1) continue;
          b[i] = me;
          best = max(best, -solve(1 - me));
          b[i] = -1;
        }
        return best == -99 ? 0 : best - best.sign;
      }

      var bs = -99, bm = free.first;
      for (final i in free) {
        b[i] = seat;
        final x = -solve(1 - seat);
        b[i] = -1;
        if (x > bs) {
          bs = x;
          bm = i;
        }
      }
      return bm;
    }
    int eval(int me) {
      var t = 0;
      for (final l in lines(w, k)) {
        var a = 0, o = 0;
        for (final i in l) {
          if (b[i] == me) a++;
          if (b[i] == 1 - me) o++;
        }
        if (a > 0 && o > 0) continue;
        t += const [0, 1, 8, 60, 100000][a] - const [0, 1, 9, 80, 100000][o];
      }
      return t;
    }

    var bs = -1000000000, bm = free.first;
    for (final i in free) {
      b[i] = seat;
      var sc = eval(seat);
      if (sc < 50000) {
        var worst = sc;
        for (final j in free) {
          if (b[j] != -1) continue;
          b[j] = 1 - seat;
          worst = min(worst, eval(seat));
          b[j] = -1;
        }
        sc = worst;
      }
      b[i] = -1;
      if (sc > bs) {
        bs = sc;
        bm = i;
      }
    }
    return bm;
  }
}

/// ঘর দখল (ডট অ্যান্ড বক্স)
class Boxes extends Game {
  @override
  String get id => 'boxes';
  @override
  List<int> get counts => [2, 3, 4];

  @override
  S init(int n, S o, Random r) {
    final g = (o['size'] ?? 5) as int;
    return {
      'n': 0, 'g': g, 'turn': r.nextInt(n), 'e': List.filled(2 * g * (g + 1), -1).toList(),
      'box': List.filled(g * g, -1).toList(), 'score': List.filled(n, 0).toList(), 'last': null,
    };
  }

  /// ঘরের চার দাগ
  static List<int> sides(int g, int b) {
    final r = b ~/ g, c = b % g, h = g * (g + 1);
    return [r * g + c, (r + 1) * g + c, h + r * (g + 1) + c, h + r * (g + 1) + c + 1];
  }

  static List<int> boxesOf(int g, int e) {
    final h = g * (g + 1);
    if (e < h) {
      final r = e ~/ g, c = e % g;
      return [if (r > 0) (r - 1) * g + c, if (r < g) r * g + c];
    }
    final r = (e - h) ~/ (g + 1), c = (e - h) % (g + 1);
    return [if (c > 0) r * g + c - 1, if (c < g) r * g + c];
  }

  @override
  String? apply(S s, int seat, dynamic m, Random r) {
    final e = s['e'] as List, g = s['g'] as int;
    if (m is! int || m < 0 || m >= e.length || e[m] != -1) return 'ফাঁকা দাগ বেছে নিন।';
    e[m] = seat;
    s['last'] = m;
    var got = 0;
    for (final b in boxesOf(g, m)) {
      if (sides(g, b).every((i) => e[i] != -1)) {
        s['box'][b] = seat;
        got++;
      }
    }
    s['score'][seat] += got;
    if (got == 0) s['turn'] = (seat + 1) % (s['score'] as List).length;
    bump(s);
    if (!e.contains(-1)) finish(s, placeByScore(s['score'] as List), 'সবচেয়ে বেশি ঘর দখল');
    return null;
  }

  @override
  dynamic bot(S v, int seat, Random r) {
    final e = v['e'] as List, g = v['g'] as int;
    int open(int b) => sides(g, b).where((i) => e[i] == -1).length;
    final free = [for (var i = 0; i < e.length; i++) if (e[i] == -1) i]..shuffle(r);
    for (final i in free) {
      if (boxesOf(g, i).any((b) => open(b) == 1)) return i;
    }
    for (final i in free) {
      if (boxesOf(g, i).every((b) => open(b) > 2)) return i;
    }
    // সব দাগেই ঘর যাবে: সবচেয়ে ছোট সারি ছাড়ি
    var best = 1 << 20, bm = free.first;
    for (final i in free) {
      final mark = <int>[i];
      e[i] = 9;
      var cnt = 0, go = true;
      while (go) {
        go = false;
        for (var b = 0; b < g * g; b++) {
          if (open(b) == 1) {
            final x = sides(g, b).firstWhere((k) => e[k] == -1);
            e[x] = 9;
            mark.add(x);
            cnt++;
            go = true;
          }
        }
      }
      for (final k in mark) {
        e[k] = -1;
      }
      if (cnt < best) {
        best = cnt;
        bm = i;
      }
    }
    return bm;
  }
}
