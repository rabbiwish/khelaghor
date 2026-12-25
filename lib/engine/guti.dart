import 'dart:math';
import 'core.dart';

/// দাগ-কাটা বোর্ড: বিন্দু আর সোজা দাগ। চাল আর টপকানো দুটোই দাগ ধরে।
class Geo {
  Geo(this.pts, this.lines)
      : adj = List.generate(pts.length, (_) => <int>[]),
        jumps = List.generate(pts.length, (_) => <List<int>>[]) {
    for (final l in lines) {
      for (var i = 0; i + 1 < l.length; i++) {
        adj[l[i]].add(l[i + 1]);
        adj[l[i + 1]].add(l[i]);
      }
      for (var i = 0; i + 2 < l.length; i++) {
        jumps[l[i]].add([l[i + 1], l[i + 2]]);
        jumps[l[i + 2]].add([l[i + 1], l[i]]);
      }
    }
  }
  final List<List<int>> pts, lines;
  final List<List<int>> adj;
  final List<List<List<int>>> jumps; // [মাঝের বিন্দু, যেখানে নামবে]

  static List<List<List<int>>> _square() => [
        for (var i = 0; i < 5; i++) [for (var x = 0; x < 5; x++) [x, i]],
        for (var i = 0; i < 5; i++) [for (var y = 0; y < 5; y++) [i, y]],
        [for (var i = 0; i < 5; i++) [i, i]],
        [for (var i = 0; i < 5; i++) [4 - i, i]],
        [[2, 0], [1, 1], [0, 2]],
        [[2, 0], [3, 1], [4, 2]],
        [[0, 2], [1, 3], [2, 4]],
        [[4, 2], [3, 3], [2, 4]],
      ];

  static Geo _of(List<List<List<int>>> ls) {
    final pts = <List<int>>[], ix = <String, int>{};
    final all = [for (final l in ls) ...l]..sort((a, b) => a[1] != b[1] ? a[1] - b[1] : a[0] - b[0]);
    for (final p in all) {
      ix.putIfAbsent('$p', () {
        pts.add(p);
        return pts.length - 1;
      });
    }
    return Geo(pts, [for (final l in ls) [for (final p in l) ix['$p']!]]);
  }

  static final Geo square = _of(_square());

  static final Geo sholo = _of([
    ..._square().where((l) => l.length == 5 && !(l[0][0] == 2 && l[4][0] == 2)),
    [for (var y = -2; y <= 6; y++) [2, y]],
    [[0, -2], [1, -1], [2, 0], [3, 1], [4, 2]],
    [[4, -2], [3, -1], [2, 0], [1, 1], [0, 2]],
    [[0, 6], [1, 5], [2, 4], [3, 3], [4, 2]],
    [[4, 6], [3, 5], [2, 4], [1, 3], [0, 2]],
    [[1, -1], [2, -1], [3, -1]],
    [[0, -2], [2, -2], [4, -2]],
    [[1, 5], [2, 5], [3, 5]],
    [[0, 6], [2, 6], [4, 6]],
  ]);
}

/// ষোলো গুটি
class Guti extends Game {
  @override
  String get id => 'guti';
  @override
  List<int> get counts => [2];
  static Geo get geo => Geo.sholo;

  @override
  S init(int n, S o, Random r) => {
        'n': 0, 'turn': o['flip'] == true ? 1 : 0, 'chain': null, 'quiet': 0, 'last': null,
        // আসন ০ নিচে (y>2), আসন ১ ওপরে
        'b': [for (final p in geo.pts) p[1] < 2 ? 1 : (p[1] > 2 ? 0 : -1)],
      };

  static List<List<int>> caps(List b, int f, int me) =>
      [for (final j in geo.jumps[f]) if (b[j[0]] == 1 - me && b[j[1]] == -1) j];

  /// [from] থেকে কোথায় যাওয়া যায়
  static List<int> targets(S s, int f) {
    final b = s['b'] as List, me = b[f] as int;
    if (me != s['turn'] || (s['chain'] != null && s['chain'] != f)) return [];
    return [
      if (s['chain'] == null) for (final t in geo.adj[f]) if (b[t] == -1) t,
      for (final j in caps(b, f, me)) j[1],
    ];
  }

