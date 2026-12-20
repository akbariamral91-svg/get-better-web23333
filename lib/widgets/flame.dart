import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// شعلهٔ زندهٔ استریک؛ کاملاً با Path رسم می‌شود (بدون تصویر/پکیج) و بسیار سبک است.
/// اگر [lit] نباشد، به‌صورت اخگر خاموش و بدون انیمیشن نمایش داده می‌شود.
class FlameView extends StatefulWidget {
  const FlameView({super.key, this.size = 96, this.lit = true, this.tier = 0});
  final double size;
  final bool lit;
  final int tier; // 0..2

  @override
  State<FlameView> createState() => _FlameViewState();
}

class _FlameViewState extends State<FlameView> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void initState() {
    super.initState();
    if (widget.lit) _c.repeat();
  }

  @override
  void didUpdateWidget(FlameView old) {
    super.didUpdateWidget(old);
    if (widget.lit && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.lit && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _FlamePainter(_c, widget.lit, widget.tier.clamp(0, 2)),
        ),
      ),
    );
  }
}

class _FlamePainter extends CustomPainter {
  _FlamePainter(this.t, this.lit, this.tier) : super(repaint: t);
  final Animation<double> t;
  final bool lit;
  final int tier;

  static const double _tau = math.pi * 2;

  /// نیم‌رخ عرض شعله: ته گرد، شکم پهن در حدود ۳۷٪ ارتفاع و سپس باریک‌شدن نرم
  /// تا نوک؛ همان شکل قطره‌ای واقعی یک شعله.
  static double _profile(double u) =>
      math.pow(math.max(0.0, math.sin(math.pi * math.pow(u, 0.62))), 0.80).toDouble();

  /// بدنهٔ انعطاف‌پذیر: هرچه بالاتر، تکان‌خوردنِ بیشتر (مثل شعلهٔ واقعی).
  Path _body(
    Offset base,
    double width,
    double height, {
    required double v,
    double phase = 0,
    double amp = 0.10,
    double lean = 0,
  }) {
    const n = 60;
    final left = <Offset>[];
    final right = <Offset>[];
    for (var i = 0; i <= n; i++) {
      final u = i / n;
      final wob = amp * width *
          math.pow(u, 1.6) *
          (math.sin(_tau * v + u * 2.6 + phase) * 0.62 +
              math.sin(_tau * 2 * v + u * 4.2 + phase * 1.7) * 0.38);
      final cx = base.dx + wob + lean * width * math.pow(u, 2.4) * 2.2;
      final y = base.dy - u * height;
      final hw = width / 2 * _profile(u);
      left.add(Offset(cx - hw, y));
      right.add(Offset(cx + hw, y));
    }
    final path = Path()..moveTo(left.first.dx, left.first.dy);
    // منحنی نرم از میان نقطه‌ها (میانگین دو نقطهٔ پیاپی)
    for (var i = 1; i < left.length; i++) {
      final m = (left[i - 1] + left[i]) / 2;
      path.quadraticBezierTo(left[i - 1].dx, left[i - 1].dy, m.dx, m.dy);
    }
    path.lineTo(left.last.dx, left.last.dy);
    for (var i = right.length - 2; i >= 0; i--) {
      final m = (right[i + 1] + right[i]) / 2;
      path.quadraticBezierTo(right[i + 1].dx, right[i + 1].dy, m.dx, m.dy);
    }
    path.lineTo(right.first.dx, right.first.dy);
    path.close();
    return path;
  }

