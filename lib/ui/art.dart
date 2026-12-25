import 'package:material_ui/material_ui.dart';
import 'kit.dart';

/// SVG পাথের ছোট পার্সার (M L H V Q C Z ও ছোট হাতের)।
Path svg(String d) {
  final p = Path();
  var x = 0.0, y = 0.0, cmd = 'M';
  final tok = RegExp(r'[MLHVQCZmlhvqcz]|-?\d*\.?\d+').allMatches(d).map((m) => m[0]!).toList();
  var i = 0;
  double n() => double.parse(tok[i++]);
  while (i < tok.length) {
    if (RegExp('[A-Za-z]').hasMatch(tok[i])) cmd = tok[i++];
    final r = cmd == cmd.toLowerCase(), ox = r ? x : 0.0, oy = r ? y : 0.0;
    switch (cmd.toUpperCase()) {
      case 'M':
        x = ox + n();
        y = oy + n();
        p.moveTo(x, y);
        cmd = r ? 'l' : 'L';
      case 'L':
        x = ox + n();
        y = oy + n();
        p.lineTo(x, y);
      case 'H':
        x = ox + n();
        p.lineTo(x, y);
      case 'V':
        y = oy + n();
        p.lineTo(x, y);
      case 'Q':
        final a = ox + n(), b = oy + n();
        x = ox + n();
        y = oy + n();
        p.quadraticBezierTo(a, b, x, y);
      case 'C':
        final a = ox + n(), b = oy + n(), e = ox + n(), f = oy + n();
        x = ox + n();
        y = oy + n();
        p.cubicTo(a, b, e, f, x, y);
      case 'Z':
        p.close();
        cmd = 'M';
    }
  }
  return p;
}

const dark = Color(0xff1b1b28);

void _in(Canvas c, Rect r, double unit, void Function() f) {
  c.save();
  c.translate(r.left, r.top);
  c.scale(r.width / unit);
  f();
  c.restore();
}

/// চার চরিত্রের মুখ
void drawFace(Canvas c, String role, Rect r) => _in(c, r, 100, () {
      final coat = {'babu': const Color(0xffe0a526), 'police': blue, 'dakat': const Color(0xff8c1f1f), 'chor': grey}[role]!;
      c.drawPath(svg('M18 100q3-22 32-22 29 0 32 22z'), fill(coat));
      c.drawCircle(const Offset(50, 50), 28, fill(const Color(0xffc98f62)));
      void eyes(double y) {
        c.drawCircle(Offset(40, y), 3.2, fill(dark));
        c.drawCircle(Offset(60, y), 3.2, fill(dark));
      }

      switch (role) {
        case 'babu':
          c.drawPath(svg('M21 48q0-30 30-30 28 0 28 30-8-16-32-17-18 2-26 17z'), fill(dark));
          eyes(50);
          final g = pen(const Color(0xff7a5208), 2.5);
          c.drawCircle(const Offset(40, 50), 8.5, g);
          c.drawCircle(const Offset(60, 50), 8.5, g);
          c.drawPath(svg('M42 67q8 6 16 0'), pen(dark, 3));
        case 'police':
          eyes(50);
          c.drawPath(svg('M38 64q12-7 24 0-12 5-24 0z'), fill(dark));
          c.drawPath(svg('M17 27q33-24 66 0l-7 12H24z'), fill(blue));
          c.drawPath(svg('M22 38q28-7 56 0l-3 6q-25-6-50 0z'), fill(const Color(0xff10285f)));
          c.drawPath(svg('M50 19l3 6 6 .6-4.5 4 1.5 6.4-6-3.5-6 3.5 1.5-6.4-4.5-4 6-.6z'), fill(const Color(0xfff3c33c)));
        case 'dakat':
          c.drawPath(svg('M21 44q2-27 29-27 27 0 29 27-29-9-58 0z'), fill(red));
          c.drawPath(svg('M77 38l15-5-5 10 6 8-15-5z'), fill(red));
          c.drawPath(svg('M33 43l13 4M67 43l-13 4'), pen(dark, 3.5));
          eyes(52);
          c.drawPath(svg('M50 62q-9-5-15 1-5 4-9-1 2 12 13 10 8-1 11-6 3 5 11 6 11 2 13-10-4 5-9 1-6-6-15-1z'), fill(dark));
        default:
          c.drawPath(svg('M22 40q3-24 28-24 25 0 28 24z'), fill(grey));
          c.drawRect(const Rect.fromLTWH(20, 37, 60, 7), fill(const Color(0xff2e303d)));
          c.drawPath(svg('M22 45q28-5 56 0v11q-14 6-28-2-14 8-28 2z'), fill(dark));
          for (final x in [39.0, 61.0]) {
            c.drawCircle(Offset(x, 50), 4.5, fill(Colors.white));
            c.drawCircle(Offset(x + 2, 50), 2, fill(dark));
          }
          c.drawPath(svg('M42 68q9 5 16-3'), pen(dark, 3));
      }
    });

