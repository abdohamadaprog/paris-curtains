import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_palette.dart';
import 'package:flutter/services.dart';

import '../../../core/services/sync_status_service.dart';
import '../../../core/utils/responsive.dart';
import 'invoice_calculator.dart';
import 'invoice_order_presets.dart';

// ألوان صفحة ثوابت الحساب = نفس هوية الفاتورة نافي/دهب.
// محلية للصفحة فقط، ومفيش أي تعديل على AppPalette العامة.
const Color _kLuxGold = Color(0xFFD8AE65);
const Color _kLuxBg = Color(0xFF080D18);
const Color _kLuxBg2 = Color(0xFF111827);
const Color _kLuxSurface = Color(0xFF121B2E);
const Color _kLuxSurface2 = Color(0xFF18233A);
const Color _kLuxText = Color(0xFFF7F4EE);
const Color _kLuxText2 = Color(0xFFB9BAC3);
const Color _kLuxText3 = Color(0xFF858A98);

Color get _kBg => AppPalette.isDark ? _kLuxBg : AppPalette.bg;
Color get _kPanel => AppPalette.isDark ? _kLuxSurface : AppPalette.panel;
Color get _kInset => AppPalette.isDark ? _kLuxBg2 : AppPalette.inset;
Color get _kLine =>
    AppPalette.isDark ? _kLuxGold.withValues(alpha: 0.24) : AppPalette.line;
Color get _kGold => AppPalette.isDark ? _kLuxGold : const Color(0xFFA67C3A);
Color get _kMuted => AppPalette.isDark ? _kLuxText3 : AppPalette.muted;
Color get _kText => AppPalette.isDark ? _kLuxText : AppPalette.text;
Color get _kTextSoft => AppPalette.isDark ? _kLuxText2 : AppPalette.textSoft;
Color get _kGreen => AppPalette.green;
Color get _kRed =>
    AppPalette.isDark ? const Color(0xFFEF4444) : const Color(0xFFDC2626);

const double _kSettingsMaxWidth = Responsive.contentMaxWidth;

Widget _settingsFramed(Widget child) =>
    Responsive.center(child, maxWidth: _kSettingsMaxWidth);

Widget _settingsGoldRule() => SizedBox(
  height: 11,
  child: Stack(
    alignment: Alignment.center,
    children: [
      Container(
        height: 1.5,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.transparent,
              _kGold.withValues(alpha: 0.85),
              Colors.transparent,
            ],
          ),
        ),
      ),
      Transform.rotate(
        angle: 0.78,
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: _kGold,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      ),
    ],
  ),
);

// ============================================================================
// تخزين ثوابت الحساب (الأسعار العامة) في Firestore: settings/prices
// بنخزّن بس الأسعار اللي اتغيّرت عن الأصلية. أي سعر مش متغيّر بيرجع
// لقيمته في invoice_calculator.dart.
// ============================================================================
class PricesRepository {
  PricesRepository._();

  static DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.collection('settings').doc('prices');

  /// نسخة من الأسعار محفوظة على الجهاز نفسه. الهدف: لو فتحت التطبيق
  /// وإنت في مكان مفيش نت خالص، الأسعار اللي ظبطتها تفضل زي ما هي
  /// بدل ما التطبيق يرجع للأسعار الأصلية ويطلع فاتورة بأرقام غلط.
  static const String _prefsKey = 'price_overrides_v1';

  static bool _loaded = false; // الكاش المحلي اتحمّل
  static bool _serverSynced = false; // السيرفر رد في الجلسة دي

  /// أقصى وقت نستنى فيه السيرفر. بعد كده بنكمّل بأسعار الجهاز —
  /// الشغل في الميدان أهم من الاستنى.
  static const Duration _serverWait = Duration(milliseconds: 1500);
  static const Duration _serverWaitForce = Duration(seconds: 4);

  /// بتحمّل الأسعار العامة: الكاش المحلي فورًا، وبعدين السيرفر لو رد
  /// في وقت قصير. مبترميش خطأ أبدًا.
  static Future<void> ensureLoaded({bool force = false}) async {
    if (!_loaded) await _loadLocal();
    if (_serverSynced && !force) return;

    try {
      final snap = await _doc.get().timeout(
        force ? _serverWaitForce : _serverWait,
      );
      final overrides = _parse(snap.data());
      PriceOverrides.set(overrides);
      _serverSynced = true;
      _loaded = true;
      // تحديث نسخة الجهاز باللي جه من السيرفر
      unawaited(_saveLocal(overrides));
    } catch (e) {
      // مفيش نت أو السيرفر اتأخر: بنكمّل بآخر أسعار محفوظة على الجهاز
      debugPrint('Prices load failed: $e');
    }
  }

