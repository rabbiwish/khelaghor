import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../info.dart';
import '../session.dart';
import 'art.dart';
import 'kit.dart';
import 'play.dart';
import 'setup.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _Home();
}

class _Home extends State<Home> {
  final name = TextEditingController(text: prefs.getString('name') ?? '');
  final code = TextEditingController(text: kIsWeb ? Uri.base.queryParameters['room'] ?? '' : '');
  final nameF = FocusNode();
  String err = '';
  bool wait = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => resume());
  }

  /// আগের রুমে থাকা অবস্থায় পাতা বন্ধ হলে সেখানেই ফেরত
  Future<void> resume() async {
    final t = prefs.getString('tok');
    if (t == null) return;
    try {
      final r = await Api.rpc('kg_poll', {'p_token': t, 'p_ver': -1});
      if (!mounted || (code.text.isNotEmpty && r['code'] != code.text)) return;
      openRoom(OnlineSession(t));
    } on NetError catch (e) {
      if (e.gone) prefs.remove('tok');
    }
  }

  Future<void> openRoom(OnlineSession s) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.push(context, MaterialPageRoute(builder: (_) => Play(s)));
    if (mounted) setState(code.clear);
  }

  Future<void> join() async {
    final c = code.text.replaceAllMapped(RegExp('[০-৯]'), (m) => '${m[0]!.codeUnitAt(0) - 0x9e6}').trim();
    if (name.text.trim().isEmpty) {
      nameF.requestFocus();
      return setState(() => err = 'আগে নিজের নামটা লিখুন।');
    }
    if (!RegExp(r'^\d{6}$').hasMatch(c)) return setState(() => err = 'রুম কোড ৬ সংখ্যার হয়।');
    setState(() {
      err = '';
      wait = true;
    });
    try {
      final s = await OnlineSession.join(c, name.text.trim());
      if (mounted) openRoom(s);
    } on NetError catch (e) {
      err = e.text;
    }
    if (mounted) setState(() => wait = false);
  }

  Widget row(int i) {
    final g = infos[i], n = g.game.counts;
    return InkWell(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus(); // ফিরে এলে যেন কিবোর্ড না খোলে
        Navigator.push(context, MaterialPageRoute(builder: (_) => Setup(g)));
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(children: [
          Art((c, r) => drawIcon(c, g.id, r), size: 44),
          const SizedBox(width: 13),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(g.name, style: hs(21).copyWith(height: 1.25)),
              Text(g.line, style: const TextStyle(color: inkSoft, fontSize: 14.5, height: 1.3)),
            ]),
          ),
          Text(n.length == 1 ? '${bn(n.first)} জন' : '${bn(n.first)}-${bn(n.last)} জন', style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget head1() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('খেলাঘর', style: hs(50).copyWith(height: 1.15)),
        const Text('এক খাতায় বারোটা খেলা। কম্পিউটারের সঙ্গে, এক ফোনে, বা যার যার ফোনে।'),
        const SizedBox(height: 14),
        TextField(
          controller: name, focusNode: nameF, maxLength: 16, decoration: field('তোমার নাম'),
          onChanged: (t) => prefs.setString('name', t.trim()),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: TextField(
              controller: code, maxLength: 6, keyboardType: TextInputType.number, decoration: field('বন্ধুর রুম কোড'),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9০-৯]'))], onSubmitted: (_) => join(),
            ),
          ),
          const SizedBox(width: 8),
          Go(wait ? 'খুঁজছি…' : 'রুমে ঢোকো', wait ? null : join, size: 18, color: ink),
        ]),
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(err, style: const TextStyle(color: red, fontWeight: FontWeight.w600))),
        const SizedBox(height: 18),
      ]);

  Widget phone() {
    if (!kIsWeb) return const SizedBox();
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('ফোনে রেখে দাও', style: hs(22)),
        if (!ios) ...[
          const Text('অ্যান্ড্রয়েডে অ্যাপটা নামিয়ে ইনস্টল করো।'),
          const SizedBox(height: 8),
          Chip2('অ্যান্ড্রয়েড অ্যাপ নামাও', () => launchUrl(Uri.base.resolve('/khelaghor.apk')), icon: Icons.android),
          const SizedBox(height: 8),
        ],
        const Text('আইফোনে Safari-তে এই পাতা খুলে নিচের Share বোতাম চেপে "Add to Home Screen" বেছে নাও।'),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final all = [for (var i = 0; i < infos.length; i++) row(i)];
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 1080 : 620),
              child: wide
                  ? IntrinsicHeight(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Expanded(child: Sheet(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [head1(), ...all.take(5)]))),
                        Expanded(child: Sheet(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [...all.skip(5), phone()]))),
                      ]),
                    )
                  : Sheet(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [head1(), ...all, phone()])),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    name.dispose();
    code.dispose();
    nameF.dispose();
    super.dispose();
  }
}
