import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/gear_repository.dart';
import '../logic/calculator_logic.dart';
import '../state/app_state.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/fields.dart';
import '../widgets/gear_chart.dart';

class BuilderScreen extends StatefulWidget {
  const BuilderScreen({super.key});

  @override
  State<BuilderScreen> createState() => _BuilderScreenState();
}

class _BuilderScreenState extends State<BuilderScreen> {
  final _repo = GearRepository();

  late int _mode;
  String _company = 'all';
  String _diffChoice = '';
  int _gearCount = 5;

  final List<TextEditingController> _m1Speed = [];
  final List<TextEditingController> _m1Rpm = [];
  final List<TextEditingController> _rowRatio = [];
  final List<String?> _rowCode = [];

  final _manualDiff = TextEditingController();
  final _fixedSpeed = TextEditingController();
  final _fixedRpm = TextEditingController();
  final _ring = TextEditingController();
  final _sidewall = TextEditingController();
  final _pahna = TextEditingController();

  List<String>? _results;
  String? _error;
  ChartSpec? _chartSpec;

  @override
  void initState() {
    super.initState();
    _mode = context.read<AppState>().builderMode;
    _syncRowCounts();
    _repo.loadIfNeeded().then((_) {
      if (mounted) setState(() {});
    });
  }

  void _syncRowCounts() {
    while (_m1Speed.length < _gearCount) {
      _m1Speed.add(TextEditingController());
      _m1Rpm.add(TextEditingController());
      _rowRatio.add(TextEditingController());
      _rowCode.add(null);
    }
    while (_m1Speed.length > _gearCount) {
      _m1Speed.removeLast().dispose();
      _m1Rpm.removeLast().dispose();
      _rowRatio.removeLast().dispose();
      _rowCode.removeLast();
    }
  }