  /// حفظ ثوابت الحساب. بيتكتب على السيرفر (وبيتخزّن على الجهاز للأوفلاين)،
  /// وبيرجع `queued` لو مفيش نت — زي أي حفظ تاني في التطبيق.
  static Future<WriteOutcome> save(Map<String, double> overrides) async {
    PriceOverrides.set(overrides);
    _loaded = true;
    await _saveLocal(overrides);

    final outcome = await SyncStatus.instance.settle(
      _doc.set({
        'prices': overrides,
        'updated_at': FieldValue.serverTimestamp(),
      }),
    );
    if (outcome == WriteOutcome.synced) _serverSynced = true;
    return outcome;
  }

  // ============================ الكاش المحلي ============================

  static Future<void> _loadLocal() async {
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      PriceOverrides.set(_parse({'prices': decoded}));
    } catch (e) {
      debugPrint('Prices local load failed: $e');
    }
  }

  static Future<void> _saveLocal(Map<String, double> overrides) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(overrides));
    } catch (e) {
      debugPrint('Prices local save failed: $e');
    }
  }

  static Map<String, double> _parse(Map<String, dynamic>? data) {
    final raw = data?['prices'];
    final out = <String, double>{};
    if (raw is! Map) return out;
    final known = {for (final d in kPriceDefs) d.key: d.value};
    raw.forEach((k, v) {
      final key = k.toString();
      if (!known.containsKey(key)) return;
      if (v is! num) return;
      final n = v.toDouble();
      if (n.isNaN || n.isInfinite || n < 0) return;
      if (n == known[key]) return;
      out[key] = n;
    });
    return out;
  }

  /// للاختبارات بس: نرجّع الحالة كأن التطبيق اتفتح من جديد.
  @visibleForTesting
  static void resetForTest() {
    _loaded = false;
    _serverSynced = false;
    PriceOverrides.clear();
  }
}

// ============================================================================
// تقسيم الأسعار لمجموعات في الصفحة (أي سعر جديد يتضاف في kPriceDefs
// ومش مذكور هنا هيظهر تلقائيًا في مجموعة "أخرى")
// ============================================================================
class _Group {
  final String title;
  final IconData icon;
  final List<String> keys;
  const _Group(this.title, this.icon, this.keys);
}

const List<_Group> _kGroups = [
  _Group('الأقمشة', Icons.texture_rounded, [
    'fabric_linen',
    'fabric_velvet',
    'fabric_dak',
    'fabric_blackout3d',
    'fabric_blackout_sun',
  ]),
  _Group('الويفي والمسارات', Icons.straighten_rounded, [
    'track',
    'holder_wave',
    'holder_double',
    'wave_tape',
    'wave_prep',
    'kasrat',
  ]),
  _Group('الكبس والحلقات (الشقة)', Icons.radio_button_unchecked_rounded, [
    'pipe_press',
    'cantilever_forgia',
    'qamqam_forgia',
    'press_tape',
    'ring_unit',
    'press_drill',
    'rings_per_m_apartment',
  ]),
  _Group('البلكونة', Icons.balcony_rounded, [
    'balc_pipe',
    'balc_tape',
    'balc_avez',
    'balc_sew',
    'rings_per_m_balcony',
    'balc_install',
  ]),
  _Group('الخياطة والتركيب', Icons.content_cut_rounded, [
    'sew_light',
    'sew_heavy',
    'sew_blackout',
    'install_window',
    'kobsha',
    'transport',
  ]),
];

String _fmt(double v) {
  if (v == v.roundToDouble()) return v.toStringAsFixed(0);
  final s = v.toStringAsFixed(2);
  return s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

String _labelFor(String key) {
  for (final d in kPriceDefs) {
    if (d.key == key) return d.label;
  }
  return key;
}

double _originalPrice(String key) {
  for (final d in kPriceDefs) {
    if (d.key == key) return d.value;
  }
  return 0;
}

bool _sameList(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _sameDoubleMap(Map<String, double> a, Map<String, double> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (!b.containsKey(entry.key) || b[entry.key] != entry.value) return false;
  }
  return true;
}

bool _sameOrdersMap(Map<String, List<String>> a, Map<String, List<String>> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (!b.containsKey(entry.key) || !_sameList(entry.value, b[entry.key]!)) {
      return false;
    }
  }
  return true;
}