  static bool canMove(S s) => [for (var i = 0; i < geo.pts.length; i++) i].any((i) => s['b'][i] == s['turn'] && targets(s, i).isNotEmpty);

  @override
  String? apply(S s, int seat, dynamic m, Random r) {
    final b = s['b'] as List;
    if (m == 'stop') {
      if (s['chain'] == null) return 'আগে একটা চাল দিন।';
    } else {
      if (m is! List || m.length != 2 || m.any((e) => e is! int)) return 'চালটা ঠিক হয়নি।';
      final f = m[0] as int, t = m[1] as int;
      if (f < 0 || f >= b.length || b[f] != seat || !targets(s, f).contains(t)) return 'ওখানে যাওয়া যাবে না।';
      final j = caps(b, f, seat).where((x) => x[1] == t);
      b[f] = -1;
      b[t] = seat;
      s['last'] = {'from': f, 'to': t, 'over': j.isEmpty ? null : j.first[0]};
      s['anim'] = 300;
      if (j.isNotEmpty) {
        b[j.first[0]] = -1;
        s['quiet'] = 0;
        if (!b.contains(1 - seat)) {
          finish(s, seat == 0 ? [1, 2] : [2, 1], 'সব গুটি খেয়ে ফেলেছে');
          return null;
        }
        if (caps(b, t, seat).isNotEmpty) {
          s['chain'] = t;
          bump(s);
          return null;
        }
      } else {
        s['quiet'] = s['quiet'] + 1;
      }
    }
    s['chain'] = null;
    s['turn'] = 1 - seat;
    bump(s);
    if (!canMove(s)) {
      finish(s, seat == 0 ? [1, 2] : [2, 1], 'প্রতিপক্ষের চাল দেওয়ার জায়গা নেই');
    } else if (s['quiet'] >= 60) {
      finish(s, placeByScore([b.where((x) => x == 0).length, b.where((x) => x == 1).length]),
          'অনেকক্ষণ কেউ গুটি খায়নি, তাই গুটির হিসাবে');
    }
    return null;
  }

  @override
  dynamic bot(S v, int seat, Random r) {
    final b = (v['b'] as List).cast<int>().toList();
    var nodes = 0;
    final np = geo.pts.length;

    List<List<int>> gen(int me, int? chain) {
      final out = <List<int>>[], quiet = <List<int>>[];
      for (var f = 0; f < np; f++) {
        if (b[f] != me || (chain != null && chain != f)) continue;
        for (final j in geo.jumps[f]) {
          if (b[j[0]] == 1 - me && b[j[1]] == -1) out.add([f, j[1], j[0]]);
        }
        if (chain == null) {
          for (final t in geo.adj[f]) {
            if (b[t] == -1) quiet.add([f, t, -1]);
          }
        }
      }
      return [...out, ...quiet];
    }

    int eval(int me) {
      var t = 0;
      for (var i = 0; i < np; i++) {
        if (b[i] == me) t += 100;
        if (b[i] == 1 - me) t -= 100;
      }
      return t;
    }

    int search(int me, int? chain, int d, int a, int z) {
      nodes++;
      if (d <= 0 && chain == null || nodes > 120000) return eval(me);
      var best = -99999;
      if (chain != null) {
        best = -search(1 - me, null, d - 1, -z, -a);
        if (best > a) a = best;
        if (a >= z) return best;
      }
      for (final m in gen(me, chain)) {
        b[m[0]] = -1;
        b[m[1]] = me;
        if (m[2] >= 0) b[m[2]] = -1;
        final more = m[2] >= 0 && geo.jumps[m[1]].any((j) => b[j[0]] == 1 - me && b[j[1]] == -1);
        final sc = more ? search(me, m[1], d, a, z) : -search(1 - me, null, d - 1, -z, -a);
        b[m[0]] = me;
        b[m[1]] = -1;
        if (m[2] >= 0) b[m[2]] = 1 - me;
        if (sc > best) best = sc;
        if (best > a) a = best;
        if (a >= z) break;
      }
      return best;
    }

    final chain = v['chain'] as int?;
    dynamic bm = 'stop';
    var bs = chain == null ? -1000000 : -search(1 - seat, null, 4, -100000, 100000) * 10;
    final ms = gen(seat, chain)..shuffle(r);
    for (final m in ms) {
      b[m[0]] = -1;
      b[m[1]] = seat;
      if (m[2] >= 0) b[m[2]] = -1;
      final more = m[2] >= 0 && geo.jumps[m[1]].any((j) => b[j[0]] == 1 - seat && b[j[1]] == -1);
      final a = bs ~/ 10 - 2;
      final sc = (more ? search(seat, m[1], 5, a, 100000) : -search(1 - seat, null, 4, -100000, -a)) * 10 + r.nextInt(8);
      b[m[0]] = seat;
      b[m[1]] = -1;
      if (m[2] >= 0) b[m[2]] = 1 - seat;
      if (sc > bs) {
        bs = sc;
        bm = [m[0], m[1]];
      }
    }
    return bm;
  }
}

