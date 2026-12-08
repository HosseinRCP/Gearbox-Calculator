import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/gear_repository.dart';
import '../logic/calculator_logic.dart';
import '../state/app_state.dart';
import '../widgets/fields.dart';
import '../widgets/app_top_bar.dart';

class CalculatorScreen extends StatelessWidget {
  const CalculatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppTopBar(
          bottom: TabBar(
            tabs: [
              Tab(text: state.t('tab_speed_from_rpm')),
              Tab(text: state.t('tab_rpm_from_speed')),
              Tab(text: state.t('tab_missing_ratio')),
            ],
          ),
          extraActions: [
            PopupMenuButton<String>(
              tooltip: state.t('input_mode'),
              icon: const Icon(Icons.tune),
              onSelected: state.setInputMode,
              itemBuilder: (context) => [
                CheckedPopupMenuItem<String>(
                  value: 'code',
                  checked: state.inputMode == 'code',
                  child: Text(state.t('code')),
                ),
                const PopupMenuDivider(),
                CheckedPopupMenuItem<String>(
                  value: 'ratio',
                  checked: state.inputMode == 'ratio',
                  child: Text(state.t('ratio')),
                ),
              ],
            ),
          ],
        ),
        body: const TabBarView(
          children: [
            SpeedFromRpmTab(),
            RpmFromSpeedTab(),
            MissingRatioTab(),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
// تب ۱: سرعت از دور موتور
// ---------------------------------------------------------------
class SpeedFromRpmTab extends StatefulWidget {
  const SpeedFromRpmTab({super.key});

  @override
  State<SpeedFromRpmTab> createState() => _SpeedFromRpmTabState();
}

class _SpeedFromRpmTabState extends State<SpeedFromRpmTab>
    with AutomaticKeepAliveClientMixin {
  final _rpm = TextEditingController();
  final _gear = TextEditingController();
  final _diff = TextEditingController();
  final _ring = TextEditingController();
  final _sidewall = TextEditingController();
  final _pahna = TextEditingController();

  Map<String, double>? _result;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _rpm.dispose();
    _gear.dispose();
    _diff.dispose();
    _ring.dispose();
    _sidewall.dispose();
    _pahna.dispose();
    super.dispose();
  }

  void _calculate() {
    final state = context.read<AppState>();
    final mode = state.inputMode;
    final values = <String, String>{
      'rpm': _rpm.text,
      'ring': _ring.text,
      'sidewall': _sidewall.text,
      'pahna': _pahna.text,
      if (mode == 'code') ...{
        'gear_code': _gear.text,
        'diff_code': _diff.text,
      } else ...{
        'gear_ratio': _gear.text,
        'diff_ratio': _diff.text,
      },
    };

    setState(() {
      _result = null;
      _error = null;
      try {
        _result = CalculatorLogic.calculateSpeed(values, mode);
      } on CalcException catch (e) {
        _error = state.t(e.key);
      } catch (_) {
        _error = state.t('invalid_number');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final state = context.watch<AppState>();
    final isCode = state.inputMode == 'code';

    List<String>? lines;
    if (_result != null) {
      lines = [
        '${state.t('speed_result')}: ${_result!['speed']!.toStringAsFixed(2)} ${state.t('kmh_unit')}',
        '${state.t('total_ratio_result')}: ${_result!['total_ratio']!.toStringAsFixed(4)}',
        '${state.t('wheel_rpm_result')}: ${_result!['wheel_rpm']!.toStringAsFixed(1)}',
      ];
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionTitle(state.t('gear_diff_section')),
        LabeledField(controller: _rpm, label: state.t('rpm')),
        LabeledField(
            controller: _gear, label: state.t(isCode ? 'gear_code' : 'gear_ratio')),
        LabeledField(
            controller: _diff, label: state.t(isCode ? 'diff_code' : 'diff_ratio')),
        SectionTitle(state.t('tire_section')),
        LabeledField(controller: _ring, label: state.t('ring')),
        LabeledField(controller: _sidewall, label: state.t('sidewall')),
        LabeledField(controller: _pahna, label: state.t('pahna')),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _calculate,
          icon: const Icon(Icons.calculate),
          label: Text(state.t('calculate_speed')),
        ),
        const SizedBox(height: 16),
        ResultCard(lines: lines, error: _error),
            if (lines != null) ResultActions(text: lines.join('\n')),
      ],
    );
  }
}

// ---------------------------------------------------------------
// تب ۲: دور موتور از سرعت
// ---------------------------------------------------------------
class RpmFromSpeedTab extends StatefulWidget {
  const RpmFromSpeedTab({super.key});

  @override
  State<RpmFromSpeedTab> createState() => _RpmFromSpeedTabState();
}

class _RpmFromSpeedTabState extends State<RpmFromSpeedTab>
    with AutomaticKeepAliveClientMixin {
  final _speed = TextEditingController();
  final _gear = TextEditingController();
  final _diff = TextEditingController();
  final _ring = TextEditingController();
  final _sidewall = TextEditingController();
  final _pahna = TextEditingController();

  Map<String, double>? _result;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _speed.dispose();
    _gear.dispose();
    _diff.dispose();
    _ring.dispose();
    _sidewall.dispose();
    _pahna.dispose();
    super.dispose();
  }

  void _calculate() {
    final state = context.read<AppState>();
    final mode = state.inputMode;
    final values = <String, String>{
      'speed': _speed.text,
      'ring': _ring.text,
      'sidewall': _sidewall.text,
      'pahna': _pahna.text,
      if (mode == 'code') ...{
        'gear_code': _gear.text,
        'diff_code': _diff.text,
      } else ...{
        'gear_ratio': _gear.text,
        'diff_ratio': _diff.text,
      },
    };

    setState(() {
      _result = null;
      _error = null;
      try {
        _result = CalculatorLogic.calculateRpm(values, mode);
      } on CalcException catch (e) {
        _error = state.t(e.key);
      } catch (_) {
        _error = state.t('invalid_number');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final state = context.watch<AppState>();
    final isCode = state.inputMode == 'code';

    List<String>? lines;
    if (_result != null) {
      lines = [
        '${state.t('rpm_result')}: ${_result!['rpm']!.toStringAsFixed(0)} ${state.t('rpm_unit')}',
        '${state.t('total_ratio_result')}: ${_result!['total_ratio']!.toStringAsFixed(4)}',
        '${state.t('wheel_rpm_result')}: ${_result!['wheel_rpm']!.toStringAsFixed(1)}',
      ];
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionTitle(state.t('gear_diff_section')),
        LabeledField(controller: _speed, label: state.t('speed')),
        LabeledField(
            controller: _gear, label: state.t(isCode ? 'gear_code' : 'gear_ratio')),
        LabeledField(
            controller: _diff, label: state.t(isCode ? 'diff_code' : 'diff_ratio')),
        SectionTitle(state.t('tire_section')),
        LabeledField(controller: _ring, label: state.t('ring')),
        LabeledField(controller: _sidewall, label: state.t('sidewall')),
        LabeledField(controller: _pahna, label: state.t('pahna')),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _calculate,
          icon: const Icon(Icons.calculate),
          label: Text(state.t('calculate_rpm')),
        ),
        const SizedBox(height: 16),
        ResultCard(lines: lines, error: _error),
            if (lines != null) ResultActions(text: lines.join('\n')),
      ],
    );
  }
}

// ---------------------------------------------------------------
// تب ۳: ضریب گمشده
// ---------------------------------------------------------------
class MissingRatioTab extends StatefulWidget {
  const MissingRatioTab({super.key});

  @override
  State<MissingRatioTab> createState() => _MissingRatioTabState();
}

class _MissingRatioTabState extends State<MissingRatioTab>
    with AutomaticKeepAliveClientMixin {
  final _speed = TextEditingController();
  final _rpm = TextEditingController();
  final _known = TextEditingController();
  final _ring = TextEditingController();
  final _sidewall = TextEditingController();
  final _pahna = TextEditingController();

  String _knownSide = 'diff';
  String _company = 'all';
  Map<String, dynamic>? _result;
  String? _error;

  final _repo = GearRepository();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _repo.loadIfNeeded();
  }

  @override
  void dispose() {
    _speed.dispose();
    _rpm.dispose();
    _known.dispose();
    _ring.dispose();
    _sidewall.dispose();
    _pahna.dispose();
    super.dispose();
  }

  void _calculate() {
    final state = context.read<AppState>();
    final mode = state.inputMode;
    final knownKey =
        (mode == 'code' ? '${_knownSide}_code' : '${_knownSide}_ratio');
    final values = <String, String>{
      'speed': _speed.text,
      'rpm': _rpm.text,
      'ring': _ring.text,
      'sidewall': _sidewall.text,
      'pahna': _pahna.text,
      knownKey: _known.text,
    };

    setState(() {
      _result = null;
      _error = null;
      try {
        _result = CalculatorLogic.calculateMissing(values, mode, _knownSide);
      } on CalcException catch (e) {
        _error = state.t(e.key);
      } catch (_) {
        _error = state.t('invalid_number');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final state = context.watch<AppState>();
    final isCode = state.inputMode == 'code';

    List<String>? lines;
    if (_result != null) {
      final unknownSide = _result!['unknown_side'] as String;
      final unknownRatio = _result!['unknown_ratio'] as double;
      final totalRatio = _result!['total_ratio'] as double;
      final wheelRpm = _result!['wheel_rpm'] as double;

      final unknownLabel = state.t(
        unknownSide == 'gear' ? 'gear_ratio_result' : 'diff_ratio_result',
      );

      lines = [
        '$unknownLabel: ${unknownRatio.toStringAsFixed(4)}',
        '${state.t('total_ratio_result')}: ${totalRatio.toStringAsFixed(4)}',
        '${state.t('wheel_rpm_result')}: ${wheelRpm.toStringAsFixed(1)}',
      ];

      // پیشنهاد نزدیک‌ترین کد
      final list = unknownSide == 'gear'
          ? _repo.gearsFor(_company)
          : _repo.diffsFor(_company);

      final match = unknownSide == 'gear'
          ? GearRepository.findClosestGear(unknownRatio, list.cast<GearItem>())
          : GearRepository.findClosestDiff(unknownRatio, list.cast<DiffItem>());

      if (match != null) {
        final name = match['name'] as String;
        final namePart = name.isEmpty ? '' : ' ($name)';
        final code = match['code'];
        final ratio = (match['ratio'] as double).toStringAsFixed(3);
        final err = (match['error_percent'] as double).toStringAsFixed(2);
        lines.add('');
        final ratioLabel = unknownSide == 'gear'
            ? state.t('gear_ratio')
            : state.t('diff_ratio');
        lines.add('${state.t('suggested_code')}: $code$namePart — $ratioLabel: $ratio — ${state.t('error_percent')}: $err%');
      }
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionTitle(state.t('manufacturer')),
        DropdownButtonFormField<String>(
          value: _company,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            filled: true,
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
          onChanged: (v) => setState(() => _company = v ?? 'all'),
        ),
        const SizedBox(height: 12),
        SectionTitle(state.t('gear_diff_section')),
        LabeledField(controller: _speed, label: state.t('speed')),
        LabeledField(controller: _rpm, label: state.t('rpm')),
        DropdownButtonFormField<String>(
          value: _knownSide,
          decoration: InputDecoration(
            labelText: state.t('known_side'),
            border: const OutlineInputBorder(),
            filled: true,
          ),
          items: [
            DropdownMenuItem(value: 'diff', child: Text(state.t('known_diff'))),
            DropdownMenuItem(value: 'gear', child: Text(state.t('known_gear'))),
          ],
          onChanged: (v) => setState(() => _knownSide = v ?? 'diff'),
        ),
        const SizedBox(height: 12),
        LabeledField(
          controller: _known,
          label: state.t(
            _knownSide == 'gear'
                ? (isCode ? 'gear_code' : 'gear_ratio')
                : (isCode ? 'diff_code' : 'diff_ratio'),
          ),
        ),
        SectionTitle(state.t('tire_section')),
        LabeledField(controller: _ring, label: state.t('ring')),
        LabeledField(controller: _sidewall, label: state.t('sidewall')),
        LabeledField(controller: _pahna, label: state.t('pahna')),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _calculate,
          icon: const Icon(Icons.calculate),
          label: Text(state.t('calculate_missing')),
        ),
        const SizedBox(height: 16),
        ResultCard(lines: lines, error: _error),
            if (lines != null) ResultActions(text: lines.join('\n')),
      ],
    );
  }
}