import 'package:material_ui/material_ui.dart';
import '../../engine/engine.dart';
import '../../session.dart';
import '../kit.dart';

abstract class BoardW extends StatefulWidget {
  const BoardW(this.x, {super.key});
  final Session x;
}

/// প্রতিটা নতুন অবস্থা এলে [a] ০ থেকে ১ পর্যন্ত চলে; সময়টা ইঞ্জিন ঠিক করে দেয়।
abstract class BoardS<T extends BoardW> extends State<T> with TickerProviderStateMixin {
  late final a = AnimationController(vsync: this, value: 1);
  int _n = -1;
  Session get x => widget.x;
  S get v => x.v!;
  int get ms => (v['anim'] ?? 0) as int;

  /// নতুন চালের শব্দ বা বাছাই বাতিল ইত্যাদি
  void onStep() {}

  @override
  void initState() {
    super.initState();
    _n = (v['n'] ?? 0) as int;
  }

  @override
  void didUpdateWidget(T old) {
    super.didUpdateWidget(old);
    final n = (v['n'] ?? 0) as int;
    if (n == _n) return;
    _n = n;
    onStep();
    if (ms > 0) {
      a.duration = Duration(milliseconds: ms);
      a.forward(from: 0);
    } else {
      a.value = 1;
    }
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  /// [from]-[to] মিলিসেকেন্ডের মধ্যে ০→১
  double seg(double from, double to) => to <= from ? 1 : ((a.value * ms - from) / (to - from)).clamp(0.0, 1.0);
}

typedef Draw = void Function(Canvas c, double w);

class _P extends CustomPainter {
  _P(this.d, Listenable? r) : super(repaint: r);
  final Draw d;
  @override
  void paint(Canvas c, Size s) => d(c, s.width);
  @override
  bool shouldRepaint(_P o) => true;
}

/// চৌকো (বা [ratio] = চওড়া/উঁচু) আঁকার জায়গা; onTap ০-১ মাপে আসে।
class Pad extends StatelessWidget {
  const Pad(this.draw, {super.key, this.onTap, this.repaint, this.ratio = 1, this.label = 'বোর্ড'});
  final Draw draw;
  final void Function(Offset)? onTap;
  final Listenable? repaint;
  final double ratio;
  final String label;
  @override
  Widget build(BuildContext context) => Center(
        child: AspectRatio(
          aspectRatio: ratio,
          child: LayoutBuilder(
            builder: (_, k) => Semantics(
              label: label,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: onTap == null ? null : (d) => onTap!(Offset(d.localPosition.dx / k.maxWidth, d.localPosition.dy / k.maxWidth)),
                child: CustomPaint(painter: _P(draw, repaint), size: Size.infinite),
              ),
            ),
          ),
        ),
      );
}

void disc(Canvas c, Offset o, double r, Color col, {bool glow = false}) {
  if (glow) c.drawCircle(o, r * 1.32, fill(const Color(0xfff0a81c)));
  c.drawCircle(o + Offset(0, r * .14), r, fill(const Color(0x55000000)));
  c.drawCircle(o, r, fill(col));
  c.drawCircle(o, r * .66, pen(Color.lerp(col, Colors.white, .45)!, r * .13));
}
