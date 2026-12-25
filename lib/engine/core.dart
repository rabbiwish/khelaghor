/// খেলাঘরের গেম ইঞ্জিন। এই ফোল্ডারে Flutter-এর কিছু ব্যবহার করা যাবে না,
/// কারণ একই কোড অনলাইন সার্ভারেও চলে (server/entry.dart)।
library;

import 'dart:convert';
import 'dart:math';

typedef S = Map<String, dynamic>;

S clone(S s) => jsonDecode(jsonEncode(s)) as S;

abstract class Game {
  String get id;

  /// কতজন খেলতে পারে।
  List<int> get counts;

  S init(int n, S opts, Random r);

  /// চাল দেয়। ঠিক হলে null, না হলে বাংলায় কারণ।
  String? apply(S s, int seat, dynamic m, Random r);

  /// এখন কার কার চাল দেওয়ার কথা।
  List<int> active(S s) => s['over'] != null ? [] : [s['turn'] as int];

  /// কম্পিউটারের চাল। [v] শুধু ওই খেলোয়াড় যা দেখতে পায়।
  dynamic bot(S v, int seat, Random r);

  /// খেলোয়াড় যা দেখতে পায়; গোপন তথ্য বাদ দিয়ে। seat -1 মানে দর্শক।
  S view(S s, int seat) => s;

  /// নিজে থেকে এগোনোর সময় (মিলিসেকেন্ড), না থাকলে null।
  int? auto(S s) => null;
  void advance(S s, Random r) {}

  /// অনলাইনে এক চালের সময়।
  int limit(S s) => 45000;

  int botDelay(S s, Random r) => 700 + r.nextInt(500);
}

void bump(S s) => s['n'] = ((s['n'] ?? 0) as int) + 1;

void finish(S s, List<int> place, String why) {
  s['over'] = {'place': place, 'why': why};
}

/// বেশি পয়েন্টে আগে; সমান হলে একই স্থান।
List<int> placeByScore(List score) =>
    [for (final a in score) 1 + score.where((b) => (b as num) > (a as num)).length];

T pick<T>(List<T> l, Random r) => l[r.nextInt(l.length)];

/// একটা চলমান খেলা: অবস্থা + ঘড়ি। ফোনে আর সার্ভারে একই ক্লাস।
class Table {
  Table(this.g, this.s, this.deadline, this.clock, this.due);
  final Game g;
  S s;
  int deadline, clock, due;

  static Table start(Game g, int n, S opts, Random r, int now, Set<int> bots, bool timed) {
    final t = Table(g, clone(g.init(n, opts, r)..['seats'] = n), 0, -1, 0);
    t._clock(now, bots, r, timed);
    return t;
  }

  S toJson() => {'s': s, 'deadline': deadline, 'clock': clock, 'due': due};
  static Table from(Game g, S j) =>
      Table(g, j['s'] as S, j['deadline'] as int, j['clock'] as int, j['due'] as int);

  bool get over => s['over'] != null;

  void _clock(int now, Set<int> bots, Random r, bool timed) {
    final anim = (s['anim'] ?? 0) as int;
    if (over) {
      due = deadline = 0;
      return;
    }
    final n = (s['n'] ?? 0) as int;
    if (n != clock) {
      clock = n;
      final a = g.auto(s);
      deadline = a != null ? now + a + anim : (timed ? now + g.limit(s) + anim : 0);
    }
    due = deadline;
    if (g.active(s).any(bots.contains)) {
      final b = now + g.botDelay(s, r) + anim;
      due = deadline == 0 ? b : min(deadline, b);
    }
  }

  String? move(int seat, dynamic m, Random r, int now, Set<int> bots, bool timed) {
    if (over) return 'খেলা শেষ হয়ে গেছে।';
    if (!g.active(s).contains(seat)) return 'এখন আপনার চাল নয়।';
    s['anim'] = 0;
    final e = g.apply(s, seat, m, r);
    if (e != null) return e;
    s = clone(s);
    _clock(now, bots, r, timed);
    return null;
  }

  /// সময় হলে কম্পিউটারের চাল বা নিজে থেকে এগোনো। কিছু বদলালে true।
  bool tick(Random r, int now, Set<int> bots, bool timed) {
    if (over || due == 0 || now < due) return false;
    s['anim'] = 0;
    final act = g.active(s);
    final a = g.auto(s);
    final b = act.where(bots.contains);
    if (a != null && deadline != 0 && now >= deadline) {
      g.advance(s, r);
    } else if (act.isNotEmpty) {
      final seat = b.isNotEmpty ? b.first : act.first;
      final e = g.apply(s, seat, g.bot(clone(g.view(s, seat)), seat, r), r);
      if (e != null) throw StateError('${g.id} bot: $e');
    } else {
      return false;
    }
    s = clone(s);
    _clock(now, bots, r, timed);
    return true;
  }
}
