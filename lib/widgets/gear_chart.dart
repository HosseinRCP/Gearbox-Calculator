import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/chart_strings.dart';
import '../services/chart_export.dart';
import '../state/app_state.dart';

/// پالت خطوط دنده‌ها — هشت رنگ با اختلاف روشنایی و فام
const List<Color> gearColors = [
  Color(0xFF2563EB),
  Color(0xFF16A34A),
  Color(0xFFE11D48),
  Color(0xFFF59E0B),
  Color(0xFF8B5CF6),
  Color(0xFF06B6D4),
  Color(0xFFDB2777),
  Color(0xFF84CC16),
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
  const ChartPoint({
    required this.x,
    required this.y,
    required this.label,
    required this.color,
  });
}

class ChartDrop {
  final double x;
  final double yTop;
  final double yBottom;
  final String label;
  const ChartDrop({
    required this.x,
    required this.yTop,
    required this.yBottom,
    required this.label,
  });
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

class _Chip {
  _Chip(this.rect, this.text, this.color, this.anchor, this.leader);
  final Rect rect;
  final String text;
  final Color color;
  final Offset anchor;
  final bool leader;
}

/// نقاش نمودار؛ همه اندازه‌ها با ابعاد بوم مقیاس می‌شوند تا در خروجی
/// بزرگ، اعداد ریز نشوند و برچسب‌ها هرگز روی هم نیفتند.
class GearChartPainter extends CustomPainter {
  GearChartPainter({
    required this.spec,
    required this.dark,
    required this.xLabel,
    required this.yLabel,
    required this.rtl,
    this.fontScale = 1.0,
    this.showLabels = true,
    this.showDrops = true,
    this.showGrid = true,
  });

  final ChartSpec spec;
  final bool dark;
  final String xLabel;
  final String yLabel;
  final bool rtl;
  final double fontScale;
  final bool showLabels;
  final bool showDrops;
  final bool showGrid;

  Color get background =>
      dark ? const Color(0xFF0B1220) : const Color(0xFFF6F8FC);
  Color get _plotBg => dark ? const Color(0xFF111C2E) : Colors.white;
  Color get _grid => dark ? const Color(0xFF22334A) : const Color(0xFFE3E9F2);
  Color get _axis => dark ? const Color(0xFF93A4BD) : const Color(0xFF64748B);
  Color get _fg => dark ? const Color(0xFFE6EDF7) : const Color(0xFF0F172A);
  Color get _chipBg =>
      dark ? const Color(0xF20E1A2B) : const Color(0xF5FFFFFF);



  static double _niceStep(double x) {
    if (x <= 0) return 1;
    final e = (math.log(x) / math.ln10).floor();
    final base = math.pow(10, e).toDouble();
    final f = x / base;
    final nf = f <= 1 ? 1.0 : (f <= 2 ? 2.0 : (f <= 5 ? 5.0 : 10.0));
    return nf * base;
  }

  static double _nextNice(double v) {
    if (v <= 0) return 1;
    final e = (math.log(v) / math.ln10).floor();
    final base = math.pow(10, e).toDouble();
    final f = v / base;
    final nf = f < 1.999 ? 2.0 : (f < 4.999 ? 5.0 : 10.0);
    return nf * base;
  }