  Paint _grad(Rect box, List<Color> colors, {List<double>? stops}) => Paint()
    ..isAntiAlias = true
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
      stops: stops,
    ).createShader(box);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final v = t.value;
    final col = FlameColors.tiers[tier];

    final baseY = h * 0.96;
    final baseX = w / 2;
    final bodyW = w * 0.58;
    final bodyH = h * 0.90;

    if (!lit) {
      // اخگر خاموش: همان شکل، بدون انیمیشن، در خاکستری-لوندر ملایم
      final box = Rect.fromLTWH(baseX - bodyW / 2, baseY - bodyH, bodyW, bodyH);
      final p = _body(Offset(baseX, baseY), bodyW, bodyH, v: 0, amp: 0, lean: 0.08);
      canvas.drawPath(p, _grad(box, const [Color(0xFFDDE0F2), Color(0xFFC3C9E4)]));
      canvas.drawPath(
        p,
        Paint()
          ..isAntiAlias = true
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.02
          ..color = const Color(0x2E2A2F66),
      );
      final ib = Rect.fromLTWH(baseX - bodyW * 0.2, baseY - bodyH * 0.46, bodyW * 0.4, bodyH * 0.46);
      canvas.drawPath(
        _body(Offset(baseX, baseY - h * 0.01), bodyW * 0.42, bodyH * 0.46, v: 0, amp: 0, lean: 0.08),
        _grad(ib, const [Color(0xFFEFF1FB), Color(0xFFE0E4F4)]),
      );
      return;
    }

    final pulse = 0.5 + 0.5 * math.sin(_tau * 2 * v);
    final flick = 1 + 0.035 * math.sin(_tau * 3 * v) + 0.02 * math.sin(_tau * 5 * v + 1);

    // درخشش نرم پشت شعله (ملایم تا روی پس‌زمینهٔ روشن لکه نشود)
    final glowC = Offset(w / 2, h * 0.64);
    canvas.drawCircle(
      glowC,
      w * (0.54 + 0.03 * pulse),
      Paint()
        ..shader = RadialGradient(colors: [
          col[4].withOpacity(0.26 + 0.07 * pulse),
          col[4].withOpacity(0),
        ]).createShader(Rect.fromCircle(center: glowC, radius: w * 0.6)),
    );

    // دو زبانهٔ کوچک کنار شعله (طبیعی‌تر و پرجان‌تر)
    final tongueBox = Rect.fromLTWH(0, h * 0.40, w, h * 0.60);
    final tonguePaint = _grad(tongueBox, [col[1].withOpacity(0.92), col[0].withOpacity(0.92)]);
    canvas.drawPath(
      _body(Offset(baseX - w * 0.20, baseY - h * 0.01), w * 0.20, h * 0.40 * flick,
          v: v, phase: 1.7, amp: 0.18, lean: -0.10),
      tonguePaint,
    );
    canvas.drawPath(
      _body(Offset(baseX + w * 0.21, baseY - h * 0.01), w * 0.18, h * 0.32 * flick,
          v: v, phase: 3.4, amp: 0.18, lean: 0.12),
      tonguePaint,
    );

    // بدنهٔ اصلی: نوک قرمز-نارنجی → ته نارنجی روشن
    final mainBox = Rect.fromLTWH(baseX - bodyW / 2, baseY - bodyH, bodyW, bodyH);
    canvas.drawPath(
      _body(Offset(baseX, baseY), bodyW, bodyH * flick, v: v, amp: 0.12, lean: 0.10),
      _grad(mainBox, [col[1], col[0]], stops: const [0.0, 0.75]),
    );

    // شعلهٔ درونی (زرد)
    final inW = bodyW * 0.62, inH = bodyH * 0.66 * flick;
    final inBox = Rect.fromLTWH(baseX - inW / 2, baseY - inH, inW, inH);
    canvas.drawPath(
      _body(Offset(baseX, baseY - h * 0.012), inW, inH, v: v, phase: 0.8, amp: 0.10, lean: 0.08),
      _grad(inBox, [Color.lerp(col[0], col[2], 0.65)!, col[2]]),
    );

    // هستهٔ داغ (روشن)
    final coW = bodyW * 0.32, coH = bodyH * 0.38 * (1 + 0.05 * math.sin(_tau * 4 * v + 1));
    final coBox = Rect.fromLTWH(baseX - coW / 2, baseY - coH, coW, coH);
    canvas.drawPath(
      _body(Offset(baseX, baseY - h * 0.024), coW, coH, v: v, phase: 1.6, amp: 0.06, lean: 0.04),
      _grad(coBox, [col[2], col[3]]),
    );

    // جرقه‌های ریز بالارونده (فقط در اندازه‌های بزرگ‌تر)
    if (w >= 40) {
      final sp = Paint()..isAntiAlias = true;
      for (var i = 0; i < 5; i++) {
        final ph = (v + i * 0.2) % 1.0;
        final y = h * (0.60 - ph * 0.58);
        final x = w * (0.5 + math.sin(i * 2.3 + ph * 5) * 0.15 * (0.4 + ph));
        final r = (1 - ph) * w * 0.020 + 0.5;
        sp.color = col[0].withOpacity((1 - ph).clamp(0.0, 1.0) * 0.85);
        canvas.drawCircle(Offset(x, y), r, sp);
      }
    }
  }

  @override
  bool shouldRepaint(_FlamePainter old) => old.lit != lit || old.tier != tier;
}
