// প্রতিটা বোর্ডের ছবি: flutter test test/shots_test.dart --dart-define=SHOTS=<ফোল্ডার>
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khelaghor/engine/engine.dart';
import 'package:khelaghor/info.dart';
import 'package:khelaghor/main.dart';
import 'package:khelaghor/session.dart';
import 'package:khelaghor/ui/kit.dart';
import 'package:khelaghor/ui/play.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const out = String.fromEnvironment('SHOTS');
void main() {
  testWidgets('shots', skip: out == '', (t) async {
    SharedPreferences.setMockInitialValues({'snd': false});
    prefs = await SharedPreferences.getInstance();
    await t.runAsync(() async {
      for (final (fam, fs) in [('Atma', ['Atma-Medium', 'Atma-Bold']), ('Siliguri', ['HindSiliguri-Regular', 'HindSiliguri-SemiBold'])]) {
        final l = FontLoader(fam);
        for (final f in fs) {
          l.addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
        }
        await l.load();
      }
    });
    t.view.physicalSize = const Size(390, 760);
    t.view.devicePixelRatio = 1;
    final imgs = <ui.Image>[];
    const mid = {'ludo': 160, 'snakes': 14, 'guti': 14, 'bagh': 17, 'chess': 18, 'carrom': 7, 'callbridge': 24, 'c29': 30, 'naam': 8, 'chor': 5, 'tic': 5, 'boxes': 40};
    for (final i in infos) {
      final r = Random(4), n = i.game.counts.last > 4 ? 4 : i.game.counts.last;
      final x = LocalSession(i.game, n, defOptsOf(i), ['শৌমিক', 'রফিক', 'সুমি', 'টুটুল'].take(n).toList(), passMode: false, quick: true);
      final key = GlobalKey();
      await t.pumpWidget(RepaintBoundary(key: key, child: KhelaGhor(home: Play(x))));
      var s = 0;
      while (!x.over && (s < mid[i.id]! || !x.mine) && s < 1500) {
        s++;
        if (x.mine) await x.send(i.game.bot(clone(x.v!), x.me, r));
        await t.pump(const Duration(milliseconds: 11));
      }
      final n0 = x.v!['n'];
      for (var k = 0; k < 12; k++) {
        await t.pump(const Duration(milliseconds: 900));
      }
      if (n0 != x.v!['n']) print('${i.id} moved on');
      await t.runAsync(() async => imgs.add(await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage()));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    }
    await t.runAsync(() async {
      for (var p = 0; p < 3; p++) {
        final rec = ui.PictureRecorder(), c = Canvas(rec);
        for (var k = 0; k < 4; k++) {
          c.drawImage(imgs[p * 4 + k], Offset(k * 396.0, 0), Paint());
        }
        final im = await rec.endRecording().toImage(396 * 4, 760);
        File('$out/shot$p.png').writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      }
    });
  });
}

S defOptsOf(Info i) => {for (final o in i.opts) o.key: o.def};