  @override
  void dispose() {
    _manualDiff.dispose();
    _fixedSpeed.dispose();
    _fixedRpm.dispose();
    _ring.dispose();
    _sidewall.dispose();
    _pahna.dispose();
    for (final c in [..._m1Speed, ..._m1Rpm, ..._rowRatio]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _tireCm() {
    try {
      return CalculatorLogic.tireCircumferenceCm({
        'ring': _ring.text,
        'sidewall': _sidewall.text,
        'pahna': _pahna.text,
      });
    } catch (_) {
      return null;
    }
  }

  (String, double?) _diffSelection() {
    final manual = CalculatorLogic.parseRatioInput(_manualDiff.text);
    if (manual != null) return ('known', manual);
    if (_diffChoice == 'auto') return ('auto', null);
    if (_diffChoice.isNotEmpty) {
      final found = _repo.diffsFor(_company).where((d) => d.code == _diffChoice);
      if (found.isNotEmpty) return ('known', found.first.ratio);
    }
    return ('none', null);
  }

  /// برچسب ضریب همراه کد دنده: (1239:3.250)
  String _gearTag(int pos, double ratio, {String? code}) {
    String? c = code;
    if (c == null || c.isEmpty) {
      final m = GearRepository.findClosestGear(
        ratio,
        _repo.gearsFor(_company).where((g) => g.position == pos).toList(),
      );
      c = m == null ? null : m['code'] as String;
    }
    final r = ratio.toStringAsFixed(3);
    return c == null ? '($r)' : '($c:$r)';
  }

  void _calculate() {
    final state = context.read<AppState>();
    final tire = _tireCm();
    setState(() {
      _results = null;
      _error = null;
      _chartSpec = null;
    });
    if (tire == null) {
      setState(() => _error = state.t('need_tire'));
      return;
    }
    if (_mode == 1) {
      _calcMode1(state, tire);
    } else {
      _calcMode23(state, tire);
    }
  }

  void _calcMode1(AppState state, double tire) {
    final speeds = <int, double>{};
    final rpms = <int, double>{};
    for (int i = 0; i < _gearCount; i++) {
      final s = CalculatorLogic.parseNumber(_m1Speed[i].text);
      final r = CalculatorLogic.parseNumber(_m1Rpm[i].text);
      if (s != null && s > 0 && r != null && r > 0) {
        speeds[i + 1] = s;
        rpms[i + 1] = r;
      }
    }
    if (speeds.isEmpty) {
      setState(() => _error = state.t('need_one_gear'));
      return;
    }

    final totals = <int, double>{};
    speeds.forEach((pos, s) {
      final wheel = (s * 100000.0 / 60.0) / tire;
      if (wheel > 0) totals[pos] = rpms[pos]! / wheel;
    });

    final gears = _repo.gearsFor(_company);
    final diffs = _repo.diffsFor(_company);
    final (kind, diffRatio) = _diffSelection();
    if (kind == 'none') {
      setState(() => _error = state.t('need_diff'));
      return;
    }

    final lines = <String>[];

    if (kind == 'known') {
      final diff = diffRatio!;
      final diffTag = (_diffChoice.isNotEmpty && _diffChoice != 'auto')
          ? '($_diffChoice:${diff.toStringAsFixed(3)})'
          : '(${diff.toStringAsFixed(3)})';
      lines.add('${state.t('diff')}: $diffTag');
      for (int pos = 1; pos <= _gearCount; pos++) {
        final t = totals[pos];
        if (t == null) {
          lines.add('${state.t('gear')} $pos: ${state.t('incomplete')}');
          continue;
        }
        final gr = t / diff;
        final candidates = gears.where((g) => g.position == pos).toList();
        final m = GearRepository.findClosestGear(gr, candidates);
        lines.add(
          '${state.t('gear')} $pos: ${state.t('total_ratio_result')} '
          '${t.toStringAsFixed(4)} | ${state.t('gear_ratio_result')} '
          '${_gearTag(pos, gr, code: m == null ? null : m['code'] as String)}',
        );
        if (m != null) {
          lines.add(
            '   ${state.t('suggested_code')}: ${m['code']} — '
            '${state.t('error_percent')}: '
            '${(m['error_percent'] as double).toStringAsFixed(2)}%',
          );
        }
      }
    } else {
      final sug = GearRepository.suggestSetByPosition(totals, gears, diffs);
      if (sug == null) {
        setState(() => _error = state.t('no_suggestion'));
        return;
      }
      final d = sug['diff'] as DiffItem;
      lines.add(
        '⭐ ${state.t('diff_suggested')}: (${d.code}:${d.ratio.toStringAsFixed(3)})',
      );
      final picks = sug['picks'] as Map<int, Map<String, dynamic>>;
      for (int pos = 1; pos <= _gearCount; pos++) {
        final t = totals[pos];
        if (t == null) {
          lines.add('${state.t('gear')} $pos: ${state.t('incomplete')}');
          continue;
        }
        final gr = t / d.ratio;
        final pick = picks[pos];
        lines.add(
          '${state.t('gear')} $pos: ${state.t('total_ratio_result')} '
          '${t.toStringAsFixed(4)} | ${state.t('gear_ratio_result')} '
          '${_gearTag(pos, gr, code: pick == null ? null : pick['code'] as String)}',
        );
        if (pick != null) {
          lines.add(
            '   ${state.t('suggested_code')}: ${pick['code']} — '
            '${state.t('error_percent')}: '
            '${(pick['error_percent'] as double).toStringAsFixed(2)}%',
          );
        }
      }
    }

    setState(() => _results = lines);
  }

  void _calcMode23(AppState state, double tire) {
    final (kind, diffRatio) = _diffSelection();
    if (kind != 'known') {
      setState(() => _error = state.t('need_diff'));
      return;
    }
    final diff = diffRatio!;
    final fixed = _mode == 2
        ? CalculatorLogic.parseNumber(_fixedSpeed.text)
        : CalculatorLogic.parseNumber(_fixedRpm.text);
    if (fixed == null || fixed <= 0) {
      setState(() => _error = state.t('need_fixed'));
      return;
    }

    final lines = <String>[];
    final nos = <int>[];
    final totals = <double>[];
    for (int i = 0; i < _gearCount; i++) {
      double? ratio = CalculatorLogic.parseRatioInput(_rowRatio[i].text);
      if (ratio == null && _rowCode[i] != null) {
        final g = _repo
            .gearsFor(_company)
            .where((g) => g.code == _rowCode[i] && g.position == i + 1);
        if (g.isNotEmpty) ratio = g.first.ratio;
      }
      if (ratio == null) {
        lines.add('${state.t('gear')} ${i + 1}: ${state.t('ratio_unknown')}');
        continue;
      }
      final total = ratio * diff;
      nos.add(i + 1);
      totals.add(total);
      final tag = _gearTag(i + 1, ratio, code: _rowCode[i]);
      if (_mode == 2) {
        final rpm = GearRepository.rpmAtSpeed(fixed, total, tire);
        lines.add('${state.t('gear')} ${i + 1} $tag: '
            '${state.t('rpm_result')} ${rpm.toStringAsFixed(0)}');
      } else {
        final speed = GearRepository.speedAtRpm(fixed, total, tire);
        lines.add('${state.t('gear')} ${i + 1} $tag: '
            '${state.t('speed_result')} ${speed.toStringAsFixed(1)} km/h');
      }
    }

    ChartSpec? spec;
    if (totals.isNotEmpty) {
      final slopes = totals.map((t) => (100000.0 / (60.0 * tire)) * t).toList();
      final chartLines = <ChartLine>[];
      final points = <ChartPoint>[];
      final drops = <ChartDrop>[];
      double maxSpeed = 1;
      double maxRpm = 1;
      if (_mode == 3) {
        final speeds = slopes.map((s) => s > 0 ? fixed / s : 0.0).toList();
        maxSpeed = math.max(1.0, speeds.reduce(math.max) * 1.1);
        maxRpm = fixed * 1.15;
        for (int i = 0; i < slopes.length; i++) {
          final color = gearColors[i % gearColors.length];
          chartLines.add(ChartLine(slope: slopes[i], vmax: speeds[i], color: color));
          points.add(ChartPoint(
            x: speeds[i],
            y: fixed,
            label: '${state.t('gear')} ${nos[i]}: ${speeds[i].toStringAsFixed(0)} km/h',
            color: color,
          ));
          if (i > 0 && speeds[i - 1] > 0) {
            final rpmAfter = slopes[i] * speeds[i - 1];
            drops.add(ChartDrop(
              x: speeds[i - 1],
              yTop: fixed,
              yBottom: rpmAfter,
              label: '${state.t('drop_word')} ${(fixed - rpmAfter).toStringAsFixed(0)}',
            ));
          }
        }
      } else {
        final rpms = slopes.map((s) => s * fixed).toList();
        maxSpeed = fixed * 1.4;
        maxRpm = math.max(1.0, rpms.reduce(math.max) * 1.15);
        for (int i = 0; i < slopes.length; i++) {
          final color = gearColors[i % gearColors.length];
          chartLines.add(ChartLine(slope: slopes[i], vmax: maxSpeed, color: color));
          points.add(ChartPoint(
            x: fixed,
            y: rpms[i],
            label: '${state.t('gear')} ${nos[i]}: ${rpms[i].toStringAsFixed(0)} RPM',
            color: color,
          ));
          if (i > 0) {
            drops.add(ChartDrop(
              x: fixed,
              yTop: rpms[i - 1],
              yBottom: rpms[i],
              label: '${state.t('drop_word')} ${(rpms[i - 1] - rpms[i]).toStringAsFixed(0)}',
            ));
          }
        }
      }
      spec = ChartSpec(
        lines: chartLines,
        points: points,
        drops: drops,
        maxSpeed: maxSpeed,
        maxRpm: maxRpm,
      );
    }

    setState(() {
      _results = lines;
      _chartSpec = spec;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: const AppTopBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.3),
            child: Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    state.t('gear_mismatch_warning'),
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 1, label: Text(state.t('b_mode1'))),
              ButtonSegment(value: 2, label: Text(state.t('b_mode2'))),
              ButtonSegment(value: 3, label: Text(state.t('b_mode3'))),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() {
              context.read<AppState>().setBuilderMode(s.first);
              _mode = s.first;
              _results = null;
              _error = null;
              _chartSpec = null;
            }),
          ),
          const SizedBox(height: 12),
          SectionTitle(state.t('manufacturer')),
          DropdownButtonFormField<String>(
            value: _company,
            isDense: true,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              filled: true,
              isDense: true,
            ),
            items: [
              DropdownMenuItem(value: 'all', child: Text(state.t('company_all'))),
              DropdownMenuItem(
                value: 'saipa',
                enabled: !disabledCompanies.contains('saipa'),
                child: Text(state.t('company_saipa')),
              ),
              DropdownMenuItem(value: 'ikco', child: Text(state.t('company_ikco'))),
            ],
            onChanged: (v) => setState(() {
              _company = v ?? 'all';
              _diffChoice = '';
              for (int i = 0; i < _rowCode.length; i++) {
                _rowCode[i] = null;
              }
              _results = null;
              _error = null;
              _chartSpec = null;
            }),
          ),
          const SizedBox(height: 12),
          SectionTitle(state.t('gear_diff_section')),
          DropdownButtonFormField<int>(
            value: _gearCount,
            isDense: true,
            decoration: InputDecoration(
              labelText: state.t('gear_count'),
              border: const OutlineInputBorder(),
              filled: true,
              isDense: true,
            ),
            items: [
              for (int n = 1; n <= 8; n++)
                DropdownMenuItem(value: n, child: Text('$n')),
            ],
            onChanged: (v) => setState(() {
              _gearCount = v ?? 5;
              _syncRowCounts();
              _results = null;
              _chartSpec = null;
            }),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _diffChoice,
            isDense: true,
            decoration: InputDecoration(
              labelText: state.t('diff'),
              border: const OutlineInputBorder(),
              filled: true,
              isDense: true,
            ),
            items: [
              DropdownMenuItem(value: '', child: Text(state.t('select_diff'))),
              DropdownMenuItem(value: 'auto', child: Text(state.t('diff_auto'))),
              for (final d in _repo.diffsFor(_company))
                DropdownMenuItem(
                  value: d.code,
                  child: Text('${d.code} | ${d.ratio.toStringAsFixed(3)}'),
                ),
            ],
            onChanged: (v) => setState(() => _diffChoice = v ?? ''),
          ),
          const SizedBox(height: 12),
          LabeledField(controller: _manualDiff, label: state.t('manual_diff')),
          if (_mode != 1)
            LabeledField(
              controller: _mode == 2 ? _fixedSpeed : _fixedRpm,
              label: _mode == 2 ? state.t('fixed_speed') : state.t('fixed_rpm'),
            ),
          SectionTitle(state.t('tire_section')),
          LabeledField(controller: _ring, label: state.t('ring')),
          LabeledField(controller: _sidewall, label: state.t('sidewall')),
          LabeledField(controller: _pahna, label: state.t('pahna')),
          for (int i = 0; i < _gearCount; i++) ..._gearRow(state, i),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _calculate,
            icon: const Icon(Icons.calculate),
            label: Text(state.t('calculate')),
          ),
          const SizedBox(height: 16),
          ResultCard(lines: _results, error: _error),
          if (_results != null) ...[
            const SizedBox(height: 8),
            ResultActions(text: _results!.join('\n')),
          ],
          if (_chartSpec != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ChartPage(spec: _chartSpec!)),
              ),
              icon: const Icon(Icons.show_chart),
              label: Text(state.t('view_chart')),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _gearRow(AppState state, int i) {
    final label = '${state.t('gear')} ${i + 1}';
    final labelStyle = Theme.of(context).textTheme.titleSmall;
    if (_mode == 1) {
      return [
        Text(label, style: labelStyle),
        Row(
          children: [
            Expanded(
              child: LabeledField(
                controller: _m1Speed[i],
                label: state.t('speed_hint'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: LabeledField(
                controller: _m1Rpm[i],
                label: state.t('rpm_hint'),
              ),
            ),
          ],
        ),
      ];
    }
    final posGears =
        _repo.gearsFor(_company).where((g) => g.position == i + 1).toList();
    return [
      Text(label, style: labelStyle),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: DropdownButtonFormField<String?>(
              value: _rowCode[i],
              isDense: true,
              decoration: InputDecoration(
                labelText: state.t('select_code'),
                border: const OutlineInputBorder(),
                filled: true,
                isDense: true,
              ),
              items: [
                DropdownMenuItem(value: null, child: Text(state.t('select_code'))),
                for (final g in posGears)
                  DropdownMenuItem(
                    value: g.code,
                    child: Text('${g.code} | ${g.ratio.toStringAsFixed(3)}'),
                  ),
              ],
              onChanged: (v) => setState(() => _rowCode[i] = v),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: LabeledField(
              controller: _rowRatio[i],
              label: state.t('manual_ratio'),
            ),
          ),
        ],
      ),
    ];
  }
}