class PriceSettingsPage extends StatefulWidget {
  const PriceSettingsPage({super.key});

  @override
  State<PriceSettingsPage> createState() => _PriceSettingsPageState();
}

class _PriceSettingsPageState extends State<PriceSettingsPage> {
  final Map<String, TextEditingController> _ctrls = {};
  late Map<String, List<String>> _orders;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    for (final d in kPriceDefs) {
      _ctrls[d.key] = TextEditingController();
    }
    _orders = InvoiceOrderPresets.orders;
    _load();
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    await Future.wait([
      PricesRepository.ensureLoaded(force: true),
      InvoiceOrderPresets.ensureLoaded(force: true),
    ]);
    final current = defaultPrices();
    for (final d in kPriceDefs) {
      _ctrls[d.key]!.text = _fmt(current[d.key] ?? d.value);
    }
    if (!mounted) return;
    setState(() {
      _orders = InvoiceOrderPresets.orders;
      _loading = false;
    });
  }

  /// القيمة المكتوبة (أو null لو فاضية/غلط)
  double? _valueOf(String key) {
    final t = _ctrls[key]!.text.trim();
    if (t.isEmpty) return null;
    final n = double.tryParse(normalizeDigits(t));
    if (n == null || n.isNaN || n.isInfinite || n < 0) return null;
    return n;
  }

  bool get _hasInvalid => kPriceDefs.any((d) => _valueOf(d.key) == null);

  int get _priceChangedCount =>
      kPriceDefs.where((d) => (_valueOf(d.key) ?? d.value) != d.value).length;

  int get _orderChangedCount {
    var count = 0;
    for (final key in InvoiceOrderPresets.presetKeys) {
      if (_presetChanged(key)) count++;
    }
    return count;
  }

  bool _presetChanged(String key) {
    final def = InvoiceOrderPresets.defaultOrders[key] ?? const [];
    final cur = _orders[key] ?? const [];
    return !_sameList(def, cur);
  }

  bool _groupChanged(_Group g) => g.keys.any(
    (key) => (_valueOf(key) ?? _originalPrice(key)) != _originalPrice(key),
  );

  List<String> get _changedParts {
    final parts = <String>[];
    for (final g in _kGroups) {
      if (g.keys.isNotEmpty && _groupChanged(g)) parts.add(g.title);
    }
    for (final key in InvoiceOrderPresets.presetKeys) {
      if (_presetChanged(key)) {
        parts.add(InvoiceOrderPresets.presetLabels[key] ?? key);
      }
    }
    return parts;
  }

  Future<void> _save() async {
    if (_hasInvalid || _saving) return;
    setState(() => _saving = true);
    try {
      final overrides = <String, double>{};
      for (final d in kPriceDefs) {
        final v = _valueOf(d.key)!;
        if (v != d.value) overrides[d.key] = v;
      }
      // ما نكتبش الأسعار لو المستخدم غيّر الترتيب بس — عشان ما يتمسحش
      // أي override محفوظ. ولو رجّع الأسعار للأصلية بنكتب الخريطة الفاضية.
      final priceOutcome = _sameDoubleMap(overrides, PriceOverrides.values)
          ? WriteOutcome.synced
          : await PricesRepository.save(overrides);
      final orderOutcome = _sameOrdersMap(_orders, InvoiceOrderPresets.orders)
          ? WriteOutcome.synced
          : await InvoiceOrderPresets.save(_orders);
      final queued =
          priceOutcome == WriteOutcome.queued ||
          orderOutcome == WriteOutcome.queued;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            queued
                ? 'اتحفظت على الجهاز، وهتترفع لما النت يرجع ✨'
                : 'تم حفظ الأسعار والترتيب ✨',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: queued ? _kGold : _kGreen,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('Prices save failed: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'تعذّر الحفظ. اتأكد من النت والصلاحيات وجرّب تاني',
            textAlign: TextAlign.center,
          ),
          backgroundColor: _kRed,
        ),
      );
    }
  }

  Future<void> _resetAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _kPanel,
          title: Text(
            'إرجاع كل الأسعار والترتيب للأصلي؟',
            style: TextStyle(color: _kText, fontSize: 16),
          ),
          content: Text(
            'هيرجّع كل الخانات والترتيب للأصلية في التطبيق. '
            'مش هيتحفظ غير لما تدوس "حفظ".',
            style: TextStyle(color: _kTextSoft, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('إلغاء', style: TextStyle(color: _kMuted)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('إرجاع', style: TextStyle(color: _kGold)),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    for (final d in kPriceDefs) {
      _ctrls[d.key]!.text = _fmt(d.value);
    }
    setState(() {
      _orders = {
        for (final key in InvoiceOrderPresets.presetKeys)
          key: List<String>.from(
            InvoiceOrderPresets.defaultOrders[key] ?? const [],
          ),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // يعيد البناء عند تغيير الثيم
    final defsByKey = {for (final d in kPriceDefs) d.key: d};
    final grouped = <String>{for (final g in _kGroups) ...g.keys};
    final others = kPriceDefs
        .where((d) => !grouped.contains(d.key))
        .map((d) => d.key)
        .toList();

    final groups = <_Group>[
      for (final g in _kGroups)
        _Group(g.title, g.icon, g.keys.where(defsByKey.containsKey).toList()),
      if (others.isNotEmpty) _Group('أخرى', Icons.more_horiz_rounded, others),
    ];

    final changed = _priceChangedCount + _orderChangedCount;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _kBg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: _kTextSoft),
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: AppPalette.isDark
                    ? const [_kLuxSurface2, _kLuxBg2, _kLuxBg]
                    : const [
                        Color(0xFFFBF5E8),
                        Color(0xFFF4EDDC),
                        Color(0xFFEFE6D2),
                      ],
                stops: const [0.0, 0.58, 1.0],
              ),
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(color: _kGold.withValues(alpha: 0.28), height: 1),
          ),
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.rotate(
                  angle: 0.78,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _kGold.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'ثوابت الحساب',
                  style: TextStyle(
                    fontFamily: 'Aref Ruqaa',
                    fontWeight: FontWeight.bold,
                    fontSize: 19,
                    color: _kGold,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(width: 8),
                Transform.rotate(
                  angle: 0.78,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _kGold.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'إرجاع الأسعار والترتيب للأصلي',
              icon: Icon(Icons.restart_alt_rounded, color: _kTextSoft),
              onPressed: _loading ? null : _resetAll,
            ),
          ],
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: _kGold))
            : SafeArea(
                top: false,
                child: _settingsFramed(
                  Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                          children: [
                            _infoBanner(),
                            const SizedBox(height: 16),
                            _settingsGoldRule(),
                            const SizedBox(height: 6),
                            _orderSection(),
                            for (final g in groups)
                              if (g.keys.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                _settingsGoldRule(),
                                const SizedBox(height: 6),
                                _groupHeader(g, changed: _groupChanged(g)),
                                const SizedBox(height: 8),
                                Container(
                                  decoration: BoxDecoration(
                                    color: _kPanel,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: _kLine),
                                  ),
                                  child: Column(
                                    children: [
                                      for (
                                        int i = 0;
                                        i < g.keys.length;
                                        i++
                                      ) ...[
                                        if (i > 0)
                                          Divider(height: 1, color: _kLine),
                                        _row(defsByKey[g.keys[i]]!),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                          ],
                        ),
                      ),
                      _bottomBar(changed),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _infoBanner() {
    final parts = _changedParts;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _kGold.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kGold.withValues(alpha: 0.38)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: _kGold, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'دي الأسعار والترتيب لأي شغل جديد. اللي اتحفظ قبل كده '
                  'بيفضل على حاله. اضغط على الرقم، هيظهر محدد من أوله '
                  'فاكتب الجديد على طول، ومع كل قسم فيه علامة «معدّل» لو '
                  'اتغيّر.',
                  style: TextStyle(
                    color: _kTextSoft,
                    fontSize: 12.5,
                    height: 1.6,
                  ),
                ),
                if (parts.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'التعديلات في: ${parts.join(' • ')}',
                      style: TextStyle(
                        color: _kGold,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupHeader(_Group g, {bool changed = false}) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: _kGold.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: _kGold.withValues(alpha: 0.40)),
          ),
          child: Icon(g.icon, color: _kGold, size: 18),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              g.title,
              style: TextStyle(
                color: _kGold,
                fontWeight: FontWeight.w900,
                fontSize: 14.5,
              ),
            ),
          ),
        ),
        if (changed)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: _kGold.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: _kGold.withValues(alpha: 0.45)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: _kGold,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  'معدّل',
                  style: TextStyle(
                    color: _kGold,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _orderSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _groupHeader(
          const _Group('ترتيب بنود الفاتورة', Icons.swap_vert_rounded, []),
          changed: _orderChangedCount > 0,
        ),
        const SizedBox(height: 8),
        DefaultTabController(
          length: InvoiceOrderPresets.presetKeys.length,
          child: Container(
            decoration: BoxDecoration(
              color: _kPanel,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _kLine),
            ),
            child: Column(
              children: [
                TabBar(
                  isScrollable: true,
                  tabs: [
                    for (final key in InvoiceOrderPresets.presetKeys)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              InvoiceOrderPresets.presetLabels[key] ?? key,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (_presetChanged(key)) ...[
                              const SizedBox(width: 5),
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: _kGold,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                  labelColor: _kGold,
                  unselectedLabelColor: _kMuted,
                  indicatorColor: _kGold,
                  indicatorWeight: 2,
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 330,
                  child: TabBarView(
                    children: [
                      for (final key in InvoiceOrderPresets.presetKeys)
                        _OrderPresetList(
                          preset: key,
                          keys: _orders[key] ?? const [],
                          onChanged: (next) {
                            setState(() {
                              _orders = {
                                ..._orders,
                                key: List<String>.from(next),
                              };
                            });
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(PriceDef d) {
    final ctrl = _ctrls[d.key]!;
    final value = _valueOf(d.key);
    final invalid = value == null;
    final modified = !invalid && value != d.value;

    return Tooltip(
      message: 'الوحدة: ${d.unit}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    d.label,
                    style: TextStyle(
                      color: _kText,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (modified)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'الأصلي: ${_fmt(d.value)}',
                        style: TextStyle(color: _kGold, fontSize: 10.5),
                      ),
                    ),
                ],
              ),
            ),
            if (modified)
              IconButton(
                tooltip: 'رجّع الأصلي',
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.undo_rounded, color: _kGold, size: 18),
                onPressed: () {
                  ctrl.text = _fmt(d.value);
                  setState(() {});
                },
              ),
            const SizedBox(width: 6),
            SizedBox(
              width: 96,
              child: TextField(
                controller: ctrl,
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫]')),
                ],
                onTap: () => ctrl.selection = TextSelection(
                  baseOffset: 0,
                  extentOffset: ctrl.text.length,
                ),
                onChanged: (_) => setState(() {}),
                onEditingComplete: () => FocusScope.of(context).unfocus(),
                style: TextStyle(
                  color: _kGold,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: _kInset,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                    borderSide: BorderSide(
                      color: invalid ? _kRed : (modified ? _kGold : _kLine),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                    borderSide: BorderSide(color: invalid ? _kRed : _kGold),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar(int changed) {
    final invalid = _hasInvalid;
    final priceChanged = _priceChangedCount;
    final orderChanged = _orderChangedCount;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: _kPanel,
          border: Border(top: BorderSide(color: _kLine)),
        ),
        child: Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  invalid
                      ? 'فيه خانة فاضية أو رقمها غلط'
                      : (changed == 0
                            ? 'مفيش تعديلات عن الأسعار الأصلية'
                            : '$priceChanged سعر • $orderChanged ترتيب'),
                  style: TextStyle(
                    color: invalid ? _kRed : _kTextSoft,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton.icon(
              onPressed: (invalid || _saving) ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: _kGold,
                foregroundColor: _kLuxBg,
                disabledBackgroundColor: _kLine,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _kLuxBg,
                      ),
                    )
                  : const Icon(Icons.save_rounded, size: 18),
              label: Text(
                _saving ? 'جاري الحفظ' : 'حفظ',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// ترتيب نظام واحد (ويفي / دابل / كبس / بلكونة): سحب + إضافة وشيل بنود.
// ============================================================================

class _OrderPresetList extends StatefulWidget {
  const _OrderPresetList({
    required this.preset,
    required this.keys,
    required this.onChanged,
  });

  final String preset;
  final List<String> keys;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_OrderPresetList> createState() => _OrderPresetListState();
}

class _OrderPresetListState extends State<_OrderPresetList> {
  late List<String> _keys;

  @override
  void initState() {
    super.initState();
    _keys = List<String>.from(widget.keys);
  }

  @override
  void didUpdateWidget(covariant _OrderPresetList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.preset != oldWidget.preset ||
        !_sameList(oldWidget.keys, widget.keys)) {
      _keys = List<String>.from(widget.keys);
    }
  }

  void _notify() => widget.onChanged(List<String>.from(_keys));

  void _move(int oldIndex, int newIndex) {
    if (newIndex < 0 || newIndex >= _keys.length) return;
    setState(() {
      final key = _keys.removeAt(oldIndex);
      _keys.insert(newIndex, key);
    });
    _notify();
  }

  void _removeAt(int index) {
    if (_keys.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'لازم بند واحد على الأقل في كل نظام',
            textAlign: TextAlign.center,
          ),
        ),
      );
      return;
    }
    setState(() => _keys.removeAt(index));
    _notify();
  }

  Future<void> _openAddSheet() async {
    final available = InvoiceOrderPresets.allKeys
        .where((key) => !_keys.contains(key))
        .toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'كل البنود موجودة بالفعل في النظام ده',
            textAlign: TextAlign.center,
          ),
        ),
      );
      return;
    }

    final filterCtrl = TextEditingController();
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _kPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            final query = filterCtrl.text.trim().toLowerCase();
            final list = available
                .where(
                  (key) =>
                      _labelFor(key).toLowerCase().contains(query) ||
                      key.toLowerCase().contains(query),
                )
                .toList();
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(ctx).bottom,
                ),
                child: SizedBox(
                  height: MediaQuery.of(ctx).size.height * 0.62,
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _kLine,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          controller: filterCtrl,
                          onChanged: (_) => setSheet(() {}),
                          style: TextStyle(color: _kText),
                          decoration: InputDecoration(
                            hintText: 'دور على بند…',
                            hintStyle: TextStyle(color: _kMuted),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: _kGold,
                            ),
                            filled: true,
                            fillColor: _kInset,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: _kLine),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: list.isEmpty
                            ? Center(
                                child: Text(
                                  'مفيش بند بالاسم ده',
                                  style: TextStyle(color: _kMuted),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  0,
                                  12,
                                  12,
                                ),
                                itemCount: list.length,
                                separatorBuilder: (_, _) =>
                                    Divider(height: 1, color: _kLine),
                                itemBuilder: (_, i) {
                                  final key = list[i];
                                  return ListTile(
                                    dense: true,
                                    title: Text(
                                      _labelFor(key),
                                      style: TextStyle(
                                        color: _kText,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    trailing: Icon(
                                      Icons.add_circle_outline_rounded,
                                      color: _kGold,
                                      size: 20,
                                    ),
                                    onTap: () => Navigator.of(ctx).pop(key),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _keys.add(picked));
    _notify();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ReorderableListView.builder(
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 4),
            itemCount: _keys.length,
            onReorderItem: _move,
            proxyDecorator: (child, _, _) =>
                Material(color: Colors.transparent, child: child),
            itemBuilder: (_, i) {
              final key = _keys[i];
              return Container(
                key: ValueKey('order-${widget.preset}-$key'),
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsetsDirectional.fromSTEB(4, 7, 6, 7),
                decoration: BoxDecoration(
                  color: _kInset,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: _kGold.withValues(alpha: 0.26)),
                ),
                child: Row(
                  children: [
                    ReorderableDragStartListener(
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          Icons.drag_indicator_rounded,
                          color: _kMuted,
                          size: 20,
                        ),
                      ),
                    ),
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _kGold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: _kGold.withValues(alpha: 0.40),
                        ),
                      ),
                      child: Text(
                        '$i',
                        style: TextStyle(
                          color: _kGold,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          _labelFor(key),
                          style: TextStyle(
                            color: _kText,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'شيل البند من النظام ده',
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(),
                      icon: Icon(Icons.close_rounded, color: _kMuted, size: 18),
                      onPressed: () => _removeAt(i),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 2, 10, 8),
          child: OutlinedButton.icon(
            onPressed: _openAddSheet,
            style: OutlinedButton.styleFrom(
              foregroundColor: _kGold,
              side: BorderSide(color: _kGold.withValues(alpha: 0.45)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text(
              'إضافة بند',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}
