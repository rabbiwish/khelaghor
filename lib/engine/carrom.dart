import 'dart:math';
import 'core.dart';

/// ক্যারমের পদার্থবিদ্যা। মাপ মিলিমিটারে, বোর্ড ৭৪০×৭৪০।
/// শুধু + − × ÷ আর sqrt ব্যবহার করা হয়েছে, যাতে সব ফোন ও সার্ভারে ফল হুবহু এক হয়।
class Sim {
  Sim(List coins, double sx, double sy, double vx, double vy) {
    t.add(3);
    x.add(sx);
    y.add(sy);
    this.vx.add(vx);
    this.vy.add(vy);
    for (final c in coins) {
      t.add(c[0] as int);
      x.add((c[1] as num).toDouble());
      y.add((c[2] as num).toDouble());
      this.vx.add(0);
      this.vy.add(0);
    }
    inn = List.filled(t.length, false);
  }
  static const w = 740.0, rc = 16.0, rs = 20.6, pocket = 25.0, pc = 24.0;
  static const dt = 1 / 300, fric = 1150.0;
  final List<int> t = []; // ০ কালো ১ সাদা ২ লাল ৩ স্ট্রাইকার
  final List<double> x = [], y = [], vx = [], vy = [];
  late List<bool> inn;
  int steps = 0;
  double hit = 0; // শেষ ধাপে সবচেয়ে জোরালো ধাক্কা (শব্দের জন্য)

  double rad(int i) => t[i] == 3 ? rs : rc;

  /// এক ধাপ; সব থামলে false।
  bool step() {
    hit = 0;
    steps++;
    var moving = false;
    final n = t.length;
    for (var i = 0; i < n; i++) {
      if (inn[i]) continue;
      final v2 = vx[i] * vx[i] + vy[i] * vy[i];
      if (v2 == 0) continue;
      final v = sqrt(v2), nv = v - fric * dt;
      if (nv <= 0) {
        vx[i] = vy[i] = 0;
        continue;
      }
      moving = true;
      vx[i] *= nv / v;
      vy[i] *= nv / v;
      x[i] += vx[i] * dt;
      y[i] += vy[i] * dt;
      for (final px in const [pc, w - pc]) {
        for (final py in const [pc, w - pc]) {
          final dx = x[i] - px, dy = y[i] - py;
          if (dx * dx + dy * dy < pocket * pocket) {
            inn[i] = true;
            vx[i] = vy[i] = 0;
          }
        }
      }
      if (inn[i]) continue;
      final r = rad(i);
      if (x[i] < r) {
        x[i] = r;
        vx[i] = -vx[i] * .78;
      } else if (x[i] > w - r) {
        x[i] = w - r;
        vx[i] = -vx[i] * .78;
      }
      if (y[i] < r) {
        y[i] = r;
        vy[i] = -vy[i] * .78;
      } else if (y[i] > w - r) {
        y[i] = w - r;
        vy[i] = -vy[i] * .78;
      }
    }
    if (!moving) return false;
    for (var i = 0; i < n; i++) {
      if (inn[i]) continue;
      for (var j = i + 1; j < n; j++) {
        if (inn[j]) continue;
        final dx = x[j] - x[i], dy = y[j] - y[i], rr = rad(i) + rad(j);
        final d2 = dx * dx + dy * dy;
        if (d2 >= rr * rr || d2 == 0) continue;
        final d = sqrt(d2), nx = dx / d, ny = dy / d;
        final mi = t[i] == 3 ? 2.6 : 1.0, mj = t[j] == 3 ? 2.6 : 1.0;
        final push = (rr - d) / (mi + mj);
        x[i] -= nx * push * mj;
        y[i] -= ny * push * mj;
        x[j] += nx * push * mi;
        y[j] += ny * push * mi;
        final rel = (vx[j] - vx[i]) * nx + (vy[j] - vy[i]) * ny;
        if (rel >= 0) continue;
        final k = -1.9 * rel / (mi + mj);
        if (-rel > hit) hit = -rel;
        vx[i] -= k * mj * nx;
        vy[i] -= k * mj * ny;
        vx[j] += k * mi * nx;
        vy[j] += k * mi * ny;
      }
    }
    return steps < 2400;
  }

  void run() {
    while (step()) {}
  }
}

/// ক্যারম (পয়েন্টের খেলা): কালো ১০, সাদা ২০, লাল ৫০
class Carrom extends Game {
  @override
  String get id => 'carrom';
  @override
  List<int> get counts => [2, 3, 4];
  static const base = 622.0, lo = 160.0, hi = 580.0, vmax = 2500.0;
  static const pts = [10, 20, 50];

  static List<double> _rot(double x, double y, int k) => switch (k) {
        0 => [x, y],
        1 => [y, Sim.w - x],
        2 => [Sim.w - x, Sim.w - y],
        _ => [Sim.w - y, x],
      };