/// বাঘবন্দি: ৪ বাঘ, ২০ ছাগল
class Bagh extends Game {
  @override
  String get id => 'bagh';
  @override
  List<int> get counts => [2];
  static Geo get geo => Geo.square;

  @override
  S init(int n, S o, Random r) => {
        'n': 0, 'tiger': o['flip'] == true ? 0 : 1, 'turn': o['flip'] == true ? 1 : 0,
        'hand': 20, 'eaten': 0, 'last': null, 'seen': <String, dynamic>{}, 'quiet': 0,
        'b': [for (var i = 0; i < 25; i++) const [0, 4, 20, 24].contains(i) ? 1 : -1],
      };

  static List<int> targets(S s, int f) {
    final b = s['b'] as List;
    final tiger = s['turn'] == s['tiger'];
    if (b[f] != (tiger ? 1 : 0) || (!tiger && s['hand'] > 0)) return [];
    return [
      for (final t in geo.adj[f]) if (b[t] == -1) t,
      if (tiger) for (final j in geo.jumps[f]) if (b[j[0]] == 0 && b[j[1]] == -1) j[1],
    ];
  }

  static int trapped(List b) {
    var k = 0;
    for (var i = 0; i < 25; i++) {
      if (b[i] == 1 && !geo.adj[i].any((t) => b[t] == -1) && !geo.jumps[i].any((j) => b[j[0]] == 0 && b[j[1]] == -1)) k++;
    }
    return k;
  }

  @override
  String? apply(S s, int seat, dynamic m, Random r) {
    final b = s['b'] as List, tiger = seat == s['tiger'];
    if (!tiger && s['hand'] > 0) {
      if (m is! int || m < 0 || m > 24 || b[m] != -1) return 'ফাঁকা বিন্দুতে ছাগল বসান।';
      b[m] = 0;
      s['hand'] = s['hand'] - 1;
      s['last'] = {'to': m};
    } else {
      if (m is! List || m.length != 2 || m.any((e) => e is! int)) return 'চালটা ঠিক হয়নি।';
      final f = m[0] as int, t = m[1] as int;
      if (f < 0 || f > 24 || !targets(s, f).contains(t)) return 'ওখানে যাওয়া যাবে না।';
      int? over;
      if (!geo.adj[f].contains(t)) over = geo.jumps[f].firstWhere((j) => j[1] == t && b[j[0]] == 0)[0];
      b[t] = b[f];
      b[f] = -1;
      if (over != null) {
        b[over] = -1;
        s['eaten'] = s['eaten'] + 1;
        s['seen'] = <String, dynamic>{};
        s['quiet'] = 0;
      }
      s['last'] = {'from': f, 'to': t, 'over': over};
      s['anim'] = 300;
    }
    s['turn'] = 1 - seat;
    bump(s);
    final tg = s['tiger'] as int;
    List<int> win(int w) => w == 0 ? [1, 2] : [2, 1];
    if (s['eaten'] >= 5) {
      finish(s, win(tg), 'বাঘ ৫টা ছাগল খেয়েছে');
    } else if (!tiger && trapped(b) == 4) {
      finish(s, win(1 - tg), 'সব বাঘ বন্দি');
    } else if (tiger && s['hand'] == 0 && ![for (var i = 0; i < 25; i++) i].any((i) => targets(s, i).isNotEmpty)) {
      finish(s, win(tg), 'ছাগলের নড়ার জায়গা নেই');
    } else if (s['hand'] == 0) {
      final k = '${b.join()}${s['turn']}';
      s['seen'][k] = (s['seen'][k] ?? 0) + 1;
      s['quiet'] = s['quiet'] + 1;
      if (s['seen'][k] >= 3) {
        finish(s, [1, 1], 'একই অবস্থা তিনবার এসেছে');
      } else if (s['quiet'] >= 100) {
        finish(s, [1, 1], 'অনেকক্ষণ কেউ ধরা পড়েনি');
      }
    }
    return null;
  }

