import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';

class ModeSwitchButton extends StatelessWidget {
  const ModeSwitchButton({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final inCalculator = state.appMode == 'calculator';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor:
              inCalculator ? const Color(0xFFDC2626) : const Color(0xFF2563EB),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          minimumSize: const Size(0, 34),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
        onPressed: state.toggleAppMode,
        child: Text(
          inCalculator
              ? state.t('mode_builder_short')
              : state.t('mode_calc_short'),
        ),
      ),
    );
  }
}