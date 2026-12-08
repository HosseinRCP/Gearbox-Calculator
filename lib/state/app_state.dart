import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_translations.dart';

/// وضعیت سراسری برنامه: زبان، تم، روش ورود ضریب، حالت فعال
/// همه این تنظیمات روی دیسک ذخیره می‌شوند و در اجرای بعدی بازیابی می‌شوند.
class AppState extends ChangeNotifier {
  AppState(this._prefs) {
    _lang = _prefs.getString(_kLang) ?? AppTranslations.fa;
    _themeMode = (_prefs.getBool(_kDark) ?? false)
        ? ThemeMode.dark
        : ThemeMode.light;
    _inputMode = _prefs.getString(_kInputMode) ?? 'code';
    _appMode = _prefs.getString(_kAppMode) ?? 'calculator';
    _builderMode = _prefs.getInt(_kBuilderMode) ?? 1;
  }

  final SharedPreferences _prefs;

  static const String _kLang = 'lang';
  static const String _kDark = 'dark';
  static const String _kInputMode = 'input_mode';
  static const String _kAppMode = 'app_mode';
  static const String _kBuilderMode = 'builder_mode';

  late String _lang;
  late ThemeMode _themeMode;
  late String _inputMode;
  late String _appMode;
  late int _builderMode;

  String get lang => _lang;
  ThemeMode get themeMode => _themeMode;
  String get inputMode => _inputMode;
  String get appMode => _appMode;
  int get builderMode => _builderMode;

  bool get isDark => _themeMode == ThemeMode.dark;
  bool get isFa => _lang == AppTranslations.fa;
  bool get isBuilder => _appMode == 'builder';

  String t(String key) => AppTranslations.t(_lang, key);

  void toggleLanguage() {
    _lang = isFa ? AppTranslations.en : AppTranslations.fa;
    notifyListeners();
    _save();
  }

  void toggleTheme() {
    _themeMode = isDark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    _save();
  }

  void setInputMode(String mode) {
    if (_inputMode == mode) return;
    _inputMode = mode;
    notifyListeners();
    _save();
  }

  void toggleAppMode() {
    _appMode = isBuilder ? 'calculator' : 'builder';
    notifyListeners();
    _save();
  }

  /// زیرحالت صفحه دستچین (۱، ۲ یا ۳)
  void setBuilderMode(int mode) {
    if (_builderMode == mode) return;
    _builderMode = mode;
    _save();
    notifyListeners();
  }

  /// ذخیره تنظیمات روی دیسک
  void _save() {
    _prefs.setString(_kLang, _lang);
    _prefs.setBool(_kDark, isDark);
    _prefs.setString(_kInputMode, _inputMode);
    _prefs.setString(_kAppMode, _appMode);
    _prefs.setInt(_kBuilderMode, _builderMode);
  }
}