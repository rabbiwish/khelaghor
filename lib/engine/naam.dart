import 'dart:math';
import 'core.dart';

/// নাম-দেশ-ফুল-ফল
class Naam extends Game {
  @override
  String get id => 'naam';
  @override
  List<int> get counts => [2, 3, 4, 5, 6];
  static const cats = ['নাম', 'দেশ', 'ফুল', 'ফল'];

  /// অক্ষর → নাম | দেশ | ফুল | ফল
  static const _raw = {
    'অ': 'অনিক অর্ণব অপু অমিত অনন্যা অদিতি|অস্ট্রেলিয়া অস্ট্রিয়া|অপরাজিতা অশোক অলকানন্দা অর্কিড|অরবরই',
    'আ': 'আকাশ আরিফ আনিকা আয়েশা আবির আলমগীর|আফগানিস্তান আর্জেন্টিনা আলজেরিয়া আমেরিকা আয়ারল্যান্ড|আকন্দ|আম আপেল আঙুর আনারস আতা আমড়া আমলকী',
    'ই': 'ইমন ইমরান ইভা ইলা ইশরাত|ইরান ইরাক ইতালি ইন্দোনেশিয়া ইয়েমেন ইংল্যান্ড||',
    'ক': 'করিম কামাল কণা কেয়া কবির|কানাডা কাতার কুয়েত কেনিয়া কিউবা কম্বোডিয়া|কদম কৃষ্ণচূড়া কামিনী কাঠগোলাপ কলাবতী কসমস|কলা কমলা কাঁঠাল কামরাঙা কুল',
    'গ': 'গণি গিয়াস গীতা গৌতম|গ্রিস গাম্বিয়া গায়ানা|গোলাপ গাঁদা গন্ধরাজ গ্ল্যাডিওলাস|গাব',
    'চ': 'চন্দন চঞ্চল চম্পা চয়ন|চীন চিলি চাদ|চামেলি চাঁপা চন্দ্রমল্লিকা চেরি|চালতা চেরি',
    'জ': 'জামাল জসিম জাহিদ জুঁই জেসমিন জয়া|জাপান জার্মানি জর্ডান জাম্বিয়া জামাইকা জিম্বাবুয়ে|জবা জুঁই জারুল জিনিয়া|জাম জামরুল জাম্বুরা জলপাই জামির',
    'ড': 'ডলি ডালিয়া ডেভিড|ডেনমার্ক ডোমিনিকা|ডালিয়া ডেইজি|ডাব ডালিম ডুমুর ডেউয়া',
    'ত': 'তানভীর তামান্না তারেক তুহিন তৃষা|তুরস্ক তাজিকিস্তান তাইওয়ান তিউনিসিয়া তানজানিয়া|তারাঝরা তমাল|তরমুজ তাল তেঁতুল তুঁত',
    'দ': 'দীপু দীপা দেলোয়ার দিলরুবা দোলন|দক্ষিণ_কোরিয়া দক্ষিণ_আফ্রিকা দক্ষিণ_সুদান|দোলনচাঁপা দোপাটি দাঁতরাঙা|দেশি_গাব',
    'ন': 'নাসির নাদিয়া নীলা নয়ন নুসরাত|নেপাল নরওয়ে নাইজেরিয়া নেদারল্যান্ডস নিউজিল্যান্ড|নয়নতারা নাগকেশর নীলকণ্ঠ নাইটকুইন|নারকেল নাশপাতি নোনা',
    'প': 'পলাশ পারভেজ পপি পিয়াস পারুল|পাকিস্তান পর্তুগাল পোল্যান্ড পেরু পানামা প্যারাগুয়ে|পদ্ম পলাশ পারুল পপি পিটুনিয়া|পেয়ারা পেঁপে পানিফল পিচ',
    'ফ': 'ফারুক ফাহিম ফারজানা ফয়সাল ফাতেমা|ফ্রান্স ফিনল্যান্ড ফিলিপাইন ফিলিস্তিন ফিজি|ফুরুস|ফুটি ফলসা',
    'ব': 'বাবুল বিথী বশির বৃষ্টি বিপ্লব|বাংলাদেশ ব্রাজিল বেলজিয়াম বাহরাইন বুলগেরিয়া বলিভিয়া|বেলি বকুল বাগানবিলাস বনফুল|বেল বরই বেদানা বাতাবি_লেবু বাঙ্গি',
    'ম': 'মামুন মিতু মনির মৌসুমি মাহমুদ মায়া|মালয়েশিয়া মিশর মালদ্বীপ মেক্সিকো মিয়ানমার মরক্কো|মালতী মাধবীলতা মহুয়া মোরগফুল|মাল্টা মেওয়া মনাক্কা',
    'ল': 'লাবণ্য লিপি লিটন লতিফ লায়লা|লেবানন লিবিয়া লাওস লুক্সেমবার্গ লাইবেরিয়া|লিলি লজ্জাবতী ল্যাভেন্ডার|লিচু লেবু লটকন',
    'শ': 'শফিক শাহীন শিউলি শারমিন শাকিল|শ্রীলঙ্কা|শিউলি শাপলা শিমুল শিরীষ শেফালি|শরিফা শসা',
    'স': 'সুমন সাকিব সুমি সাদিয়া সোহেল|সৌদি_আরব সিঙ্গাপুর সুইডেন সুইজারল্যান্ড সুদান সিরিয়া স্পেন|সূর্যমুখী সন্ধ্যামালতী সোনালু স্থলপদ্ম|সফেদা সাতকরা স্ট্রবেরি',
    'হ': 'হাসান হাবিব হেনা হৃদয় হালিমা|হাঙ্গেরি হাইতি হন্ডুরাস|হাসনাহেনা হিজল হলিহক|হরীতকী',
  };

