import 'dart:math';
import 'core.dart';

/// কলব্রিজ। তাস ০-৫১: রং = c~/১৩ (০ ইস্কাপন ১ হরতন ২ রুইতন ৩ চিড়িতন), মান = c%১৩ (০=২ … ১২=টেক্কা)
class CallBridge extends Game {
  @override
  String get id => 'callbridge';
  @override
  List<int> get counts => [4];

  @override
  S init(int n, S o, Random r) {
    final s = <String, dynamic>{
      'n': 0, 'round': 0, 'rounds': o['rounds'] ?? 5, 'dealer': r.nextInt(4), 'score': [0, 0, 0, 0], 'hist': [], 'anim': 0,
    };
    _deal(s, r);
    return s;
  }

  void _deal(S s, Random r) {
    final d = List.generate(52, (i) => i)..shuffle(r);
    s['hands'] = [for (var i = 0; i < 4; i++) d.sublist(i * 13, i * 13 + 13)..sort(cmp)];
    s['round'] = s['round'] + 1;
    s['dealer'] = (s['dealer'] + 1) % 4;
    s['turn'] = (s['dealer'] + 1) % 4;
    s['phase'] = 'bid';
    s['bids'] = [null, null, null, null];
    s['won'] = [0, 0, 0, 0];
    s['trick'] = [];
    s['prev'] = null;
    bump(s);
  }

  static int cmp(int a, int b) {
    const o = [0, 1, 3, 2]; // কালো-লাল পাশাপাশি
    final x = o[a ~/ 13], y = o[b ~/ 13];
    return x != y ? x - y : b - a;
  }

  static int best(List trick) {
    var w = trick.first;
    for (final t in trick.skip(1)) {
      if (beats(t[1] as int, w[1] as int)) w = t;
    }
    return w[0] as int;
  }

  static bool beats(int a, int b) => a ~/ 13 == b ~/ 13 ? a > b : a ~/ 13 == 0;

  /// রং মেলাতেই হবে, পারলে বড় দিতে হবে; রং না থাকলে পারলে ইস্কাপন দিয়ে কাটতে হবে।
  static List<int> legal(List hand, List trick) {
    final h = hand.cast<int>();
    if (trick.isEmpty) return h.toList();
    final lead = (trick.first[1] as int) ~/ 13;
    final top = trick.firstWhere((t) => t[0] == best(trick))[1] as int;
    final same = h.where((c) => c ~/ 13 == lead).toList();
    if (same.isNotEmpty) {
      final up = same.where((c) => beats(c, top)).toList();
      return up.isNotEmpty ? up : same;
    }
    final cut = h.where((c) => c ~/ 13 == 0 && beats(c, top)).toList();
    return cut.isNotEmpty ? cut : h.toList();
  }

  @override
  List<int> active(S s) => s['over'] != null || s['phase'] == 'trick' ? [] : s['phase'] == 'deal' ? [0, 1, 2, 3] : [s['turn'] as int];

  @override
  String? apply(S s, int seat, dynamic m, Random r) {
    if (s['phase'] == 'deal') {
      if (m == 'next') advance(s, r);
      return null;
    }
    if (m is! int) return 'চালটা ঠিক হয়নি।';
    if (s['phase'] == 'bid') {
      if (m < 1 || m > 13) return '১ থেকে ১৩-এর মধ্যে কল দিন।';
      s['bids'][seat] = m;
      s['turn'] = (seat + 1) % 4;
      if (!(s['bids'] as List).contains(null)) s['phase'] = 'play';
      bump(s);
      return null;
    }
    final hand = s['hands'][seat] as List, trick = s['trick'] as List;
    if (!hand.contains(m)) return 'এই তাস আপনার হাতে নেই।';
    if (!legal(hand, trick).contains(m)) return 'রং মেলান, আর পারলে বড় তাস দিন।';
    hand.remove(m);
    trick.add([seat, m]);
    s['anim'] = 250;
    if (trick.length == 4) {
      s['phase'] = 'trick';
      s['win'] = best(trick);
      s['won'][s['win']] += 1;
    } else {
      s['turn'] = (seat + 1) % 4;
    }
    bump(s);
    return null;
  }

  @override
  int? auto(S s) => s['phase'] == 'trick' ? 1300 : (s['phase'] == 'deal' ? 12000 : null);
  @override
  int botDelay(S s, Random r) => s['phase'] == 'deal' ? 60000 : 650 + r.nextInt(500);