  /// খেলোয়াড়ের চোখের স্থানাঙ্ক (নিজে নিচে) থেকে বোর্ডের স্থানাঙ্ক
  static List<double> toBoard(double x, double y, int side) => _rot(x, y, side);
  static List<double> toEye(double x, double y, int side) => _rot(x, y, (4 - side) % 4);

  static int side(S s, int seat) => (s['side'] as List)[seat] as int;

  @override
  S init(int n, S o, Random r) {
    const c = Sim.w / 2, d = 32.4;
    // ছয়কোনা ঘুঁটি সাজানো: মাঝে লাল, চারপাশে সাদা-কালো
    const h = 0.8660254037844386;
    const ring1 = [[1.0, 0.0], [.5, h], [-.5, h], [-1.0, 0.0], [-.5, -h], [.5, -h]];
    final coins = <List<num>>[[2, c, c]];
    for (var i = 0; i < 6; i++) {
      coins.add([i.isEven ? 1 : 0, c + ring1[i][0] * d, c + ring1[i][1] * d]);
    }
    for (var i = 0; i < 6; i++) {
      final a = ring1[i], b = ring1[(i + 1) % 6];
      coins.add([1, c + a[0] * 2 * d, c + a[1] * 2 * d]);
      coins.add([0, c + (a[0] + b[0]) * d, c + (a[1] + b[1]) * d]);
    }
    return {
      'n': 0, 'turn': r.nextInt(n), 'side': n == 2 ? [0, 2] : List.generate(n, (i) => i),
      'coins': [for (final k in coins) [k[0], _r(k[1]), _r(k[2])]],
      'score': List.filled(n, 0).toList(), 'queen': null, 'shots': 0, 'last': null, 'anim': 0,
    };
  }

  static double _r(num v) => (v * 100).round() / 100;

  static bool clear(List coins, double x, double y, double r) => coins.every((c) {
        final dx = (c[1] as num) - x, dy = (c[2] as num) - y, m = r + Sim.rc;
        return dx * dx + dy * dy > m * m;
      });

  void _respot(List coins, int type) {
    const c = Sim.w / 2;
    for (var ring = 0; ring < 14; ring++) {
      final k = ring == 0 ? 1 : ring * 6;
      for (var i = 0; i < k; i++) {
        final x = _r(c + cos(2 * pi * i / k) * ring * 17), y = _r(c + sin(2 * pi * i / k) * ring * 17);
        if (clear(coins, x, y, Sim.rc)) {
          coins.add([type, x, y]);
          return;
        }
      }
    }
    coins.add([type, c, c]);
  }

  static Sim simOf(S s, int seat, List m, [List? coins]) {
    final sd = side(s, seat);
    final p = toBoard((m[0] as num).toDouble(), base, sd);
    final o = toBoard(0, 0, sd), q = toBoard((m[1] as num).toDouble(), (m[2] as num).toDouble(), sd);
    return Sim(coins ?? s['coins'] as List, p[0], p[1], (q[0] - o[0]) * vmax, (q[1] - o[1]) * vmax);
  }

  /// চাল: [স্ট্রাইকারের x, দিক x, দিক y]; দিকের দৈর্ঘ্যই জোর (০-১), সব নিজের চোখের স্থানাঙ্কে।
  @override
  String? apply(S s, int seat, dynamic m, Random r) {
    if (m is! List || m.length != 3 || m.any((e) => e is! num || !e.isFinite)) return 'চালটা ঠিক হয়নি।';
    final sx = (m[0] as num).toDouble(), dx = (m[1] as num).toDouble(), dy = (m[2] as num).toDouble();
    if (sx < lo || sx > hi) return 'স্ট্রাইকার দাগের মধ্যে রাখুন।';
    if (dy > -0.02 || dx * dx + dy * dy > 1.0001) return 'সামনের দিকে মারুন।';
    final before = clone({'c': s['coins']})['c'] as List;
    final at = toBoard(sx, base, side(s, seat));
    if (!clear(before, at[0], at[1], Sim.rs)) return 'এখানে গুটি আছে, স্ট্রাইকার সরান।';
    final sim = simOf(s, seat, m)..run();
    final coins = <dynamic>[], inn = <int>[];
    for (var i = 1; i < sim.t.length; i++) {
      sim.inn[i] ? inn.add(sim.t[i]) : coins.add([sim.t[i], _r(sim.x[i]), _r(sim.y[i])]);
    }
    final foul = sim.inn[0];
    var gain = 0;
    String? note;
    final pending = s['queen'] != null;
    final plain = inn.where((t) => t != 2).toList(), gotQ = inn.contains(2);
    if (foul) {
      gain = -10;
      note = 'স্ট্রাইকার পকেটে! ১০ কাটা';
      for (final t in inn) {
        _respot(coins, t);
      }
      if (pending) _respot(coins, 2);
      s['queen'] = null;
    } else {
      for (final t in plain) {
        gain += pts[t];
      }
      if (gotQ) {
        if (plain.isNotEmpty || coins.isEmpty) {
          gain += 50;
          note = 'লাল গুটি পাকা!';
        } else {
          s['queen'] = seat;
          note = 'লাল পড়েছে, এবার আরেকটা ফেলে পাকা করুন';
        }
      } else if (pending) {
        if (plain.isNotEmpty) {
          gain += 50;
          note = 'লাল গুটি পাকা!';
        } else {
          _respot(coins, 2);
          note = 'লাল পাকা হয়নি, মাঝখানে ফেরত';
        }
        s['queen'] = null;
      }
    }
    s['score'][seat] = max(0, (s['score'][seat] as int) + gain);
    s['coins'] = coins;
    s['shots'] = s['shots'] + 1;
    s['last'] = {'seat': seat, 'm': m, 'before': before, 'gain': gain, 'note': note};
    s['anim'] = (sim.steps * Sim.dt * 1000).round() + 500;
    if (foul || inn.isEmpty) s['turn'] = (seat + 1) % (s['score'] as List).length;
    bump(s);
    if (coins.isEmpty && s['queen'] == null) {
      finish(s, placeByScore(s['score'] as List), 'সব গুটি শেষ');
    } else if (s['shots'] >= 200) {
      finish(s, placeByScore(s['score'] as List), '২০০ চাল হয়ে গেছে');
    }
    return null;
  }