  static List<List<String>> words(String l) =>
      (_raw[l] ?? '|||').split('|').map((x) => x.split(' ').where((w) => w.isNotEmpty).map((w) => w.replaceAll('_', ' ')).toList()).toList();

  static List<String> get letters => _raw.keys.toList();

  static String norm(String w) => w
      .replaceAll('\u09a1\u09bc', '\u09dc').replaceAll('\u09a2\u09bc', '\u09dd').replaceAll('\u09af\u09bc', '\u09df')
      .replaceAll(RegExp(r'[\s\u200c\u200d.।,\-]'), '').toLowerCase();

  static bool starts(String w, String letter) {
    final n = norm(w);
    return n.length >= 2 && n.startsWith(letter) || n == 'আম';
  }

  static bool known(String letter, int cat, String w) => words(letter)[cat].any((k) => norm(k) == norm(w));

  @override
  S init(int n, S o, Random r) {
    final s = <String, dynamic>{
      'n': 0, 'round': 0, 'rounds': o['rounds'] ?? 5, 'secs': o['secs'] ?? 75, 'humans': o['_humans'] ?? 1,
      'bots': o['_bots'] ?? [], 'used': [], 'score': List.filled(n, 0).toList(), 'hist': [], 'anim': 0,
    };
    _next(s, r);
    return s;
  }

  void _next(S s, Random r) {
    final l = pick([for (final x in letters) if (!(s['used'] as List).contains(x)) x], r);
    (s['used'] as List).add(l);
    final n = (s['score'] as List).length;
    s['letter'] = l;
    s['round'] = s['round'] + 1;
    s['phase'] = 'write';
    s['ans'] = List.filled(n, null).toList();
    s['flag'] = List.generate(n, (_) => List.generate(4, (_) => <int>[]));
    s['ok'] = [];
    bump(s);
  }

  @override
  List<int> active(S s) {
    if (s['over'] != null) return [];
    final n = (s['score'] as List).length;
    if (s['phase'] == 'write') return [for (var i = 0; i < n; i++) if (s['ans'][i] == null) i];
    return [for (var i = 0; i < n; i++) if (!(s['ok'] as List).contains(i)) i];
  }

  static bool isVoid(S s, int p, int c) {
    final f = s['flag'][p][c] as List;
    if (f.contains(p)) return true;
    final others = (s['humans'] as int) - ((s['bots'] as List).contains(p) ? 0 : 1);
    return f.isNotEmpty && f.length * 2 >= others;
  }

  /// এই দানে কে কোন ঘরে কত পেল: একা ১০, মিলে গেলে ৫।
  static List<List<int>> marks(S s) {
    final ans = s['ans'] as List, l = s['letter'] as String;
    String? good(int p, int c) {
      final w = (ans[p]?[c] ?? '') as String;
      return starts(w, l) && !isVoid(s, p, c) ? norm(w) : null;
    }

    return [
      for (var p = 0; p < ans.length; p++)
        [
          for (var c = 0; c < 4; c++)
            good(p, c) == null ? 0 : ([for (var q = 0; q < ans.length; q++) q].any((q) => q != p && good(q, c) == good(p, c)) ? 5 : 10)
        ]
    ];
  }

  @override
  String? apply(S s, int seat, dynamic m, Random r) {
    if (s['phase'] == 'write') {
      if (m is! List || m.length != 4) return 'চারটা ঘর লাগবে।';
      s['ans'][seat] = [for (final w in m) '$w'.trim().substring(0, min('$w'.trim().length, 24))];
      if (!(s['ans'] as List).contains(null)) _review(s);
      return null;
    }
    if (m == 'ok') {
      (s['ok'] as List).add(seat);
      if (active(s).isEmpty) advance(s, r);
      return null;
    }
    if (m is List && m.length == 3 && m[0] == 'flag') {
      final p = m[1], c = m[2];
      if (p is! int || c is! int || p < 0 || p >= (s['ans'] as List).length || c < 0 || c > 3) return 'চালটা ঠিক হয়নি।';
      final f = s['flag'][p][c] as List;
      f.contains(seat) ? f.remove(seat) : f.add(seat);
      return null;
    }
    return 'চালটা ঠিক হয়নি।';
  }

  void _review(S s) {
    s['ans'] = [for (final a in s['ans'] as List) a ?? ['', '', '', '']];
    s['phase'] = 'review';
    bump(s);
  }

  @override
  int? auto(S s) => s['phase'] == 'write' ? (s['secs'] as int) * 1000 : 40000;

  @override
  int botDelay(S s, Random r) => s['phase'] == 'write' ? 9000 + r.nextInt(9000) : 300;

  @override
  void advance(S s, Random r) {
    if (s['phase'] == 'write') return _review(s);
    final row = [for (final m in marks(s)) m.fold<int>(0, (a, b) => a + b)];
    (s['hist'] as List).add(row);
    for (var i = 0; i < row.length; i++) {
      s['score'][i] += row[i];
    }
    if (s['round'] >= s['rounds']) {
      finish(s, placeByScore(s['score'] as List), 'মোট পয়েন্ট সবচেয়ে বেশি');
      bump(s);
    } else {
      _next(s, r);
    }
  }

  @override
  S view(S s, int seat) {
    if (s['phase'] != 'write') return s;
    final v = clone(s);
    v['ans'] = [for (var i = 0; i < (s['ans'] as List).length; i++) i == seat || s['ans'][i] == null ? s['ans'][i] : 'done'];
    return v;
  }

  @override
  dynamic bot(S v, int seat, Random r) {
    if (v['phase'] == 'review') return 'ok';
    return [for (final w in words(v['letter'] as String)) w.isEmpty || r.nextInt(100) < 22 ? '' : pick(w, r)];
  }
}