const _chess = [
  '',
  'M50 18c-9 0-14 6-14 13 0 5 2 9 6 11-7 3-10 7-10 10h9c0 12-4 18-13 24h44c-9-6-13-12-13-24h9c0-3-3-7-10-10 4-2 6-6 6-11 0-7-5-13-14-13z',
  'M34 76c0-14 14-20 15-32-6 5-10 8-17 10-5 1-10-4-8-9 4-8 8-13 13-21l1-10 8 6c17 1 27 14 27 32 0 10-3 16-4 24z',
  'M50 10c-3 0-5 2-5 5 0 2 1 3 2 4-10 7-15 15-15 24 0 6 3 10 8 13h20c5-3 8-7 8-13 0-9-5-17-15-24 1-1 2-2 2-4 0-3-2-5-5-5zM39 60h22l5 16H34z',
  'M28 16h10v7h8v-7h8v7h8v-7h10v17l-7 6v22l6 15H29l6-15V39l-7-6z',
  'M50 12l8 24 16-18-3 24 13-8-13 42H29L16 34l13 8-3-24 16 18z',
  'M46 6h8v7h7v7h-7v8c4 1 6 3 8 5 8-6 21-3 21 9 0 12-13 18-14 34H31C30 60 17 54 17 42c0-12 13-15 21-9 2-2 4-4 8-5v-8h-7v-7h7z',
];
final _chessP = [for (final s in _chess) svg(s)];

void drawChess(Canvas c, int p, Rect r) => _in(c, r, 100, () {
      final w = p > 0, body = w ? const Color(0xfffffdf6) : const Color(0xff23263b), edge = w ? const Color(0xff23263b) : const Color(0xffdfe3f2);
      final base = RRect.fromLTRBR(23, 78, 77, 90, const Radius.circular(4));
      for (final sh in [true, false]) {
        c.drawPath(_chessP[p.abs()], sh ? pen(edge, 5) : fill(body));
        c.drawRRect(base, sh ? pen(edge, 5) : fill(body));
      }
      if (p.abs() == 2) c.drawCircle(const Offset(41, 34), 3, fill(edge));
      if (p.abs() == 3) c.drawPath(svg('M50 28v18M42 36h16'), pen(edge, 3.5));
    });

final _suits = [
  svg('M50 8c8 18 36 30 36 52 0 18-20 24-31 12 1 10 4 15 11 20H34c7-5 10-10 11-20-11 12-31 6-31-12C14 38 42 26 50 8z'),
  svg('M50 90C30 70 10 54 10 34 10 12 40 8 50 30 60 8 90 12 90 34c0 20-20 36-40 56z'),
  svg('M50 6L82 50 50 94 18 50z'),
  svg('M50 8c22 0 26 24 14 34 18-6 28 6 26 18-3 16-26 18-35 6 1 12 4 20 11 26H34c7-6 10-14 11-26-9 12-32 10-35-6-2-12 8-24 26-18C24 32 28 8 50 8z'),
];
const suitNames = ['ইস্কাপন', 'হরতন', 'রুইতন', 'চিড়িতন'];
void drawSuit(Canvas c, int s, Rect r) => _in(c, r, 100, () => c.drawPath(_suits[s], fill(s == 1 || s == 2 ? red : const Color(0xff1b1b28))));

class Art extends StatelessWidget {
  const Art(this.f, {super.key, this.size = 40});
  final void Function(Canvas, Rect) f;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _A(f)));
}

class _A extends CustomPainter {
  _A(this.f);
  final void Function(Canvas, Rect) f;
  @override
  void paint(Canvas c, Size s) => f(c, Offset.zero & s);
  @override
  bool shouldRepaint(_A o) => true;
}

