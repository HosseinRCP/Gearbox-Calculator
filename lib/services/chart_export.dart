import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ExportStatus { saved, alreadySaved, denied, failed }

class ExportResult {
  const ExportResult(this.status, {this.path});
  final ExportStatus status;
  final String? path;
}

/// رندر، ذخیره‌سازی بدون تکرار و اشتراک‌گذاری تصویر نمودار
class ChartExport {
  static const String _kSaved = 'saved_chart_signatures';
  static const String _album = 'Gearbox Calculator';
  static const int _maxSaved = 300;

  /// نقاشی را به PNG با ابعاد دلخواه تبدیل می‌کند
  static Future<Uint8List> render(
    CustomPainter painter,
    Size size,
    Color background,
  ) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    painter.paint(canvas, size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      size.width.round(),
      size.height.round(),
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    image.dispose();
    if (data == null) {
      throw StateError('PNG encoding failed');
    }
    return data.buffer.asUint8List();
  }

  /// اثر انگشت محتوا؛ نمودار یکسان دوباره ذخیره نمی‌شود
  static String signature(Uint8List bytes) {
    int h = 0x811c9dc5;
    for (int i = 0; i < bytes.length; i++) {
      h ^= bytes[i];
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return '${bytes.length}_${h.toRadixString(16)}';
  }

  static Future<bool> _isSaved(String sig) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_kSaved) ?? const []).contains(sig);
  }

  static Future<void> _markSaved(String sig) async {
    final prefs = await SharedPreferences.getInstance();
    final list = List<String>.from(prefs.getStringList(_kSaved) ?? const []);
    list.remove(sig);
    list.add(sig);
    while (list.length > _maxSaved) {
      list.removeAt(0);
    }
    await prefs.setStringList(_kSaved, list);
  }

  /// ذخیره مستقیم در گالری (موبایل) یا پوشه تصاویر (دسکتاپ)
  static Future<ExportResult> save(Uint8List bytes) async {
    final sig = signature(bytes);
    if (await _isSaved(sig)) {
      return const ExportResult(ExportStatus.alreadySaved);
    }

    try {
      if (Platform.isAndroid || Platform.isIOS) {
        if (!await Gal.hasAccess()) {
          final granted = await Gal.requestAccess();
          if (!granted) return const ExportResult(ExportStatus.denied);
        }
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/gearbox_chart_$sig.png');
        if (!await file.exists()) await file.writeAsBytes(bytes, flush: true);
        await Gal.putImage(file.path, album: _album);
        await _markSaved(sig);
        return const ExportResult(ExportStatus.saved);
      }

      // دسکتاپ: پوشه دانلود / تصاویر کاربر
      Directory? base;
      try {
        base = await getDownloadsDirectory();
      } catch (_) {
        base = null;
      }
      base ??= await getApplicationDocumentsDirectory();
      final folder = Directory('${base.path}/GearboxCalculator');
      if (!await folder.exists()) await folder.create(recursive: true);
      final file = File('${folder.path}/gearbox_chart_$sig.png');
      if (await file.exists()) {
        await _markSaved(sig);
        return ExportResult(ExportStatus.alreadySaved, path: file.path);
      }
      await file.writeAsBytes(bytes, flush: true);
      await _markSaved(sig);
      return ExportResult(ExportStatus.saved, path: file.path);
    } on GalException catch (e) {
      if (e.type == GalExceptionType.accessDenied) {
        return const ExportResult(ExportStatus.denied);
      }
      return const ExportResult(ExportStatus.failed);
    } catch (_) {
      return const ExportResult(ExportStatus.failed);
    }
  }

  /// اشتراک‌گذاری بدون ذخیره در گالری
  static Future<ExportResult> share(Uint8List bytes, String text) async {
    try {
      final sig = signature(bytes);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/gearbox_share_$sig.png');
      if (!await file.exists()) await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles([XFile(file.path)], text: text);
      return ExportResult(ExportStatus.saved, path: file.path);
    } catch (_) {
      return const ExportResult(ExportStatus.failed);
    }
  }
}