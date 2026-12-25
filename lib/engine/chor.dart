import 'dart:math';
import 'core.dart';

/// চোর ডাকাত পুলিশ বাবু
class Chor extends Game {
  @override
  String get id => 'chor';
  @override
  List<int> get counts => [4];

  /// বাবু ৯০, পুলিশ ৮০/০, ডাকাত ৬০, চোর ০/৮০।
  static int points(String role, bool caught) => switch (role) {
        'babu' => 90,
        'police' => caught ? 80 : 0,
        'dakat' => 60,
        _ => caught ? 0 : 80,
      };

  @override
  S init(int n, S o, Random r) {
    final s = <String, dynamic>{
      'n': 0, 'round': 0, 'rounds': o['rounds'] ?? 5, 'hist': [], 'score': [0, 0, 0, 0], 'anim': 0,
    };
    _deal(s, r);
    return s;
  }

  void _deal(S s, Random r) {
    s['round'] = s['round'] + 1;
    s['chits'] = ['babu', 'police', 'dakat', 'chor']..shuffle(r);
    s['by'] = [null, null, null, null];
    s['phase'] = 'pick';
    s['guess'] = null;
    bump(s);
  }

  static String? roleOf(S s, int seat) {
    final i = (s['by'] as List).indexOf(seat);
    return i < 0 ? null : s['chits'][i] as String?;
  }

  static int seatOf(S s, String role) {
    final i = (s['chits'] as List).indexOf(role);
    return i < 0 ? -1 : (s['by'][i] ?? -1) as int;
  }

  @override
  List<int> active(S s) {
    if (s['over'] != null) return [];
    if (s['phase'] == 'pick') return [for (var i = 0; i < 4; i++) if (!(s['by'] as List).contains(i)) i];
    if (s['phase'] == 'guess') return [seatOf(s, 'police')];
    return [0, 1, 2, 3];
  }

  @override
  String? apply(S s, int seat, dynamic m, Random r) {
    if (s['phase'] == 'result') {
      if (m == 'next') advance(s, r);
      return null;
    }
    if (m is! int || m < 0 || m > 3) return 'একটা বেছে নিন।';
    if (s['phase'] == 'pick') {
      if (s['by'][m] != null) return 'এই চিরকুট আরেকজন তুলে ফেলেছে।';
      s['by'][m] = seat;
      if (!(s['by'] as List).contains(null)) {
        s['phase'] = 'guess';
        s['anim'] = 1500;
        bump(s);
      }
      return null;
    }
    if (m != seatOf(s, 'chor') && m != seatOf(s, 'dakat')) return 'বাকি দুজনের একজনকে ধরুন।';
    final caught = m == seatOf(s, 'chor');
    final row = [for (var i = 0; i < 4; i++) points(roleOf(s, i)!, caught)];
    (s['hist'] as List).add(row);
    for (var i = 0; i < 4; i++) {
      s['score'][i] += row[i];
    }
    s['guess'] = m;
    s['caught'] = caught;
    s['phase'] = 'result';
    bump(s);
    return null;
  }

  @override
  int? auto(S s) => s['phase'] == 'result' ? 9000 : null;

  @override
  void advance(S s, Random r) {
    if (s['round'] >= s['rounds']) {
      finish(s, placeByScore(s['score'] as List), 'মোট পয়েন্ট সবচেয়ে বেশি');
    } else {
      _deal(s, r);
    }
  }

  @override
  S view(S s, int seat) {
    final v = clone(s);
    if (s['phase'] == 'result' || s['over'] != null) return v;
    for (var i = 0; i < 4; i++) {
      final role = s['chits'][i];
      final public = s['phase'] == 'guess' && (role == 'babu' || role == 'police');
      if (!public && s['by'][i] != seat) v['chits'][i] = null;
      if (s['by'][i] == null) v['chits'][i] = null;
    }
    return v;
  }

  @override
  int botDelay(S s, Random r) => s['phase'] == 'result' ? 60000 : (s['phase'] == 'guess' ? 1800 : 600 + r.nextInt(500));

  @override
  dynamic bot(S v, int seat, Random r) {
    if (v['phase'] == 'result') return 'next';
    if (v['phase'] == 'pick') return pick([for (var i = 0; i < 4; i++) if (v['by'][i] == null) i], r);
    final b = seatOf(v, 'babu');
    return pick([for (var i = 0; i < 4; i++) if (i != seat && i != b) i], r);
  }
}