  @override
  int limit(S s) => 60000;
  @override
  int botDelay(S s, Random r) => 900 + r.nextInt(700);

  @override
  dynamic bot(S v, int seat, Random r) {
    final sd = side(v, seat);
    final eye = [
      for (final c in v['coins'] as List)
        [(c[0] as int).toDouble(), ...toEye((c[1] as num).toDouble(), (c[2] as num).toDouble(), sd)]
    ];
    bool free(double x) => eye.every((c) {
          final dx = c[1] - x, dy = c[2] - base;
          return dx * dx + dy * dy > (Sim.rs + Sim.rc) * (Sim.rs + Sim.rc);
        });
    final xs = [for (var x = lo; x <= hi; x += 42) if (free(x)) x];
    final cand = <(double, List<double>)>[];
    for (final c in eye) {
      for (final px in const [Sim.pc, Sim.w - Sim.pc]) {
        for (final py in const [Sim.pc, Sim.w - Sim.pc]) {
          final gx = px - c[1], gy = py - c[2], gl = sqrt(gx * gx + gy * gy);
          if (gl < 1) continue;
          final tx = c[1] - gx / gl * (Sim.rc + Sim.rs), ty = c[2] - gy / gl * (Sim.rc + Sim.rs);
          for (final x in xs) {
            final ax = tx - x, ay = ty - base, al = sqrt(ax * ax + ay * ay);
            if (al < 5 || ay > -8) continue;
            final cut = (ax * gx + ay * gy) / (al * gl);
            if (cut < .35) continue;
            var block = 0;
            for (final o in eye) {
              if (identical(o, c)) continue;
              final k = ((o[1] - x) * ax + (o[2] - base) * ay) / al;
              if (k > 0 && k < al) {
                final e = ((o[1] - x) * ay - (o[2] - base) * ax).abs() / al;
                if (e < Sim.rc + Sim.rs) block++;
              }
            }
            final pw = min(1.0, sqrt(2 * Sim.fric * (al + gl / (cut * cut)) * 1.5) / Carrom.vmax + .06);
            cand.add((cut * 300 - gl * .3 - block * 160 + c[0] * 12, [x, ax / al * pw, ay / al * pw]));
          }
        }
      }
    }
    cand.sort((a, b) => b.$1.compareTo(a.$1));
    List<double>? best;
    var bs = -1e9;
    for (final c in cand.take(22)) {
      final sim = simOf(v, seat, c.$2)..run();
      var sc = r.nextDouble();
      for (var i = 1; i < sim.t.length; i++) {
        if (sim.inn[i]) sc += pts[sim.t[i]];
      }
      if (sim.inn[0]) sc -= 60;
      if (sc > bs) {
        bs = sc;
        best = c.$2;
      }
    }
    if (best == null) {
      final x = xs.isEmpty ? lo : pick(xs, r);
      best = [x, (r.nextDouble() - .5) * .8, -.8];
    }
    // মানুষের মতো একটু হাত কাঁপা
    final j = (r.nextDouble() - .5) * .06;
    var dx = best[1] - best[2] * j, dy = min(-.03, best[2] + best[1] * j);
    final l = sqrt(dx * dx + dy * dy);
    if (l > 1) {
      dx /= l;
      dy /= l;
    }
    double q(double a) => (a * 10000).truncate() / 10000;
    return [q(best[0]), q(dx), min(-.0201, q(dy))];
  }
}