  @override
  void advance(S s, Random r) {
    if (s['phase'] == 'deal') return _deal(s, r);
    s['prev'] = s['trick'];
    s['trick'] = [];
    if ((s['hands'][0] as List).isNotEmpty) {
      s['phase'] = 'play';
      s['turn'] = s['win'];
      bump(s);
      return;
    }
    final row = [for (var i = 0; i < 4; i++) s['won'][i] >= s['bids'][i] ? s['bids'][i] : -(s['bids'][i] as int)];
    (s['hist'] as List).add(row);
    for (var i = 0; i < 4; i++) {
      s['score'][i] += row[i];
    }
    if (s['round'] >= s['rounds']) {
      finish(s, placeByScore(s['score'] as List), 'মোট পয়েন্ট সবচেয়ে বেশি');
    } else {
      s['phase'] = 'deal';
    }
    bump(s);
  }

  @override
  S view(S s, int seat) {
    final v = clone(s);
    for (var i = 0; i < 4; i++) {
      if (i != seat) v['hands'][i] = List.filled((s['hands'][i] as List).length, -1);
    }
    return v;
  }

  @override
  dynamic bot(S v, int seat, Random r) {
    if (v['phase'] == 'deal') return 'next';
    final h = (v['hands'][seat] as List).cast<int>();
    if (v['phase'] == 'bid') {
      var t = 0.0;
      final sp = h.where((c) => c ~/ 13 == 0).toList();
      for (final c in sp) {
        t += c >= 11 ? 1 : (c == 10 && sp.length > 2 ? .8 : 0);
      }
      t += max(0, sp.length - 3) * .7;
      for (var u = 1; u < 4; u++) {
        final l = h.where((c) => c ~/ 13 == u).map((c) => c % 13).toList();
        if (l.contains(12)) t += .9;
        if (l.contains(11) && l.length > 1 && l.length < 6) t += .6;
        if (l.contains(10) && l.length > 2 && l.length < 5) t += .2;
        if (l.length <= 1 && sp.length >= 2) t += .5;
      }
      return max(1, min(8, (t + r.nextDouble() * .3).floor()));
    }
    final trick = v['trick'] as List;
    final ok = legal(h, trick);
    int val(int c) => c % 13 + (c ~/ 13 == 0 ? 13 : 0);
    ok.sort((a, b) => val(a) - val(b));
    final need = v['won'][seat] < v['bids'][seat];
    if (trick.isEmpty) {
      final aces = ok.where((c) => c % 13 == 12 && c ~/ 13 != 0);
      if (need && aces.isNotEmpty) return aces.first;
      final low = ok.where((c) => c ~/ 13 != 0);
      if (need && ok.contains(12)) return 12;
      return low.isEmpty ? ok.first : low.first;
    }
    final top = trick.firstWhere((t) => t[0] == best(trick))[1] as int;
    final win = ok.where((c) => beats(c, top)).toList();
    if (win.isEmpty) return ok.first;
    return trick.length == 3 || win.first ~/ 13 == 0 && (trick.first[1] as int) ~/ 13 != 0 ? win.first : win.last;
  }
}

/// টোয়েন্টি নাইন। তাস ০-৩১: রং = c~/৮, জোর = c%৮ (০=৭ ১=৮ ২=বিবি ৩=সাহেব ৪=১০ ৫=টেক্কা ৬=৯ ৭=গোলাম)
class Twenty9 extends Game {
  @override
  String get id => 'c29';
  @override
  List<int> get counts => [4];
  static const pt = [0, 0, 0, 0, 1, 1, 2, 3];

  @override
  S init(int n, S o, Random r) {
    final s = <String, dynamic>{
      'n': 0, 'goal': o['goal'] ?? 3, 'dealer': r.nextInt(4), 'team': [0, 0], 'round': 0, 'hist': [], 'anim': 0,
    };
    _deal(s, r);
    return s;
  }

  void _deal(S s, Random r) {
    final d = List.generate(32, (i) => i)..shuffle(r);
    s['hands'] = [for (var i = 0; i < 4; i++) d.sublist(i * 4, i * 4 + 4)..sort(cmp)];
    s['rest'] = [for (var i = 0; i < 4; i++) d.sublist(16 + i * 4, 20 + i * 4)];
    s['round'] = s['round'] + 1;
    s['dealer'] = (s['dealer'] + 1) % 4;
    s['turn'] = (s['dealer'] + 1) % 4;
    s['phase'] = 'bid';
    s['bid'] = 0;
    s['bidder'] = null;
    s['pass'] = [false, false, false, false];
    s['said'] = [null, null, null, null];
    s['trump'] = null;
    s['shown'] = false;
    s['pair'] = null;
    s['trick'] = [];
    s['prev'] = null;
    s['pts'] = [0, 0];
    s['res'] = null;
    bump(s);
  }