  TextPainter _tp(String s, double px, Color color,
      {bool bold = false, TextDirection dir = TextDirection.ltr}) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: color,
          fontSize: px,
          height: 1.15,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      textDirection: dir,
      maxLines: 1,
    )..layout();
    return tp;
  }

  double _overlap(Rect a, Rect b) {
    final w = math.min(a.right, b.right) - math.max(a.left, b.left);
    final h = math.min(a.bottom, b.bottom) - math.max(a.top, b.top);
    if (w <= 0 || h <= 0) return 0;
    return w * h;
  }

  Rect _clamp(Rect r, Rect bounds) {
    double dx = 0, dy = 0;
    if (r.left < bounds.left) dx = bounds.left - r.left;
    if (r.right + dx > bounds.right) dx = bounds.right - r.width;
    if (r.top < bounds.top) dy = bounds.top - r.top;
    if (r.bottom + dy > bounds.bottom) dy = bounds.bottom - r.height;
    return r.shift(Offset(dx, dy));
  }

  /// جای‌گذاری بدون تداخل: چند موقعیت کاندید امتیازدهی می‌شوند
  _Chip _place(
    String text,
    Offset anchor,
    Color color,
    double px,
    Rect bounds,
    List<Rect> taken,
    TextDirection dir,
  ) {
    final tp = _tp(text, px, color, bold: true, dir: dir);
    final pad = px * 0.34;
    final w = tp.width + pad * 2;
    final h = tp.height + pad * 1.4;

    final dxs = <double>[
      px * 0.9,
      -w - px * 0.9,
      -w / 2,
      px * 2.0,
      -w - px * 2.0,
    ];
    final dys = <double>[
      -h - px * 0.7,
      px * 0.7,
      -h * 1.9 - px * 0.7,
      h * 0.9 + px * 0.7,
      -h * 2.8 - px * 0.7,
      h * 1.8 + px * 0.7,
    ];

    Rect best = Rect.fromLTWH(anchor.dx + px, anchor.dy - h, w, h);
    double bestScore = double.infinity;
    for (final dx in dxs) {
      for (final dy in dys) {
        var r = _clamp(
          Rect.fromLTWH(anchor.dx + dx, anchor.dy + dy, w, h),
          bounds,
        );
        double ov = 0;
        for (final t in taken) {
          ov += _overlap(r, t);
        }
        final score = ov * 5000 + (r.center - anchor).distance;
        if (score < bestScore) {
          bestScore = score;
          best = r;
        }
      }
    }

    // اگر هنوز تداخل دارد، پله‌پله جابه‌جا کن
    double ov = 0;
    for (final t in taken) {
      ov += _overlap(best, t);
    }
    int guard = 0;
    while (ov > 0 && guard < 24) {
      final up = _clamp(best.shift(Offset(0, -h * 0.85)), bounds);
      final down = _clamp(best.shift(Offset(0, h * 0.85)), bounds);
      double ovUp = 0, ovDown = 0;
      for (final t in taken) {
        ovUp += _overlap(up, t);
        ovDown += _overlap(down, t);
      }
      final next = ovUp <= ovDown ? up : down;
      final nextOv = math.min(ovUp, ovDown);
      if (nextOv >= ov) break;
      best = next;
      ov = nextOv;
      guard++;
    }

    taken.add(best.inflate(px * 0.18));
    final leader = (best.center - anchor).distance > px * 2.2;
    return _Chip(best, text, color, anchor, leader);
  }

  void _dash(Canvas c, Offset a, Offset b, Color color, double width,
      double dash, double gap) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    final delta = b - a;
    final len = delta.distance;
    if (len <= 0) return;
    final dir = delta / len;
    double drawn = 0;
    while (drawn < len) {
      final end = math.min(drawn + dash, len);
      c.drawLine(a + dir * drawn, a + dir * end, paint);
      drawn = end + gap;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fs =
        (size.shortestSide * 0.036 * fontScale).clamp(11.0, 72.0).toDouble();
    final dir = rtl ? TextDirection.rtl : TextDirection.ltr;

    canvas.drawRect(Offset.zero & size, Paint()..color = background);

    final ml = fs * 4.3, mr = fs * 1.9, mt = fs * 1.9, mb = fs * 3.5;
    final pw = size.width - ml - mr;
    final ph = size.height - mt - mb;
    if (pw <= fs * 3 || ph <= fs * 3) return;

    final plot = Rect.fromLTWH(ml, mt, pw, ph);
    canvas.drawRRect(
      RRect.fromRectAndRadius(plot, Radius.circular(fs * 0.5)),
      Paint()..color = _plotBg,
    );

    final maxSpeed = math.max(spec.maxSpeed, 1).toDouble();
    final maxRpm = math.max(spec.maxRpm, 1).toDouble();
    double X(double s) => ml + (s / maxSpeed) * pw;
    double Y(double r) => mt + ph - (r / maxRpm) * ph;

    // ---- گام محورها با تضمین فاصله خوانا ----
    final tickPx = fs * 0.95;
    double xStep = _niceStep(maxSpeed / 6);
    while ((xStep / maxSpeed) * pw < tickPx * 3.4) {
      xStep = _nextNice(xStep);
    }
    double yStep = _niceStep(maxRpm / 6);
    while ((yStep / maxRpm) * ph < tickPx * 2.1) {
      yStep = _nextNice(yStep);
    }

    final gridPaint = Paint()
      ..color = _grid
      ..strokeWidth = math.max(1.0, fs * 0.075);

    for (int i = 0; i < 400; i++) {
      final v = i * xStep;
      if (v > maxSpeed + 1e-6) break;
      final x = X(v);
      if (showGrid) canvas.drawLine(Offset(x, mt), Offset(x, mt + ph), gridPaint);
      final tp = _tp(v.toStringAsFixed(0), tickPx, _axis);
      tp.paint(canvas, Offset(x - tp.width / 2, mt + ph + fs * 0.55));
    }
    for (int i = 0; i < 400; i++) {
      final v = i * yStep;
      if (v > maxRpm + 1e-6) break;
      final y = Y(v);
      if (showGrid) canvas.drawLine(Offset(ml, y), Offset(ml + pw, y), gridPaint);
      final tp = _tp(v.toStringAsFixed(0), tickPx, _axis);
      tp.paint(canvas, Offset(ml - fs * 0.6 - tp.width, y - tp.height / 2));
    }

    final axisPaint = Paint()
      ..color = _axis
      ..strokeWidth = math.max(1.4, fs * 0.14);
    canvas.drawLine(Offset(ml, mt), Offset(ml, mt + ph), axisPaint);
    canvas.drawLine(Offset(ml, mt + ph), Offset(ml + pw, mt + ph), axisPaint);

    final xt = _tp(xLabel, fs * 1.1, _fg, bold: true, dir: dir);
    xt.paint(canvas,
        Offset(ml + pw / 2 - xt.width / 2, size.height - xt.height - fs * 0.35));
    canvas.save();
    canvas.translate(fs * 1.15, mt + ph);
    canvas.rotate(-math.pi / 2);
    final yt = _tp(yLabel, fs * 1.1, _fg, bold: true, dir: dir);
    yt.paint(canvas, Offset(ph / 2 - yt.width / 2, -yt.height / 2));
    canvas.restore();

    // ---- خطوط دنده ----
    for (final l in spec.lines) {
      final vmax = l.vmax > 0 ? l.vmax : maxSpeed;
      canvas.drawLine(
        Offset(X(0), Y(0)),
        Offset(X(vmax), Y(l.slope * vmax)),
        Paint()
          ..color = l.color
          ..strokeWidth = math.max(1.8, fs * 0.19)
          ..strokeCap = StrokeCap.round,
      );
    }

    // ---- افت دور ----
    if (showDrops) {
      for (final d in spec.drops) {
        final x = X(d.x);
        _dash(
          canvas,
          Offset(x, Y(d.yTop)),
          Offset(x, Y(d.yBottom)),
          const Color(0xFFEF4444),
          math.max(1.4, fs * 0.15),
          fs * 0.5,
          fs * 0.34,
        );
      }
    }

    // ---- برچسب‌های بدون تداخل ----
    if (showLabels) {
      final taken = <Rect>[];
      final bounds = plot.deflate(fs * 0.25);
      final chips = <_Chip>[];
      final labelPx = fs * 1.02;

      for (final p in spec.points) {
        chips.add(_place(p.label, Offset(X(p.x), Y(p.y)), p.color, labelPx,
            bounds, taken, dir));
      }
      if (showDrops) {
        for (final d in spec.drops) {
          final mid = (Y(d.yTop) + Y(d.yBottom)) / 2;
          chips.add(_place(d.label, Offset(X(d.x), mid),
              const Color(0xFFEF4444), labelPx * 0.92, bounds, taken, dir));
        }
      }

      for (final c in chips) {
        if (c.leader) {
          canvas.drawLine(
            c.anchor,
            c.rect.center,
            Paint()
              ..color = c.color.withValues(alpha: 0.55)
              ..strokeWidth = math.max(1.0, fs * 0.08),
          );
        }
      }
      for (final c in chips) {
        final r = RRect.fromRectAndRadius(c.rect, Radius.circular(fs * 0.34));
        canvas.drawRRect(r, Paint()..color = _chipBg);
        canvas.drawRRect(
          r,
          Paint()
            ..color = c.color.withValues(alpha: 0.75)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.0, fs * 0.09),
        );
        final tp = _tp(c.text, labelPx, c.color, bold: true, dir: dir);
        tp.paint(
          canvas,
          Offset(c.rect.left + (c.rect.width - tp.width) / 2,
              c.rect.top + (c.rect.height - tp.height) / 2),
        );
      }
    }

    // ---- نقطه‌ها روی همه‌چیز ----
    for (final p in spec.points) {
      final o = Offset(X(p.x), Y(p.y));
      canvas.drawCircle(o, fs * 0.46, Paint()..color = _plotBg);
      canvas.drawCircle(o, fs * 0.34, Paint()..color = p.color);
    }
  }

  @override
  bool shouldRepaint(covariant GearChartPainter old) =>
      old.spec != spec ||
      old.dark != dark ||
      old.xLabel != xLabel ||
      old.yLabel != yLabel ||
      old.rtl != rtl ||
      old.fontScale != fontScale ||
      old.showLabels != showLabels ||
      old.showDrops != showDrops ||
      old.showGrid != showGrid;
}

