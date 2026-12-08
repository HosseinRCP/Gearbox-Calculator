import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class GearItem {
  final String code;
  final double ratio;
  final String name;
  final String company;
  final int? position;

  const GearItem({
    required this.code,
    required this.ratio,
    required this.name,
    required this.company,
    this.position,
  });

  factory GearItem.fromJson(Map<String, dynamic> j) => GearItem(
        code: j['code'] ?? '',
        ratio: (j['ratio'] as num).toDouble(),
        name: j['name'] ?? '',
        company: j['company'] ?? '',
        position: j['position'] as int?,
      );
}

class DiffItem {
  final String code;
  final double ratio;
  final String name;
  final String company;

  const DiffItem({
    required this.code,
    required this.ratio,
    required this.name,
    required this.company,
  });

  factory DiffItem.fromJson(Map<String, dynamic> j) => DiffItem(
        code: j['code'] ?? '',
        ratio: (j['ratio'] as num).toDouble(),
        name: j['name'] ?? '',
        company: j['company'] ?? '',
      );
}

/// شرکت‌هایی که داده واقعی ندارند و غیرفعالند
const Set<String> disabledCompanies = {'saipa'};

class GearRepository {
  List<GearItem> gears = const [];
  List<DiffItem> diffs = const [];
  bool loaded = false;

  Future<void> loadIfNeeded() async {
    if (loaded) return;
    try {
      final raw = await rootBundle.loadString('assets/gear_data.json');
      final map = jsonDecode(raw) as Map<String, dynamic>;
      gears = ((map['gears'] as List?) ?? [])
          .map((e) => GearItem.fromJson(e as Map<String, dynamic>))
          .toList();
      diffs = ((map['diffs'] as List?) ?? [])
          .map((e) => DiffItem.fromJson(e as Map<String, dynamic>))
          .toList();
      loaded = true;
    } catch (_) {
      gears = const [];
      diffs = const [];
    }
  }

  List<GearItem> gearsFor(String company) {
    return gears
        .where((g) => !disabledCompanies.contains(g.company))
        .where((g) => company == 'all' || g.company == company)
        .toList();
  }

  List<DiffItem> diffsFor(String company) {
    return diffs
        .where((d) => !disabledCompanies.contains(d.company))
        .where((d) => company == 'all' || d.company == company)
        .toList();
  }

  /// نزدیک‌ترین کد به ضریب هدف از لیست داده شده
  static Map<String, dynamic>? findClosestGear(double target, List<GearItem> list) {
    if (list.isEmpty) return null;
    GearItem? best;
    double? bestErr;
    for (final g in list) {
      final err = (g.ratio - target).abs();
      if (bestErr == null || err < bestErr) {
        bestErr = err;
        best = g;
      }
    }
    if (best == null) return null;
    return {
      'code': best.code,
      'ratio': best.ratio,
      'name': best.name,
      'error': bestErr,
      'error_percent': target == 0 ? 0.0 : (bestErr! / target) * 100.0,
    };
  }

  static Map<String, dynamic>? findClosestDiff(double target, List<DiffItem> list) {
    if (list.isEmpty) return null;
    DiffItem? best;
    double? bestErr;
    for (final d in list) {
      final err = (d.ratio - target).abs();
      if (bestErr == null || err < bestErr) {
        bestErr = err;
        best = d;
      }
    }
    if (best == null) return null;
    return {
      'code': best.code,
      'ratio': best.ratio,
      'name': best.name,
      'error': bestErr,
      'error_percent': target == 0 ? 0.0 : (bestErr! / target) * 100.0,
    };
  }
  /// دور موتور در یک سرعت مشخص برای یک ضریب کل
  static double rpmAtSpeed(double speed, double totalRatio, double tireCm) {
    if (tireCm <= 0) return 0;
    return ((speed * 100000.0 / 60.0) / tireCm) * totalRatio;
  }

  /// سرعت در یک دور موتور مشخص برای یک ضریب کل
  static double speedAtRpm(double rpm, double totalRatio, double tireCm) {
    if (totalRatio <= 0) return 0;
    return (tireCm / 100000.0 * 60.0) * (rpm / totalRatio);
  }

  /// وقتی کاربر دیفرانسیل را نمی‌داند: تمام دیفرانسیل‌ها را امتحان می‌کند
  /// و برای هر دنده نزدیک‌ترین کد را می‌چیند؛ کم‌خطاترین ترکیب برمی‌گردد
  static Map<String, dynamic>? suggestSetByPosition(
    Map<int, double> targetByPosition,
    List<GearItem> gears,
    List<DiffItem> diffs,
  ) {
    if (targetByPosition.isEmpty || gears.isEmpty || diffs.isEmpty) return null;
    Map<String, dynamic>? best;
    for (final d in diffs) {
      double totalErr = 0;
      final picks = <int, Map<String, dynamic>>{};
      bool ok = true;
      for (final entry in targetByPosition.entries) {
        final candidates =
            gears.where((g) => g.position == entry.key).toList();
        final match = findClosestGear(entry.value / d.ratio, candidates);
        if (match == null) {
          ok = false;
          break;
        }
        totalErr += ((match['ratio'] as double) * d.ratio - entry.value).abs();
        picks[entry.key] = match;
      }
      if (!ok) continue;
      if (best == null || totalErr < (best['error'] as double)) {
        best = {'diff': d, 'picks': picks, 'error': totalErr};
      }
    }
    return best;
  }
}