import 'dart:math' as math;

/// خطای محاسباتی - فقط یک کلید می‌فرستد تا رابط کاربری آن را ترجمه کند
class CalcException implements Exception {
  final String key;
  CalcException(this.key);

  @override
  String toString() => 'CalcException($key)';
}

class CalculatorLogic {
  static const String _faDigits = '۰۱۲۳۴۵۶۷۸۹';
  static const String _arDigits = '٠١٢٣٤٥٦٧٨٩';

  /// تبدیل اعداد فارسی/عربی به انگلیسی و یکدست‌سازی اعشار
  static String normalizeText(String value) {
    String s = value.trim();
    for (int i = 0; i < 10; i++) {
      s = s.replaceAll(_faDigits[i], '$i');
      s = s.replaceAll(_arDigits[i], '$i');
    }
    s = s.replaceAll('٫', '.').replaceAll(',', '.');
    return s;
  }

  /// تبدیل متن به عدد. اگر نشود، null برمی‌گرداند
  static double? parseNumber(String value) {
    final s = normalizeText(value);
    if (s.isEmpty) return null;
    final n = double.tryParse(s);
    if (n == null || n.isNaN || n.isInfinite) return null;
    return n;
  }

  /// تبدیل ورودی ضریب به عدد. مثال: 0.745 یا 35/47
  static double? parseRatioInput(String value) {
    final s = normalizeText(value);
    if (s.isEmpty) return null;
    if (s.contains('/')) {
      final parts = s.split('/');
      if (parts.length != 2) return null;
      final num = parseNumber(parts[0]);
      final den = parseNumber(parts[1]);
      if (num == null || den == null || den == 0) return null;
      final ratio = num / den;
      return (ratio > 0 && ratio.isFinite) ? ratio : null;
    }
    final ratio = parseNumber(s);
    if (ratio == null || ratio <= 0 || !ratio.isFinite) return null;
    return ratio;
  }

  /// تبدیل کد ۴ رقمی به ضریب. مثال: 4735 => 35/47
  static double? extractRatioFromCode(String value) {
    final s = normalizeText(value);
    if (s.length != 4) return null;
    if (int.tryParse(s) == null) return null;
    final denominator = int.parse(s.substring(0, 2));
    final numerator = int.parse(s.substring(2, 4));
    if (denominator == 0 || numerator == 0) return null;
    return numerator / denominator;
  }

  static double _positive(Map<String, String> values, String key) {
    final v = parseNumber(values[key] ?? '');
    if (v == null || v <= 0) throw CalcException('invalid_number');
    return v;
  }

  static double _ratio(Map<String, String> values, String side, String inputMode) {
    if (inputMode == 'code') {
      final ratio = extractRatioFromCode(values['${side}_code'] ?? '');
      if (ratio == null) throw CalcException('invalid_code');
      return ratio;
    } else {
      final ratio = parseRatioInput(values['${side}_ratio'] ?? '');
      if (ratio == null) throw CalcException('invalid_ratio');
      return ratio;
    }
  }

  /// محاسبه محیط لاستیک بر حسب سانتی‌متر
  static double tireCircumferenceCm(Map<String, String> values) {
    final ring = _positive(values, 'ring');
    final sidewall = _positive(values, 'sidewall');
    final pahna = _positive(values, 'pahna');
    final b = (pahna / 10.0) * (sidewall / 100.0);
    final a = ring * 2.54;
    final p = (a + (b * 2)) * math.pi;
    if (p <= 0 || !p.isFinite) throw CalcException('invalid_number');
    return p;
  }

  /// محاسبه سرعت از روی دور موتور
  static Map<String, double> calculateSpeed(
      Map<String, String> values, String inputMode) {
    final rpm = _positive(values, 'rpm');
    final gear = _ratio(values, 'gear', inputMode);
    final diff = _ratio(values, 'diff', inputMode);
    final p = tireCircumferenceCm(values);

    final totalRatio = gear * diff;
    if (!totalRatio.isFinite || totalRatio == 0) {
      throw CalcException('invalid_number');
    }
    final wheelRpm = rpm / totalRatio;
    final speed = (p / 100000.0 * 60.0) * wheelRpm;
    if (!speed.isFinite) throw CalcException('invalid_number');

    return {
      'speed': speed,
      'total_ratio': totalRatio,
      'wheel_rpm': wheelRpm,
      'tire_circumference_cm': p,
    };
  }

  /// محاسبه دور موتور از روی سرعت
  static Map<String, double> calculateRpm(
      Map<String, String> values, String inputMode) {
    final speed = _positive(values, 'speed');
    final gear = _ratio(values, 'gear', inputMode);
    final diff = _ratio(values, 'diff', inputMode);
    final p = tireCircumferenceCm(values);

    final totalRatio = gear * diff;
    final wheelRpm = (speed * 100000.0 / 60.0) / p;
    final rpm = wheelRpm * totalRatio;
    if (!rpm.isFinite) throw CalcException('invalid_number');

    return {
      'rpm': rpm,
      'total_ratio': totalRatio,
      'wheel_rpm': wheelRpm,
      'tire_circumference_cm': p,
    };
  }

  /// محاسبه ضریب گمشده از روی سرعت و دور موتور
  static Map<String, dynamic> calculateMissing(
      Map<String, String> values, String inputMode, String knownSide) {
    if (knownSide != 'diff' && knownSide != 'gear') {
      throw CalcException('invalid_number');
    }
    final speed = _positive(values, 'speed');
    final rpm = _positive(values, 'rpm');
    final p = tireCircumferenceCm(values);

    final wheelRpm = (speed * 100000.0 / 60.0) / p;
    if (wheelRpm == 0 || !wheelRpm.isFinite) {
      throw CalcException('invalid_number');
    }
    final totalRatio = rpm / wheelRpm;
    if (!totalRatio.isFinite) throw CalcException('invalid_number');

    final knownRatio = _ratio(values, knownSide, inputMode);
    if (knownRatio == 0) throw CalcException('invalid_number');
    final unknownRatio = totalRatio / knownRatio;
    if (!unknownRatio.isFinite) throw CalcException('invalid_number');

    final unknownSide = knownSide == 'diff' ? 'gear' : 'diff';

    return {
      'total_ratio': totalRatio,
      'known_side': knownSide,
      'known_ratio': knownRatio,
      'unknown_side': unknownSide,
      'unknown_ratio': unknownRatio,
      'wheel_rpm': wheelRpm,
    };
  }
}