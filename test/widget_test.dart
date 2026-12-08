import 'package:flutter_test/flutter_test.dart';
import 'package:gearbox_calculator/logic/calculator_logic.dart';

void main() {
  test('محاسبه سرعت با ورودی‌های نمونه', () {
    final r = CalculatorLogic.calculateSpeed({
      'rpm': '3000',
      'gear_code': '4735',
      'diff_code': '1041',
      'ring': '14',
      'sidewall': '65',
      'pahna': '185',
    }, 'code');
    expect(r['speed'], greaterThan(0));
    expect(r['total_ratio'], closeTo(3.0532, 0.0005));
  });
}