  static int cmp(int a, int b) {
    const o = [0, 1, 3, 2];
    final x = o[a ~/ 8], y = o[b ~/ 8];
    return x != y ? x - y : b - a;
  }

  static int best(List trick, int? trump) {
    var w = trick.first;
    for (final t in trick.skip(1)) {
      final a = t[1] as int, b = w[1] as int;
      if (a ~/ 8 == b ~/ 8 ? a > b : a ~/ 8 == trump) w = t;
    }
    return w[0] as int;
  }

  static List<int> legal(List hand, List trick) {
    final h = hand.cast<int>().toList();
    if (trick.isEmpty) return h;
    final same = h.where((c) => c ~/ 8 == (trick.first[1] as int) ~/ 8).toList();
    return same.isEmpty ? h : same;
  }

  static bool canAsk(S s, int seat) =>
      s['phase'] == 'play' && s['turn'] == seat && !(s['shown'] as bool) && (s['trick'] as List).isNotEmpty &&
      !(s['hands'][seat] as List).any((c) => (c as int) ~/ 8 == (s['trick'][0][1] as int) ~/ 8);

  static int target(S s) {
    final b = s['bid'] as int;
    if (s['pair'] == null) return b;
    return s['pair'] == s['bidder'] % 2 ? max(16, b - 4) : min(28, b + 4);
  }

  @override
  List<int> active(S s) => s['over'] != null || s['phase'] == 'trick' ? [] : s['phase'] == 'deal' ? [0, 1, 2, 3] : [s['turn'] as int];

  @override
  String? apply(S s, int seat, dynamic m, Random r) {
    switch (s['phase']) {
      case 'deal':
        if (m == 'next') advance(s, r);
        return null;
      case 'bid':
        final passed = s['pass'] as List;
        if (m == 'pass') {
          passed[seat] = true;
          s['said'][seat] = 'pass';
        } else if (m is int && m > s['bid'] && m >= 16 && m <= 28) {
          s['bid'] = m;
          s['bidder'] = seat;
          s['said'][seat] = m;
        } else {
          return 'আগের ডাকের চেয়ে বেশি ডাকুন, নইলে পাস দিন।';
        }
        final left = [for (var i = 0; i < 4; i++) if (!passed[i]) i];
        if (left.length == 1 && s['bidder'] == null) {
          // তিনজনই পাস: শেষজনকে ১৬ নিতেই হবে
          s['bid'] = 16;
          s['bidder'] = left[0];
          s['said'][left[0]] = 16;
        }
        if (s['bid'] == 28 || (left.length == 1 && left[0] == s['bidder'])) {
          s['phase'] = 'trump';
          s['turn'] = s['bidder'];
        } else {
          var t = seat;
          do {
            t = (t + 1) % 4;
          } while (passed[t]);
          s['turn'] = t;
        }
        bump(s);
        return null;
      case 'trump':
        if (m is! int || m < 0 || m > 3) return 'একটা রং বেছে নিন।';
        s['trump'] = m;
        for (var i = 0; i < 4; i++) {
          s['hands'][i] = [...(s['hands'][i] as List).cast<int>(), ...(s['rest'][i] as List).cast<int>()]..sort(cmp);
        }
        s['rest'] = null;
        s['phase'] = 'play';
        s['turn'] = (s['dealer'] + 1) % 4;
        bump(s);
        return null;
    }
    final hand = s['hands'][seat] as List, trick = s['trick'] as List;
    if (m == 'show') {
      if (!canAsk(s, seat)) return 'এখন তুরুপ দেখা যাবে না।';
      s['shown'] = true;
      s['asked'] = seat;
      bump(s);
      return null;
    }
    if (m is! int || !hand.contains(m)) return 'এই তাস আপনার হাতে নেই।';
    if (!legal(hand, trick).contains(m)) return 'যে রং পড়েছে সেটাই দিন।';
    hand.remove(m);
    trick.add([seat, m]);
    s['anim'] = 250;
    if (trick.length == 4) {
      s['phase'] = 'trick';
      final w = best(trick, s['shown'] == true ? s['trump'] as int : null);
      s['win'] = w;
      for (final t in trick) {
        s['pts'][w % 2] += pt[(t[1] as int) % 8];
      }
      if (s['shown'] == true && s['pair'] == null) {
        final k = (s['trump'] as int) * 8;
        for (final p in [w, (w + 2) % 4]) {
          final h = s['hands'][p] as List;
          if (h.contains(k + 2) && h.contains(k + 3)) s['pair'] = w % 2;
        }
      }
    } else {
      s['turn'] = (seat + 1) % 4;
    }
    bump(s);
    return null;
  }

