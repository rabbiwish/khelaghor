import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:khelaghor/engine/engine.dart';
import 'package:khelaghor/info.dart';
import 'package:khelaghor/main.dart';
import 'package:khelaghor/session.dart';
import 'package:khelaghor/ui/home.dart';
import 'package:khelaghor/ui/kit.dart';
import 'package:khelaghor/ui/play.dart';
import 'package:khelaghor/ui/setup.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// প্রতিটা গেম আসল পর্দায় শেষ পর্যন্ত খেলা হয়; পর্দায় কিছু উপচে পড়লে বা ভাঙলে পরীক্ষা ফেল।
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'snd': false, 'name': 'লম্বা নামের খেলোয়াড়'});
    prefs = await SharedPreferences.getInstance();
  });
  const sizes = [Size(360, 640), Size(320, 568), Size(1280, 720)];
  for (final sz in sizes) {
    testWidgets('home and setup fit $sz', (t) async {
      t.view.physicalSize = sz;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const KhelaGhor(home: Home()));
      expect(find.text('ক্যারম'), findsOneWidget);
      for (final i in infos) {
        await t.pumpWidget(KhelaGhor(key: UniqueKey(), home: Setup(i)));
        for (final m in ['বন্ধুরা, এক ফোনে', 'অনলাইনে, যার যার ফোনে']) {
          if (find.text(m).evaluate().isEmpty) continue;
          await t.tap(find.text(m));
          await t.pump();
        }
      }
    });
    for (final i in infos) {
      for (final pass in [false, if (i.pass) true]) {
        testWidgets('${i.id} ${pass ? 'pass' : 'solo'} $sz', (t) async {
          t.view.physicalSize = sz;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          final r = Random(5), n = i.game.counts.last;
          final x = LocalSession(i.game, n, defOpts(i), [for (var k = 0; k < n; k++) 'লম্বা নামের খেলোয়াড় $k'], passMode: pass, quick: true);
          await t.pumpWidget(KhelaGhor(home: Play(x)));
          var steps = 0;
          while (!x.over && steps++ < (sz == sizes.first ? 700 : 60)) {
            if (x.mine) await x.send(i.game.bot(clone(x.v!), x.me, r));
            expect(x.error, null);
            await t.pump(const Duration(milliseconds: 11));
            if (steps % 9 == 0) await t.pump(const Duration(milliseconds: 400));
          }
          if (sz == sizes.first) {
            if (!['ludo', 'c29', 'chess', 'guti'].contains(i.id)) expect(x.over, true);
            if (x.over) {
              await t.pump(const Duration(seconds: 12));
              await t.pump(const Duration(seconds: 1));
              expect(find.text('আবার খেলি'), findsOneWidget);
              await t.ensureVisible(find.text('আবার খেলি'));
              await t.pump();
              await t.tap(find.text('আবার খেলি'));
              await t.pump(const Duration(milliseconds: 50));
              expect(x.over, false);
            }
          }
          await t.pump(const Duration(seconds: 12));
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 12));
        });
      }
    }
  }
}
