import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../state/app_state.dart';

/// رنگ خطوط دنده‌ها در نمودار
const List<Color> gearColors = [
  Color(0xFF2563EB), Color(0xFF16A34A), Color(0xFFDC2626), Color(0xFFD97706),
  Color(0xFF7C3AED), Color(0xFF0891B2), Color(0xFFDB2777), Color(0xFF65A30D),
];

class ChartLine {
  final double slope;
  final double vmax;
  final Color color;
  const ChartLine({required this.slope, required this.vmax, required this.color});
}

class ChartPoint {
  final double x;
  final double y;
  final String label;
  final Color color;
  const ChartPoint({required this.x, required this.y, required this.label, required this.color});
}

class ChartDrop {
  final double x;
  final double yTop;
  final double yBottom;
  final String label;
  const ChartDrop({required this.x, required this.yTop, required this.yBottom, required this.label});
}

class ChartSpec {
  final List<ChartLine> lines;
  final List<ChartPoint> points;
  final List<ChartDrop> drops;
  final double maxSpeed;
  final double maxRpm;
  const ChartSpec({
    required this.lines,
    required this.points,
    required this.drops,
    required this.maxSpeed,
    required this.maxRpm,
  });
}

/// نقاش نمودار دور موتور / سرعت (معادل RpmSpeedChart پایتون)
class GearChartPainter extends CustomPainter {
  GearChartPainter({
    required this.spec,
    required this.dark,
    required this.xLabel,
    required this.yLabel,
    required this.rtl,
  });

  final ChartSpec spec;
  final bool dark;
  final String xLabel;
  final String yLabel;
  final bool rtl;

  double _niceStep(double x) {
    if (x <= 0) return 1;
    final exp = math.log(x) / math.ln10;
    final e = exp.floor();
    final f = x / math.pow(10, e);
    double nf;
    if (f <= 1) {
      nf = 1;
    } else if (f <= 2) {
      nf = 2;
    } else if (f <= 5) {
      nf = 5;
    } else {
      nf = 10;
    }
    return (nf * math.pow(10, e)).toDouble();
  }

