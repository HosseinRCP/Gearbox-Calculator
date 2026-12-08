import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import 'mode_switch_button.dart';
import 'lang_switch_button.dart';

/// نوار بالا: نام حالت (راست) | دکمه سوییچ (وسط) | زبان/تم/گزینه‌ها (چپ)
/// گروه سمت چپ داخل FittedBox است تا هرگز سرریز (خط زرد) نکند.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({super.key, this.bottom, this.extraActions = const []});

  final PreferredSizeWidget? bottom;
  final List<Widget> extraActions;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: 0,
      title: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 12, end: 6),
              child: Text(
                state.t(state.isBuilder ? 'appbar_builder' : 'appbar_calc'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const ModeSwitchButton(),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LangSwitchButton(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                    padding: EdgeInsets.zero,
                    iconSize: 20,
                    tooltip: state.t('theme'),
                    onPressed: state.toggleTheme,
                    icon: Icon(state.isDark ? Icons.dark_mode : Icons.light_mode),
                  ),
                  ...extraActions,
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
        ],
      ),
      bottom: bottom,
    );
  }
}