  @override
  dynamic bot(S v, int seat, Random r) {
    final b = (v['b'] as List).cast<int>().toList();
    var hand = v['hand'] as int, eaten = v['eaten'] as int, nodes = 0;

    // চাল: [from, to, over]; from -1 মানে নতুন ছাগল
    List<List<int>> gen(bool tiger) {
      final caps = <List<int>>[], out = <List<int>>[];
      if (!tiger && hand > 0) {
        return [for (var i = 0; i < 25; i++) if (b[i] == -1) [-1, i, -1]];
      }
      for (var f = 0; f < 25; f++) {
        if (b[f] != (tiger ? 1 : 0)) continue;
        if (tiger) {
          for (final j in geo.jumps[f]) {
            if (b[j[0]] == 0 && b[j[1]] == -1) caps.add([f, j[1], j[0]]);
          }
        }
        for (final t in geo.adj[f]) {
          if (b[t] == -1) out.add([f, t, -1]);
        }
      }
      return [...caps, ...out];
    }

    void make(List<int> m, bool tiger) {
      if (m[0] >= 0) {
        b[m[0]] = -1;
      } else {
        hand--;
      }
      b[m[1]] = tiger ? 1 : 0;
      if (m[2] >= 0) {
        b[m[2]] = -1;
        eaten++;
      }
    }

    void undo(List<int> m, bool tiger) {
      if (m[0] >= 0) {
        b[m[0]] = tiger ? 1 : 0;
      } else {
        hand++;
      }
      b[m[1]] = -1;
      if (m[2] >= 0) {
        b[m[2]] = 0;
        eaten--;
      }
    }

    int eval() {
      // বাঘের পক্ষে
      var mob = 0, threat = 0, trap = 0;
      for (var i = 0; i < 25; i++) {
        if (b[i] != 1) continue;
        var k = 0;
        for (final t in geo.adj[i]) {
          if (b[t] == -1) k++;
        }
        for (final j in geo.jumps[i]) {
          if (b[j[0]] == 0 && b[j[1]] == -1) {
            k++;
            threat++;
          }
        }
        if (k == 0) trap++;
        mob += k;
      }
      if (trap == 4) return -50000;
      return eaten * 1000 + mob * 4 + threat * 25 - trap * 160;
    }

    int search(bool tiger, int d, int a, int z) {
      nodes++;
      if (eaten >= 5) return tiger ? 60000 + d : -60000 - d;
      if (d <= 0 || nodes > 90000) return tiger ? eval() : -eval();
      final ms = gen(tiger);
      if (ms.isEmpty) return -60000 - d;
      var best = -99999;
      for (final m in ms) {
        make(m, tiger);
        final sc = -search(!tiger, d - 1, -z, -a);
        undo(m, tiger);
        if (sc > best) best = sc;
        if (best > a) a = best;
        if (a >= z) break;
      }
      return best;
    }

    final tiger = seat == v['tiger'];
    var bs = -1000000000;
    List<int>? bm;
    for (final m in gen(tiger)..shuffle(r)) {
      make(m, tiger);
      final sc = -search(!tiger, 4, -100000, -(max(bs, -100000)) + 12) + r.nextInt(10);
      undo(m, tiger);
      if (sc > bs) {
        bs = sc;
        bm = m;
      }
    }
    return bm![0] < 0 ? bm[1] : [bm[0], bm[1]];
  }
}
