import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'engine/engine.dart';
import 'ui/kit.dart';

abstract class Session extends ChangeNotifier {
  late Game g;
  S? v; // আমি যা দেখতে পাই
  int me = 0;
  List<String> names = [];
  Set<int> bots = {};
  DateTime? deadline;
  String? error;
  bool get online => false;
  bool get pass => false;
  bool busy = false;

  bool get mine => v != null && !busy && g.active(v!).contains(me);
  bool get over => v?['over'] != null;
  int get now => DateTime.now().millisecondsSinceEpoch;

  /// নিচে কে বসে: বোর্ড কার দিক থেকে দেখানো হবে
  int get bottom => pass ? 0 : max(0, me);

  Future<void> send(dynamic m);
  void again();
}

class LocalSession extends Session {
  LocalSession(Game game, this.n, this.opts, this._names, {required this.passMode, this.quick = false}) {
    g = game;
    _start();
    _timer = Timer.periodic(Duration(milliseconds: quick ? 10 : 80), (_) => _tick());
  }
  final int n;
  final S opts;
  final List<String> _names;
  final bool passMode, quick;
  final _r = Random.secure();
  late Table t;
  late Timer _timer;

  /// চিরকুট দেখা শেষ না হওয়া পর্যন্ত পরের জনের কাছে যাবে না
  bool hold = false;

  @override
  bool get pass => passMode;

  void _start() {
    names = _names;
    bots = passMode ? {} : {for (var i = 1; i < n; i++) i};
    t = Table.start(g, n, {...opts, '_humans': passMode ? n : 1, '_bots': bots.toList()}, _r, now, bots, false);
    _sync();
  }

  void _sync() {
    if (passMode && !hold) {
      final a = g.active(t.s);
      if (a.isNotEmpty) me = a.first;
    }
    v = clone(g.view(t.s, me));
    deadline = g.auto(t.s) != null && t.deadline > 0 ? DateTime.fromMillisecondsSinceEpoch(t.deadline) : null;
    notifyListeners();
  }

  void release() {
    hold = false;
    _sync();
  }

  int _skip = 0; // পরীক্ষায় অপেক্ষা বাদ দিতে
  void _tick() {
    if (hold) return;
    if (quick) _skip += 1000000;
    if (t.tick(_r, now + _skip, bots, false)) _sync();
  }

  @override
  Future<void> send(dynamic m) async {
    error = t.move(me, m, _r, now, bots, false);
    if (error == null) {
      _sync();
    } else {
      hold = false;
      notifyListeners();
    }
  }

  @override
  void again() {
    hold = false;
    if (const ['chess', 'bagh', 'guti', 'tic'].contains(g.id)) opts['flip'] = opts['flip'] != true;
    _start();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}

class NetError implements Exception {
  NetError(this.text, [this.gone = false]);
  final String text;
  final bool gone;
}

class Api {
  static const site = 'https://chor-dakat-police.vercel.app';
  static const base = 'https://njfjqewwpeehmedjoczf.supabase.co';
  static const key = String.fromEnvironment('KEY', defaultValue: 'sb_publishable_oV61qgKCk3q4qw6ajdSXAw_TbejjStW');
  static http.Client client = http.Client();

  static Future<dynamic> _post(String path, S body, [String host = base]) async {
    final http.Response r;
    try {
      r = await client
          .post(Uri.parse('$host$path'), headers: {'apikey': key, 'content-type': 'application/json'}, body: jsonEncode(body))
          .timeout(const Duration(seconds: 12));
    } catch (_) {
      throw NetError('ইন্টারনেট সংযোগ পাওয়া যাচ্ছে না।');
    }
    dynamic j;
    try {
      j = jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {}
    if (r.statusCode >= 400) {
      final m = j is Map ? '${j['message'] ?? j['err'] ?? ''}' : '';
      throw NetError(m.contains(RegExp('[\u0985-\u09b9]')) ? m : 'সার্ভারে সমস্যা হয়েছে, আবার চেষ্টা করুন।', j is Map && j['code'] == 'P0002');
    }
    return j;
  }

  static Future<dynamic> rpc(String f, S a) => _post('/rest/v1/rpc/$f', a);
  static Future<dynamic> play(S a) => _post('/api/khela', a, site);
}

class OnlineSession extends Session {
  OnlineSession(this.token) {
    _poll();
  }
  final String token;
  S? room;
  int _ver = -1;
  bool lost = false, gone = false, _dead = false, _ticking = false;
  Timer? _timer, _tick;

