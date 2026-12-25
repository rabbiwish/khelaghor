// অ্যাপ আইকন আঁকে: flutter test test/icons_test.dart --dart-define=ICONS=1
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khelaghor/ui/boards/race.dart';
import 'package:khelaghor/ui/kit.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('icons', skip: const String.fromEnvironment('ICONS') != '1', (t) async {
    await t.runAsync(() async {
      final f = FontLoader('Atma')..addFont(Future.value(ByteData.sublistView(File('assets/fonts/Atma-Bold.ttf').readAsBytesSync())));
      await f.load();
      Future<void> save(String path, int px, {double inset = 0, bool bg = true}) async {
        final rec = ui.PictureRecorder(), c = Canvas(rec);
        c.scale(px / 100);
        if (bg) c.drawRect(const Rect.fromLTWH(0, 0, 100, 100), fill(desk));
        c.translate(50, 50);
        c.scale(1 - inset);
        c.rotate(-.07);
        const r = Rect.fromLTRB(-34, -37, 34, 37);
        c.drawRRect(RRect.fromRectAndRadius(r.shift(const Offset(2, 3)), const Radius.circular(4)), fill(const Color(0x55000000)));
        c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), fill(paper));
        for (var y = -26.0; y < 34; y += 10) {
          c.drawLine(Offset(-34, y), Offset(34, y), pen(rule, 1.2)..strokeCap = StrokeCap.butt);
        }
        c.drawLine(const Offset(-25, -37), const Offset(-25, 37), pen(marginRed, 1.5)..strokeCap = StrokeCap.butt);
        drawText(c, 'খেলা', const Offset(4, -13), hs(28, red));
        c.translate(15, 20);
        c.rotate(.3);
        drawDice(c, const Rect.fromLTWH(-12, -12, 24, 24), 5, ink);
        final img = await rec.endRecording().toImage(px, px);
        File(path)
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      }

      await save('web/icons/Icon-192.png', 192);
      await save('web/icons/Icon-512.png', 512);
      await save('web/icons/Icon-maskable-192.png', 192, inset: .16);
      await save('web/icons/Icon-maskable-512.png', 512, inset: .16);
      await save('web/icons/apple-touch-icon.png', 180);
      await save('web/favicon.png', 64);
      const res = 'android/app/src/main/res';
      for (final (d, k) in [('mdpi', 1.0), ('hdpi', 1.5), ('xhdpi', 2.0), ('xxhdpi', 3.0), ('xxxhdpi', 4.0)]) {
        await save('$res/mipmap-$d/ic_launcher.png', (48 * k).round());
        await save('$res/mipmap-$d/ic_fg.png', (108 * k).round(), inset: .36, bg: false);
      }
    });
  });
}