class ChartPage extends StatefulWidget {
  const ChartPage({super.key, required this.spec});
  final ChartSpec spec;

  @override
  State<ChartPage> createState() => _ChartPageState();
}

class _ChartPageState extends State<ChartPage> {
  final _viewer = TransformationController();
  double _fontScale = 1.0;
  bool _labels = true;
  bool _drops = true;
  bool _grid = true;
  bool _busy = false;

  static const Size _exportSize = Size(1600, 1000);

  @override
  void dispose() {
    _viewer.dispose();
    super.dispose();
  }

  GearChartPainter _painter(AppState state, {double boost = 1.0}) {
    return GearChartPainter(
      spec: widget.spec,
      dark: state.isDark,
      xLabel: state.t('speed_axis'),
      yLabel: state.t('rpm_axis'),
      rtl: state.isFa,
      fontScale: _fontScale * boost,
      showLabels: _labels,
      showDrops: _drops,
      showGrid: _grid,
    );
  }

  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? scheme.errorContainer : null,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<Uint8List?> _render(AppState state) async {
    final p = _painter(state, boost: 1.18);
    return ChartExport.render(p, _exportSize, p.background);
  }

  Future<void> _save() async {
    if (_busy) return;
    final state = context.read<AppState>();
    final lang = state.lang;
    setState(() => _busy = true);
    try {
      final bytes = await _render(state);
      if (bytes == null) throw StateError('render');
      final res = await ChartExport.save(bytes);
      switch (res.status) {
        case ExportStatus.saved:
          _toast(res.path == null
              ? ChartStrings.t(lang, 'saved_ok')
              : '${ChartStrings.t(lang, 'saved_file')}\n${res.path}');
          break;
        case ExportStatus.alreadySaved:
          _toast(ChartStrings.t(lang, 'already_saved'));
          break;
        case ExportStatus.denied:
          _toast(ChartStrings.t(lang, 'permission'), error: true);
          break;
        case ExportStatus.failed:
          _toast(ChartStrings.t(lang, 'save_failed'), error: true);
          break;
      }
    } catch (_) {
      _toast(ChartStrings.t(lang, 'save_failed'), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    if (_busy) return;
    final state = context.read<AppState>();
    final lang = state.lang;
    setState(() => _busy = true);
    try {
      final bytes = await _render(state);
      if (bytes == null) throw StateError('render');
      final res = await ChartExport.share(bytes, state.t('chart_title'));
      if (res.status != ExportStatus.saved) {
        _toast(ChartStrings.t(lang, 'share_failed'), error: true);
      }
    } catch (_) {
      _toast(ChartStrings.t(lang, 'share_failed'), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final lang = state.lang;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(state.t('chart_title')),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: ChartStrings.t(lang, 'reset_view'),
            onPressed: () => _viewer.value = Matrix4.identity(),
            icon: const Icon(Icons.center_focus_strong),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: InteractiveViewer(
                  transformationController: _viewer,
                  maxScale: 6,
                  minScale: 0.6,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _painter(state),
                      size: Size.infinite,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.format_size, size: 18, color: scheme.primary),
                    const SizedBox(width: 6),
                    Text(ChartStrings.t(lang, 'font_size'),
                        style: const TextStyle(fontSize: 12)),
                    Expanded(
                      child: Slider(
                        value: _fontScale,
                        min: 0.8,
                        max: 1.8,
                        divisions: 20,
                        label: '${(_fontScale * 100).round()}%',
                        onChanged: (v) => setState(() => _fontScale = v),
                      ),
                    ),
                    Text('${(_fontScale * 100).round()}%',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    FilterChip(
                      label: Text(ChartStrings.t(lang, 'labels')),
                      selected: _labels,
                      onSelected: (v) => setState(() => _labels = v),
                    ),
                    FilterChip(
                      label: Text(ChartStrings.t(lang, 'drops')),
                      selected: _drops,
                      onSelected: (v) => setState(() => _drops = v),
                    ),
                    FilterChip(
                      label: Text(ChartStrings.t(lang, 'grid')),
                      selected: _grid,
                      onSelected: (v) => setState(() => _grid = v),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _save,
                        icon: _busy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.download_for_offline),
                        label: Text(ChartStrings.t(lang, 'save_gallery')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _share,
                        icon: const Icon(Icons.ios_share),
                        label: Text(ChartStrings.t(lang, 'share')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}