  @override
  bool get online => true;
  bool get host => room?['host'] == true;
  bool get lobby => room == null || room!['status'] == 'lobby';
  List get players => room?['players'] as List? ?? [];
  String get code => '${room?['code'] ?? ''}';

  static Future<OnlineSession> create(String name, String game, S opts) async =>
      _open(await Api.rpc('kg_create', {'p_name': name, 'p_game': game, 'p_opts': opts}) as String);
  static Future<OnlineSession> join(String code, String name) async =>
      _open(await Api.rpc('kg_join', {'p_code': code, 'p_name': name}) as String);
  static OnlineSession _open(String t) {
    prefs.setString('tok', t);
    return OnlineSession(t);
  }

  void _take(S j) {
    if (_dead) return;
    lost = false;
    room = j;
    g = games[j['game']]!;
    me = j['seat'] as int;
    final ver = j['ver'] as int;
    if (j['status'] == 'lobby') {
      v = null;
      names = [for (final p in players) p['name'] as String];
    } else {
      names = (j['names'] as List).cast<String>();
      bots = (j['bots'] as List).cast<int>().toSet();
      if (j['view'] != null && ver >= _ver) {
        v = j['view'] as S;
        busy = false;
      }
      final l = j['left'] as int?;
      deadline = l == null ? null : DateTime.now().add(Duration(milliseconds: l));
      _plan(j);
    }
    if (ver > _ver) _ver = ver;
    notifyListeners();
  }

  /// সময় হলে সার্ভারকে এগোতে বলি। সবাই একসঙ্গে না বলে আসন ধরে একটু পরপর।
  void _plan(S j) {
    _tick?.cancel();
    if (j['status'] != 'play' || j['due'] == null) return;
    final live = [for (final p in players) if (p['on'] == true) p['seat'] as int]..sort();
    final rank = max(0, live.indexOf(me));
    _tick = Timer(Duration(milliseconds: max(0, j['due'] as int) + 60 + rank * 1500), () async {
      if (_ticking || _dead) return;
      _ticking = true;
      try {
        _take(await Api.play({'token': token, 'action': 'tick'}) as S);
      } on NetError catch (_) {
      } finally {
        _ticking = false;
      }
    });
  }

  Future<void> _poll() async {
    try {
      _take(await Api.rpc('kg_poll', {'p_token': token, 'p_ver': _ver}) as S);
    } on NetError catch (e) {
      if (e.gone) {
        gone = true;
        prefs.remove('tok');
        if (!_dead) notifyListeners();
        return;
      }
      if (!lost && !_dead) {
        lost = true;
        notifyListeners();
      }
    }
    if (_dead) return;
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: lobby ? 1500 : 1000), _poll);
  }

  Future<void> _do(Future<dynamic> Function() f) async {
    error = null;
    try {
      final r = await f();
      if (r is Map) _take(r as S);
    } on NetError catch (e) {
      error = e.text;
      busy = false;
      if (!_dead) notifyListeners();
    }
  }

  @override
  Future<void> send(dynamic m) async {
    if (busy) return;
    busy = !(g.id == 'naam' && m is List && m.first == 'flag');
    notifyListeners();
    await _do(() => Api.play({'token': token, 'action': 'move', 'move': m}));
  }

  Future<void> start() => _do(() => Api.play({'token': token, 'action': 'start'}));
  Future<void> setup(String game, S opts) =>
      _do(() => Api.rpc('kg_setup', {'p_token': token, 'p_game': game, 'p_opts': opts}));
  Future<void> say(int i) => _do(() => Api.rpc('kg_say', {'p_token': token, 'p_say': i}));

  @override
  Future<void> again() async {
    final o = {...(room!['opts'] as S)};
    if (['chess', 'bagh', 'guti', 'tic'].contains(g.id)) {
      o['flip'] = o['flip'] != true;
      await setup(g.id, o);
    }
    await start();
  }

  void leave() {
    prefs.remove('tok');
    Api.rpc('kg_leave', {'p_token': token}).catchError((_) => null);
  }

  @override
  void dispose() {
    _dead = true;
    _timer?.cancel();
    _tick?.cancel();
    super.dispose();
  }
}