  TextPainter _tp(String s, Color color, double size, bool bold, TextDirection dir) =>
      TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
            color: color,
            fontSize: size,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        textDirection: dir,
      )..layout();

  void _centerText(Canvas c, String s, Offset center, Color color, TextDirection dir,
      {double size = 11, bool bold = false}) {
    final tp = _tp(s, color, size, bold, dir);
    tp.paint(c, Offset(center.dx - tp.width / 2, center.dy));
  }

  void _rightText(Canvas c, String s, Offset pos, Color color) {
    final tp = _tp(s, color, 10, false, TextDirection.ltr);
    tp.paint(c, Offset(pos.dx - tp.width, pos.dy));
  }

  void _labelWithBg(Canvas c, String s, Offset pos, Color color, bool dark,
      TextDirection dir, double canvasW) {
    final tp = _tp(s, color, 11, true, dir);
    double dx = pos.dx;
    if (dx + tp.width + 8 > canvasW - 4) dx = pos.dx - tp.width - 16;
    final bg = Paint()
      ..color = dark ? const Color(0xCC0F172A) : const Color(0xCCFFFFFF);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(dx - 4, pos.dy - 3, tp.width + 8, tp.height + 6),
        const Radius.circular(4),
      ),
      bg,
    );
    tp.paint(c, Offset(dx, pos.dy));
  }

  void _dashLine(Canvas c, Offset a, Offset b, Color color) {
    final paint = Paint()..color = color..strokeWidth = 2;
    final delta = b - a;
    final len = delta.distance;
    if (len <= 0) return;
    final dir = delta / len;
    double drawn = 0;
    const dash = 6.0;
    const gap = 4.0;
    while (drawn < len) {
      final end = math.min(drawn + dash, len);
      c.drawLine(a + dir * drawn, a + dir * end, paint);
      drawn = end + gap;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const double ml = 58, mr = 16, mt = 16, mb = 44;
    final pw = w - ml - mr;
    final ph = h - mt - mb;
    if (pw <= 20 || ph <= 20) return;

    final maxSpeed = math.max(spec.maxSpeed, 1.0);
    final maxRpm = math.max(spec.maxRpm, 1.0);
    double X(double s) => ml + (s / maxSpeed) * pw;
    double Y(double r) => mt + ph - (r / maxRpm) * ph;

    final fg = dark ? const Color(0xFFE2E8F0) : const Color(0xFF0F172A);
    final grid = dark ? const Color(0xFF334155) : const Color(0xFFE5E7EB);
    final axis = dark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final dir = rtl ? TextDirection.rtl : TextDirection.ltr;

    final xstep = _niceStep(maxSpeed / 6);
    final ystep = _niceStep(maxRpm / 6);

    for (double s = 0; s <= maxSpeed + 0.001; s += xstep) {
      final x = X(s);
      canvas.drawLine(Offset(x, mt), Offset(x, mt + ph), Paint()..color = grid..strokeWidth = 1);
      _centerText(canvas, s.toStringAsFixed(0), Offset(x, mt + ph + 6), axis, dir);
    }
    for (double r = 0; r <= maxRpm + 0.001; r += ystep) {
      final y = Y(r);
      canvas.drawLine(Offset(ml, y), Offset(ml + pw, y), Paint()..color = grid..strokeWidth = 1);
      _rightText(canvas, r.toStringAsFixed(0), Offset(ml - 8, y - 7), axis);
    }

    final axisPaint = Paint()..color = axis..strokeWidth = 2;
    canvas.drawLine(Offset(ml, mt), Offset(ml, mt + ph), axisPaint);
    canvas.drawLine(Offset(ml, mt + ph), Offset(ml + pw, mt + ph), axisPaint);

    _centerText(canvas, xLabel, Offset(ml + pw / 2, h - 18), fg, dir, size: 12, bold: true);
    canvas.save();
    canvas.translate(16, mt + ph);
    canvas.rotate(-math.pi / 2);
    _centerText(canvas, yLabel, Offset(ph / 2, 0), fg, dir, size: 12, bold: true);
    canvas.restore();

    for (final l in spec.lines) {
      final vmax = l.vmax > 0 ? l.vmax : maxSpeed;
      canvas.drawLine(
        Offset(X(0), Y(0)),
        Offset(X(vmax), Y(l.slope * vmax)),
        Paint()..color = l.color..strokeWidth = 2.5,
      );
    }

    for (final d in spec.drops) {
      final x = X(d.x);
      _dashLine(canvas, Offset(x, Y(d.yTop)), Offset(x, Y(d.yBottom)), const Color(0xFFEF4444));
      _labelWithBg(canvas, d.label, Offset(x + 6, (Y(d.yTop) + Y(d.yBottom)) / 2 - 8),
          const Color(0xFFEF4444), dark, dir, w);
    }

    for (int i = 0; i < spec.points.length; i++) {
      final p = spec.points[i];
      final x = X(p.x);
      final y = Y(p.y);
      canvas.drawCircle(Offset(x, y), 5, Paint()..color = p.color);
      final dy = (i % 2 == 0) ? y - 26 : y + 10;
      _labelWithBg(canvas, p.label, Offset(x + 8, dy), p.color, dark, dir, w);
    }
  }

  @override
  bool shouldRepaint(covariant GearChartPainter oldDelegate) => true;
}

/// صفحه تمام‌صفحه نمودار با امکان ذخیره/اشتراک تصویر
class ChartPage extends StatelessWidget {
  const ChartPage({super.key, required this.spec});

  final ChartSpec spec;

  Future<void> _shareChart(BuildContext context) async {
    final state = context.read<AppState>();
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const Size sz = Size(1600, 1000);
      canvas.drawRect(
        Offset.zero & sz,
        Paint()..color = state.isDark ? const Color(0xFF0F172A) : Colors.white,
      );
      GearChartPainter(
        spec: spec,
        dark: state.isDark,
        xLabel: state.t('speed_axis'),
        yLabel: state.t('rpm_axis'),
        rtl: state.isFa,
      ).paint(canvas, sz);
      final picture = recorder.endRecording();
      final image = await picture.toImage(1600, 1000);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/gearbox_chart.png');
      await file.writeAsBytes(bytes.buffer.asUint8List());
      await Share.shareXFiles([XFile(file.path)], text: state.t('chart_title'));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(state.t('share_error'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: Text(state.t('chart_title')),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: state.t('share_chart'),
            icon: const Icon(Icons.share),
            onPressed: () => _shareChart(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(8),
        // با دو انگشت می‌توانی زوم کنی و جزئیات را ببینی
        child: InteractiveViewer(
          maxScale: 4,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: GearChartPainter(
                spec: spec,
                dark: state.isDark,
                xLabel: state.t('speed_axis'),
                yLabel: state.t('rpm_axis'),
                rtl: state.isFa,
              ),
              size: Size.infinite,
            ),
          ),
        ),
      ),  
    );
  }
}