/// সূচিপত্রে প্রতিটা গেমের ছোট আঁকা
void drawIcon(Canvas c, String id, Rect r) => _in(c, r, 100, () {
      final p = pen(ink, 5);
      void dot(double x, double y, double rr, Color col) => c.drawCircle(Offset(x, y), rr, fill(col));
      switch (id) {
        case 'chor':
          drawFace(c, 'chor', const Rect.fromLTWH(4, 0, 92, 92));
        case 'ludo':
          for (final (i, q) in [const Offset(6, 54), const Offset(6, 6), const Offset(54, 6), const Offset(54, 54)].indexed) {
            c.drawRRect(RRect.fromRectAndRadius(q & const Size(40, 40), const Radius.circular(8)), fill(const [red, green, Color(0xffe0a21b), blue][i]));
            dot(q.dx + 20, q.dy + 20, 10, Colors.white);
          }
        case 'guti':
          c.drawPath(svg('M8 8H92V92H8ZM8 8L92 92M92 8L8 92M50 8V92M8 50H92'), pen(ink, 3));
          for (final q in const [[8, 8], [50, 8], [92, 8]]) {
            dot(q[0] + 0.0, q[1] + 0.0, 10, blue);
          }
          for (final q in const [[8, 92], [50, 50], [92, 92]]) {
            dot(q[0] + 0.0, q[1] + 0.0, 10, red);
          }
        case 'bagh':
          drawTiger(c, const Rect.fromLTWH(6, 6, 88, 88));
        case 'snakes':
          c.drawPath(svg('M24 92V12M46 92V12M24 28H46M24 48H46M24 68H46'), pen(const Color(0xff8a5a24), 6));
          c.drawPath(svg('M66 90q24-12 8-32-16-18 8-34'), pen(green, 9));
          dot(82, 22, 9, green);
        case 'naam':
          c.drawRRect(RRect.fromLTRBR(12, 8, 84, 92, const Radius.circular(5)), fill(Colors.white));
          c.drawRRect(RRect.fromLTRBR(12, 8, 84, 92, const Radius.circular(5)), pen(ink, 4));
          drawText(c, 'ক', const Offset(46, 38), hs(46, red));
          c.drawPath(svg('M24 68H70M24 80H56'), pen(line, 4));
        case 'tic':
          c.drawPath(svg('M36 8V92M64 8V92M8 36H92M8 64H92'), pen(ink, 4));
          c.drawPath(svg('M13 13L29 29M29 13L13 29M43 43L57 57M57 43L43 57'), pen(red, 6));
          c.drawCircle(const Offset(78, 22), 9, pen(blue, 6));
          c.drawCircle(const Offset(22, 78), 9, pen(blue, 6));
        case 'boxes':
          c.drawRect(const Rect.fromLTWH(14, 14, 36, 36), fill(const Color(0x55ba2b2b)));
          c.drawPath(svg('M14 14H50V50H14ZM50 50H86V86'), p);
          for (var i = 0; i < 9; i++) {
            dot(14 + 36.0 * (i % 3), 14 + 36.0 * (i ~/ 3), 6.5, ink);
          }
        case 'callbridge' || 'c29':
          void card(double a, int s) {
            c.save();
            c.translate(50, 88);
            c.rotate(a);
            final q = RRect.fromLTRBR(-24, -76, 24, -4, const Radius.circular(6));
            c.drawRRect(q, fill(Colors.white));
            c.drawRRect(q, pen(ink, 3.5));
            drawSuit(c, s, const Rect.fromLTWH(-15, -56, 30, 30));
            c.restore();
          }
          card(-.32, id == 'c29' ? 1 : 3);
          card(.28, id == 'c29' ? 3 : 0);
        case 'chess':
          drawChess(c, -2, const Rect.fromLTWH(0, 2, 98, 98));
        case 'carrom':
          c.drawRRect(RRect.fromLTRBR(6, 6, 94, 94, const Radius.circular(8)), fill(const Color(0xffe9c88f)));
          c.drawRRect(RRect.fromLTRBR(8, 8, 92, 92, const Radius.circular(8)), pen(const Color(0xff6d3d18), 8));
          for (final q in const [[20, 20], [80, 20], [20, 80], [80, 80]]) {
            dot(q[0] + 0.0, q[1] + 0.0, 8, dark);
          }
          dot(50, 50, 10, red);
          dot(66, 42, 9, Colors.white);
          dot(36, 60, 9, dark);
      }
    });

void drawTiger(Canvas c, Rect r) => _in(c, r, 100, () {
      const o = Color(0xffe58a1f);
      c.drawCircle(const Offset(22, 24), 14, fill(o));
      c.drawCircle(const Offset(78, 24), 14, fill(o));
      c.drawCircle(const Offset(50, 54), 40, fill(o));
      c.drawPath(svg('M50 15v14M38 17l3 12M62 17l-3 12M11 50h13M12 64h12M89 50H76M88 64H76'), pen(dark, 5));
      c.drawOval(const Rect.fromLTWH(31, 58, 38, 28), fill(const Color(0xfffdf1dd)));
      c.drawCircle(const Offset(35, 48), 5, fill(dark));
      c.drawCircle(const Offset(65, 48), 5, fill(dark));
      c.drawPath(svg('M43 60h14l-7 8z'), fill(dark));
      c.drawPath(svg('M50 68v6M41 76q9 5 18 0'), pen(dark, 3));
    });

void drawGoat(Canvas c, Rect r) => _in(c, r, 100, () {
      c.drawPath(svg('M34 26Q20 22 16 6M66 26Q80 22 84 6'), pen(const Color(0xff7d6a4c), 7));
      c.drawPath(svg('M28 34L6 44 28 50ZM72 34L94 44 72 50Z'), fill(const Color(0xffcfc6b4)));
      c.drawPath(svg('M50 20q26 0 24 28-2 26-24 40-22-14-24-40-2-28 24-28z'), fill(Colors.white));
      c.drawPath(svg('M50 20q26 0 24 28-2 26-24 40-22-14-24-40-2-28 24-28z'), pen(ink, 3.5));
      c.drawCircle(const Offset(39, 46), 4.5, fill(dark));
      c.drawCircle(const Offset(61, 46), 4.5, fill(dark));
      c.drawPath(svg('M44 68q6 5 12 0M50 88v9'), pen(dark, 3.5));
    });
