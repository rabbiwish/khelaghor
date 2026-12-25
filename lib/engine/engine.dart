export 'core.dart';
export 'race.dart';
export 'chor.dart';
export 'grid.dart';
export 'guti.dart';
export 'chess.dart';
export 'cards.dart';
export 'naam.dart';
export 'carrom.dart';

import 'dart:math';
import 'core.dart';
import 'race.dart';
import 'chor.dart';
import 'grid.dart';
import 'guti.dart';
import 'chess.dart';
import 'cards.dart';
import 'naam.dart';
import 'carrom.dart';

final Map<String, Game> games = {
  for (final g in <Game>[
    Chor(), Ludo(), Guti(), Bagh(), Snakes(), Naam(), Tic(), Boxes(), CallBridge(), Twenty9(), Chess(), Carrom(),
  ])
    g.id: g
};

/// অনলাইন সার্ভারের একমাত্র দরজা। [q]: {op, game, n, opts, room, seat, move, bots, now}
S serve(S q, Random r) {
  final g = games[q['game']];
  if (g == null) return {'err': 'এই গেম নেই।'};
  final now = q['now'] as int;
  final bots = (q['bots'] as List).cast<int>().toSet();
  Table t;
  if (q['op'] == 'start') {
    t = Table.start(g, q['n'] as int, (q['opts'] ?? {}) as S, r, now, bots, true);
  } else {
    t = Table.from(g, q['room'] as S);
    if (q['op'] == 'move') {
      final e = t.move(q['seat'] as int, q['move'], r, now, bots, true);
      if (e != null) return {'err': e};
    } else {
      // পালিয়ে যাওয়া খেলোয়াড়ের জায়গায় এখনই চাল
      if (q['force'] == true && g.active(t.s).any(bots.contains)) t.due = min(t.due, now);
      if (!t.tick(r, now, bots, true)) return {'same': true};
    }
  }
  final n = t.s['seats'] as int;
  return {
    'room': t.toJson(), 'views': [for (var i = 0; i < n; i++) g.view(t.s, i)],
    'active': g.active(t.s), 'due': t.due, 'deadline': t.deadline, 'over': t.over,
  };
}