  @override
  int? auto(S s) => s['phase'] == 'trick' ? 1500 : (s['phase'] == 'deal' ? 12000 : null);
  @override
  int botDelay(S s, Random r) => s['phase'] == 'deal' ? 60000 : 750 + r.nextInt(500);

  @override
  void advance(S s, Random r) {
    if (s['phase'] == 'deal') return _deal(s, r);
    s['prev'] = s['trick'];
    s['trick'] = [];
    if ((s['hands'][0] as List).isNotEmpty) {
      s['phase'] = 'play';
      s['turn'] = s['win'];
      bump(s);
      return;
    }
    final t = (s['bidder'] as int) % 2;
    final ok = s['pts'][t] >= target(s);
    s['team'][t] += ok ? 1 : -1;
    s['shown'] = true;
    s['res'] = {'team': t, 'ok': ok, 'need': target(s), 'got': s['pts'][t]};
    (s['hist'] as List).add([t == 0 ? (ok ? 1 : -1) : 0, t == 1 ? (ok ? 1 : -1) : 0]);
    final g = s['goal'] as int;
    int? w;
    if (s['team'][t] >= g) w = t;
    if (s['team'][t] <= -g) w = 1 - t;
    if (w != null) {
      finish(s, [for (var i = 0; i < 4; i++) i % 2 == w ? 1 : 3], ok ? 'আগে $g পয়েন্ট হয়েছে' : 'প্রতিপক্ষ −$g হয়ে গেছে');
    } else {
      s['phase'] = 'deal';
    }
    bump(s);
  }

  @override
  S view(S s, int seat) {
    final v = clone(s)..remove('rest');
    for (var i = 0; i < 4; i++) {
      if (i != seat) v['hands'][i] = List.filled((s['hands'][i] as List).length, -1);
    }
    if (s['shown'] != true && s['bidder'] != seat) v['trump'] = null;
    return v;
  }

  @override
  dynamic bot(S v, int seat, Random r) {
    if (v['phase'] == 'deal') return 'next';
    final h = (v['hands'][seat] as List).cast<int>();
    double suit(int u) {
      var t = 0.0;
      for (final c in h) {
        if (c ~/ 8 == u) t += const [1.0, 1, 1.3, 1.4, 1.5, 1.8, 2.8, 4][c % 8];
      }
      return t;
    }

    if (v['phase'] == 'trump') {
      return [0, 1, 2, 3].reduce((a, b) => suit(a) >= suit(b) ? a : b);
    }
    if (v['phase'] == 'bid') {
      final m = [0, 1, 2, 3].map(suit).reduce(max);
      final side = h.where((c) => c % 8 >= 6).length;
      final cap = 12 + m * .75 + side * .7 + r.nextDouble();
      final cur = v['bid'] as int;
      final next = max(16, cur + 1);
      final mate = v['bidder'] != null && v['bidder'] % 2 == seat % 2;
      return next <= cap && next <= 21 && !(mate && next > 17) ? next : 'pass';
    }
    final trick = v['trick'] as List;
    final trump = v['trump'] as int?;
    if (canAsk(v, seat)) {
      final pot = trick.fold<int>(0, (a, t) => a + pt[(t[1] as int) % 8]);
      final mateWins = trick.length >= 2 && best(trick, null) % 2 == seat % 2;
      if (!mateWins && (pot > 0 || r.nextInt(3) == 0)) return 'show';
    }
    final ok = legal(h, trick);
    int p(int c) => pt[c % 8];
    if (trick.isEmpty) {
      final j = ok.where((c) => c % 8 == 7);
      if (j.isNotEmpty) return j.first;
      ok.sort((a, b) => p(a) != p(b) ? p(a) - p(b) : a % 8 - b % 8);
      return ok.first;
    }
    final tr = v['shown'] == true ? trump : null;
    final w = best(trick, tr), mate = w % 2 == seat % 2;
    bool wins(int c) => best([...trick, [seat, c]], tr) == seat;
    final win = ok.where(wins).toList()..sort((a, b) => a % 8 - b % 8);
    if (mate && (trick.length == 3 || (trick.firstWhere((t) => t[0] == w)[1] as int) % 8 == 7)) {
      ok.sort((a, b) => p(b) != p(a) ? p(b) - p(a) : a % 8 - b % 8);
      return ok.first;
    }
    if (win.isNotEmpty && (trick.length == 3 || win.last % 8 >= 6)) return win.last;
    ok.sort((a, b) => p(a) != p(b) ? p(a) - p(b) : a % 8 - b % 8);
    return ok.first;
  }
}
