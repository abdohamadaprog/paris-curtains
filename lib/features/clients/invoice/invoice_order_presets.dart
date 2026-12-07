import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/sync_status_service.dart';
import 'invoice_calculator.dart';

// ============================================================================
// ترتيب بنود الفاتورة «عام» — بيتضبط من صفحة ثوابت الحساب، وبيتحفظ في
// public_config/invoice_order (القواعد الحالية بتسمح بأي حقول جوه public_config
// للأدمن، فمفيش تغيير في firestore.rules).
//
// الفواتير اللي اتحفظت قبل كده ليها ترتيبها الخاص جوه مستند العميل، فالترتيب
// العام الجديد ما بيغيّرش فاتورة قديمة — الشغل الجديد بس هو اللي بياخده.
// ============================================================================

class InvoiceOrderPresets {
  InvoiceOrderPresets._();

  static DocumentReference<Map<String, dynamic>> get _doc => FirebaseFirestore
      .instance
      .collection('public_config')
      .doc('invoice_order');

  static const String _prefsKey = 'invoice_order_presets_v1';

  static const Duration _serverWait = Duration(milliseconds: 1500);
  static const Duration _serverWaitForce = Duration(seconds: 4);

  static bool _loaded = false;
  static bool _serverSynced = false;
  static Map<String, List<String>> _values = {};

  /// مفاتيح الأنظمة زي ما بنكتبها في واجهة ثوابت الحساب.
  static const String wave = 'wave';
  static const String doubleWave = 'double_wave';
  static const String press = 'press';
  static const String balcony = 'balcony';

  static const List<String> presetKeys = [wave, doubleWave, press, balcony];

  static const Map<String, String> presetLabels = {
    wave: 'ويفي فقط',
    doubleWave: 'دابل ويفي',
    press: 'كبس ومواسير',
    balcony: 'البلكونة',
  };

  /// الترتيب الأصلي: قماش first بعدين إكسسوارات، وبعدين خياطة وتركيب.
  /// أي بند مش موجود في القائمة بيتحط في آخره (مفيش بند بيختفي).
  static const Map<String, List<String>> defaultOrders = {
    wave: [
      'fabric_linen',
      'fabric_velvet',
      'fabric_blackout3d',
      'fabric_blackout_sun',
      'track',
      'holder_wave',
      'wave_tape',
      'wave_prep',
      'kasrat',
      'sew_light',
      'sew_heavy',
      'sew_blackout',
      'install_window',
      'kobsha',
    ],
    doubleWave: [
      'fabric_linen',
      'fabric_velvet',
      'fabric_blackout3d',
      'fabric_blackout_sun',
      'track',
      'holder_double',
      'wave_tape',
      'wave_prep',
      'kasrat',
      'sew_light',
      'sew_heavy',
      'sew_blackout',
      'install_window',
      'kobsha',
    ],
    press: [
      'fabric_linen',
      'fabric_velvet',
      'fabric_blackout3d',
      'fabric_blackout_sun',
      'pipe_press',
      'cantilever_forgia',
      'qamqam_forgia',
      'press_tape',
      'ring_unit',
      'press_drill',
      'sew_light',
      'sew_heavy',
      'sew_blackout',
      'install_window',
      // كوبشة مش جزء من نظام الكبس/الحلقات. لو احتاجها المستخدم يضيفها.
    ],
    balcony: [
      'fabric_dak',
      'fabric_blackout3d',
      'fabric_blackout_sun',
      'balc_pipe',
      'balc_tape',
      'ring_unit',
      'press_drill',
      'balc_avez',
      'balc_sew',
      'balc_install',
    ],
  };

  static Set<String> get _knownKeys => {for (final d in kPriceDefs) d.key};

  /// كل البنود المتاحة للاختيار داخل أي نظام.
  static List<String> get allKeys => [for (final d in kPriceDefs) d.key];

  /// نسخة كاملة: الأصلي + أي ترتيب محفوظ. النسخة الناتجة قابلة للتعديل。
  static Map<String, List<String>> get orders => {
    for (final key in presetKeys)
      key: List<String>.from(_values[key] ?? defaultOrders[key] ?? const []),
  };

  static List<String> keysFor(String preset) =>
      List<String>.from(_values[preset] ?? defaultOrders[preset] ?? const []);

  /// نظام الشقة من مقاسات العميل: كبس > دابل > ويفي (لو فيه أكتر من نظام).
  static String systemForWindows(List<WindowSpec> windows) {
    final active = windows.where((w) => w.enabled && w.width > 0);
    if (active.any((w) => w.curtainType == 'press')) return press;
    if (active.any((w) => w.curtainType == 'double_wave')) return doubleWave;
    return wave;
  }

  static Future<void> ensureLoaded({bool force = false}) async {
    if (!_loaded) await _loadLocal();
    if (_serverSynced && !force) return;

    try {
      final snap = await _doc.get().timeout(
        force ? _serverWaitForce : _serverWait,
      );
      _values = _parse(snap.data());
      _serverSynced = true;
      _loaded = true;
      unawaited(_saveLocal(_values));
    } catch (e) {
      debugPrint('Invoice order load failed: $e');
    }
  }

  static Future<WriteOutcome> save(Map<String, List<String>> values) async {
    final clean = _sanitize(values);
    _values = clean;
    _loaded = true;
    await _saveLocal(clean);

    final outcome = await SyncStatus.instance.settle(
      _doc.set({'orders': clean, 'updated_at': FieldValue.serverTimestamp()}),
    );
    if (outcome == WriteOutcome.synced) _serverSynced = true;
    return outcome;
  }

  static Future<void> _loadLocal() async {
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      _values = _parse({'orders': decoded});
    } catch (e) {
      debugPrint('Invoice order local load failed: $e');
    }
  }

  static Future<void> _saveLocal(Map<String, List<String>> values) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(values));
    } catch (e) {
      debugPrint('Invoice order local save failed: $e');
    }
  }

  static Map<String, List<String>> _parse(Map<String, dynamic>? data) {
    final raw = data?['orders'];
    if (raw is! Map) return {};
    final out = <String, List<String>>{};
    final known = _knownKeys;
    for (final key in presetKeys) {
      final list = raw[key];
      if (list is! List) continue;
      final cleaned = <String>[];
      for (final item in list) {
        final k = item.toString();
        if (!known.contains(k) || cleaned.contains(k)) continue;
        cleaned.add(k);
      }
      if (cleaned.isNotEmpty) out[key] = cleaned;
    }
    return out;
  }

  static Map<String, List<String>> _sanitize(Map<String, List<String>> values) {
    final out = <String, List<String>>{};
    final known = _knownKeys;
    for (final key in presetKeys) {
      final list = values[key] ?? defaultOrders[key] ?? const [];
      final cleaned = <String>[];
      for (final k in list) {
        if (!known.contains(k) || cleaned.contains(k)) continue;
        cleaned.add(k);
      }
      out[key] = cleaned.isEmpty
          ? List<String>.from(defaultOrders[key] ?? const [])
          : cleaned;
    }
    return out;
  }

  /// للاختبارات بس.
  @visibleForTesting
  static void resetForTest() {
    _loaded = false;
    _serverSynced = false;
    _values = {};
  }
}
