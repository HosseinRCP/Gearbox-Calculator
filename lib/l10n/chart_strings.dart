/// متن‌های صفحه نمودار و خروجی تصویر (دوزبانه، مستقل از فایل اصلی ترجمه)
class ChartStrings {
  static const Map<String, Map<String, String>> _d = {
    'fa': {
      'save_gallery': 'ذخیره در گالری',
      'share': 'اشتراک‌گذاری',
      'saved_ok': 'در گالری ذخیره شد ✅',
      'saved_file': 'ذخیره شد در:',
      'already_saved': 'این نمودار قبلاً ذخیره شده است.',
      'save_failed': 'ذخیره ناموفق بود.',
      'permission': 'دسترسی ذخیره‌سازی داده نشد.',
      'share_failed': 'اشتراک‌گذاری ناموفق بود.',
      'font_size': 'اندازه اعداد',
      'labels': 'برچسب‌ها',
      'drops': 'افت دور',
      'grid': 'شبکه',
      'reset_view': 'بازنشانی نما',
      'busy': 'در حال آماده‌سازی تصویر…',
    },
    'en': {
      'save_gallery': 'Save to gallery',
      'share': 'Share',
      'saved_ok': 'Saved to gallery ✅',
      'saved_file': 'Saved to:',
      'already_saved': 'This chart is already saved.',
      'save_failed': 'Save failed.',
      'permission': 'Storage permission denied.',
      'share_failed': 'Share failed.',
      'font_size': 'Number size',
      'labels': 'Labels',
      'drops': 'RPM drops',
      'grid': 'Grid',
      'reset_view': 'Reset view',
      'busy': 'Preparing image…',
    },
  };

  static String t(String lang, String key) =>
      _d[lang]?[key] ?? _d['en']![key] ?? key;
}