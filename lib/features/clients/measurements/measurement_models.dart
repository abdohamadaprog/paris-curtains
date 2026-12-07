part of 'paris_client_measurements_page.dart';

// ============================================================================
// دوال التنسيق والأرقام العربية
// ============================================================================
String _toArabic(dynamic value) {
  if (value == null) return '';
  const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  var result = value.toString();
  for (int i = 0; i < 10; i++) {
    result = result.replaceAll(english[i], arabic[i]);
  }
  return result;
}

String _fmt(double val) {
  if (val == val.roundToDouble()) return val.toInt().toString();
  return val
      .toStringAsFixed(2)
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
}

String _fmtAr(double val) => _toArabic(_fmt(val));

/// تقريب أمتار القماش لأعلى لأقرب متر كامل (نفس قاعدة الفاتورة).
int _ceilMeters(double v) {
  if (v <= 0 || v.isNaN || v.isInfinite) return 0;
  return ((v * 100).round() / 100).ceil();
}

// ============================================================================
// نماذج البيانات والحسابات الهندسية الدقيقة
// ============================================================================

class _Measurement {
  static int _counter = 0;
  final int id = ++_counter;

  final TextEditingController name = TextEditingController(text: 'شباك');
  final TextEditingController width = TextEditingController(text: '3.00');
  final TextEditingController height = TextEditingController(text: '2.95');
  final TextEditingController wheels = TextEditingController();

  _WorkMethod method = _WorkMethod.wave;
  _CeilingType ceiling = _CeilingType.kaboli;
  int velvetSides = 2;
  int lightLayers = 1;
  int lightSides = 2;
  bool enabled = true;

  // ===== استثناءات القماش (اختيارية) =====
  // كل قيمة null = القاعدة الافتراضية (عرض الشباك + النسبة حسب الطراز).
  // أي قيمة مش null = استثناء صريح بيتحفظ ويتنقل للفاتورة وصورة المقاسات.
  bool heavyEnabled = true;
  double? heavyWidthOverride;
  double? heavyRatioOverride;
  double? lightWidthOverride;
  double? lightRatioOverride;
  bool blackoutEnabled = false;
  String blackoutType = 'fabric_blackout3d';
  double? blackoutWidthOverride;
  double? blackoutRatioOverride;

  double get baseWidth => toDouble(width.text);
  bool get hasLight => lightLayers > 0;

  double get heavyWidth => heavyWidthOverride ?? baseWidth;
  double get lightWidth => lightWidthOverride ?? baseWidth;
  double get blackoutWidth => blackoutWidthOverride ?? baseWidth;

  double get defaultHeavyRatio => method == _WorkMethod.press ? 2.5 : 3.0;
  double get defaultLightRatio => method == _WorkMethod.doubleWave ? 3.0 : 2.0;

  double get heavyRatio => heavyRatioOverride ?? defaultHeavyRatio;
  double get lightRatio => lightRatioOverride ?? defaultLightRatio;
  double get blackoutRatio => blackoutRatioOverride ?? 1.0;

  /// ملخص مقروء للاستثناءات (بيظهر في صورة المقاسات والكارت).
  String get exceptionSummary {
    final parts = <String>[];
    if (!heavyEnabled) parts.add('بدون ثقيل');
    if (heavyEnabled &&
        (heavyWidthOverride != null || heavyRatioOverride != null)) {
      parts.add('ثقيل ${_fmtAr(heavyWidth)}×${_fmtAr(heavyRatio)}');
    }
    if (hasLight &&
        (lightWidthOverride != null || lightRatioOverride != null)) {
      parts.add('خفيف ${_fmtAr(lightWidth)}×${_fmtAr(lightRatio)}');
    }
    if (blackoutEnabled) {
      parts.add('بلاك أوت ${_fmtAr(blackoutWidth)}×${_fmtAr(blackoutRatio)}');
    }
    return parts.isEmpty ? '' : 'استثناء: ${parts.join(' • ')}';
  }

  /// هل فيه أي استثناء شغّال على المقاس ده؟
  bool get hasException =>
      !heavyEnabled ||
      blackoutEnabled ||
      heavyWidthOverride != null ||
      lightWidthOverride != null ||
      blackoutWidthOverride != null ||
      heavyRatioOverride != null ||
      lightRatioOverride != null ||
      blackoutRatioOverride != null;

  _Calculation get calculation {
    final h = toDouble(height.text);

    // عرض كل طبقة: الافتراضي = عرض الشباك، أو الاستثناء لو موجود.
    final hw = heavyEnabled ? heavyWidth : 0.0;
    final lw = hasLight ? lightWidth : 0.0;
    final bw = blackoutEnabled ? blackoutWidth : 0.0;

    // خصومات الارتفاع بالسنتيمتر بناءً على السقف ونوع التعليق
    double heavyOffset = 0;
    double lightOffset = 0;

    if (method == _WorkMethod.press) {
      heavyOffset = .03; // +3 سم
      lightOffset = .02; // +2 سم
    } else if (method == _WorkMethod.wave && ceiling == _CeilingType.kaboli) {
      heavyOffset = -.01; // -1 سم
      lightOffset = -.04; // -4 سم
    } else if (method == _WorkMethod.wave &&
        ceiling == _CeilingType.curtainBox) {
      heavyOffset = 0;
      lightOffset = -.04; // -4 سم
    } else if (method == _WorkMethod.doubleWave &&
        ceiling == _CeilingType.kaboli) {
      heavyOffset = -.01; // -1 سم
      lightOffset = -.02; // -2 سم
    } else if (method == _WorkMethod.doubleWave &&
        ceiling == _CeilingType.curtainBox) {
      heavyOffset = .01; // +1 سم
      lightOffset = 0;
    }

    // ===== حساب العجل والقماش (ويفي / دابل ويفي) =====
    final isWave = method != _WorkMethod.press;
    var heavySides = 1;
    var heavyWheels = 0;
    var lightWheels = 0;

    if (isWave) {
      final manual = manualWheels;

      // العجل التلقائي لعرض معين (نفس القاعدة القديمة بالحرف)
      int autoWheelsFor(double width) {
        final sides = _sidesForWidth(width);
        return sides == 2 ? 2 * wheelsForSide(width / 2) : wheelsForSide(width);
      }

      // الرقم اليدوي لازم يبقى زوجي، ولو جنبين لازم يتقسم على 2 زوجي
      int manualWheelsFor(double width) {
        final step = _sidesForWidth(width) == 2 ? 4 : 2;
        return ((manual! + step - 1) ~/ step) * step;
      }

      if (hw > 0) {
        heavySides = _sidesForWidth(hw);
        heavyWheels = manual != null ? manualWheelsFor(hw) : autoWheelsFor(hw);
      }
      if (lw > 0) {
        if (manual != null && !heavyEnabled) {
          // الثقيل متلغي: الرقم اليدوي بيتطبق على الخفيف
          lightWheels = manualWheelsFor(lw);
        } else if (manual != null && (lw - hw).abs() < 0.001) {
          lightWheels = heavyWheels;
        } else {
          lightWheels = autoWheelsFor(lw);
        }
      }
    }

    // القماش: عرض الطبقة × نسبتها (النسبة الافتراضية حسب الطراز).
    final heavyMeters = hw > 0 ? (hw * heavyRatio) : 0.0;
    final lightMeters = lw > 0 ? (lw * lightRatio) : 0.0;
    // البلاك أوت: عرض × 1 (أو نسبة مخصصة) مقرّب لأعلى لكل شباك على حدة.
    final blackoutMeters = bw > 0
        ? _ceilMeters(bw * blackoutRatio).toDouble()
        : 0.0;

    // شريط العجل: عرض × ١٫٣٣ — حساب ورشة (تنبيه للمقاس) فقط،
    // ومش داخل في الفاتورة خالص. الفاتورة بتحسب "شريط ويفي" = أمتار القماش.
    final heavyTape = hw > 0 ? (hw * 1.33) : 0.0;
    final lightTape = lw > 0 ? (lw * 1.33) : 0.0;

    return _Calculation(
      heavyMeters: heavyMeters,
      lightMeters: lightMeters,
      blackoutMeters: blackoutMeters,
      heavyHeight: h > 0 ? (h + heavyOffset) : 0,
      lightHeight: (lw > 0 && h > 0) ? (h + lightOffset) : 0,
      blackoutHeight: (bw > 0 && h > 0)
          ? (h + (lw > 0 ? lightOffset : heavyOffset))
          : 0,
      heavyWheels: heavyWheels,
      lightWheels: lightWheels,
      heavySides: heavySides,
      wheelsFabricMeters:
          (heavyEnabled ? heavyWheels : lightWheels) * _fabricPerWheel,
      heavyTapeMeters: heavyTape,
      lightTapeMeters: lightTape,
      heavyWidth: hw,
      lightWidth: lw,
      blackoutWidth: bw,
      heavyRatio: heavyRatio,
      lightRatio: lightRatio,
      blackoutRatio: blackoutRatio,
      hasBlackout: bw > 0,
      heavyEnabled: heavyEnabled,
      lightEnabled: lw > 0,
    );
  }

  // متر القماش لكل عجلة (سر المهنة: بيظهر في سطر العجل بس)
  static const double _fabricPerWheel = 0.148;

  // العدد اليدوي للعجل (لو الحقل فاضي أو غلط بيرجع null ويشتغل الحساب التلقائي)
  int? get manualWheels {
    final v = int.tryParse(_normalizeDigits(wheels.text));
    return (v != null && v > 0) ? v : null;
  }

  // المقاس من 2 متر فما فوق بيتقسم جنبين
  static int _sidesForWidth(double w) => (w * 100).round() >= 200 ? 2 : 1;

  // جدول العجل لجنب واحد: حتى 1.00م = 18، حتى 1.20م = 20، وبعد كده +2 عجلة كل 10 سم
  static int wheelsForSide(double side) {
    final cm = (side * 100).round();
    if (cm <= 100) return 18;
    if (cm <= 120) return 20;
    return 20 + 2 * ((cm - 120 + 9) ~/ 10);
  }

  static String _normalizeDigits(String val) => val
      .replaceAll('٠', '0')
      .replaceAll('١', '1')
      .replaceAll('٢', '2')
      .replaceAll('٣', '3')
      .replaceAll('٤', '4')
      .replaceAll('٥', '5')
      .replaceAll('٦', '6')
      .replaceAll('٧', '7')
      .replaceAll('٨', '8')
      .replaceAll('٩', '9')
      .trim();

  static double toDouble(String val) {
    var clean = val
        .replaceAll('٠', '0')
        .replaceAll('١', '1')
        .replaceAll('٢', '2')
        .replaceAll('٣', '3')
        .replaceAll('٤', '4')
        .replaceAll('٥', '5')
        .replaceAll('٦', '6')
        .replaceAll('٧', '7')
        .replaceAll('٨', '8')
        .replaceAll('٩', '9')
        .replaceAll('،', '.')
        .replaceAll('٫', '.')
        .replaceAll(',', '.')
        .trim();
    return double.tryParse(clean) ?? 0.0;
  }

  void dispose() {
    name.dispose();
    width.dispose();
    height.dispose();
    wheels.dispose();
  }
}

// ============================================================================
// نموذج كارت البلكونة المطور (يدعم عدد أضلاع متغير + رسم حر/تقسيم أفيز)
// ============================================================================

// ترميز/فك ترميز حقول البلكونة بصيغة متوافقة مع Firestore (بدون Nested Arrays)
// مع دعم قراءة الصيغ القديمة (مصفوفات داخل مصفوفات) عشان البيانات المحفوظة سابقًا.
List<Map<String, double>>? _encodeShapePoints(List<Offset>? pts) => pts == null
    ? null
    : pts
          .map((p) => <String, double>{'x': p.dx, 'y': p.dy})
          .toList(growable: false);

List<Offset>? _decodeShapePoints(dynamic raw) {
  if (raw is! List) return null;
  final pts = <Offset>[];
  for (final e in raw) {
    if (e is List && e.length >= 2) {
      final x = (e[0] as num?)?.toDouble();
      final y = (e[1] as num?)?.toDouble();
      if (x != null && y != null) pts.add(Offset(x, y));
    } else if (e is Map) {
      final x = e['x'] ?? e['dx'];
      final y = e['y'] ?? e['dy'];
      if (x is num && y is num) {
        pts.add(Offset(x.toDouble(), y.toDouble()));
      }
    }
  }
  return pts;
}

List<dynamic>? _encodeSideSplits(List<List<double>?>? splits) => splits == null
    ? null
    : splits
          .map(
            (e) =>
                e == null ? null : <String, dynamic>{'v': List<double>.from(e)},
          )
          .toList(growable: false);

List<List<double>?>? _decodeSideSplits(dynamic raw) {
  if (raw is! List) return null;
  return raw.map<List<double>?>((e) {
    if (e == null) return null;
    final list = e is Map ? (e['v'] ?? e['values'] ?? e['pieces']) : e;
    if (list is! List) return null;
    final lens = list
        .map((v) => (v as num?)?.toDouble() ?? 0.0)
        .where((v) => v > 0)
        .toList();
    return lens.isEmpty ? null : lens;
  }).toList();
}

List<dynamic>? _encodeSidePieceAvez(List<List<int?>?>? vals) => vals == null
    ? null
    : vals
          .map(
            (e) =>
                e == null ? null : <String, dynamic>{'v': List<int?>.from(e)},
          )
          .toList(growable: false);

List<List<int?>?>? _decodeSidePieceAvez(dynamic raw) {
  if (raw is! List) return null;
  return raw.map<List<int?>?>((e) {
    if (e == null) return null;
    final list = e is Map ? (e['v'] ?? e['values']) : e;
    if (list is! List) return null;
    return list.map((v) => v == null ? null : (v as num?)?.toInt()).toList();
  }).toList();
}

class _Balcony {
  static int _counter = 0;
  final int id = ++_counter;

  final TextEditingController name = TextEditingController(text: 'بلكونة');
  final TextEditingController parts = TextEditingController(text: '3.00');
  final TextEditingController height = TextEditingController(text: '2.80');

  /// إجمالي أفيز يدوي (Override). null = الحساب الأوتوماتيكي بالقواعد.
  int? customAvez;
  bool enabled = true;

  // حالة الكارت (مفتوح/مطوي) — للعرض فقط ومش بتتحفظ
  bool isExpanded = true;

  /// تقسيم يدوي اختياري لكل ضلع: قائمة أطوال القطع (مجموعها = طول الضلع).
  /// null للضلع = تقسيم تلقائي حسب القاعدة.
  List<List<double>?> sidePieceSplits = [null];

  /// عدد أفيز يدوي اختياري لكل قطعة في كل ضلع (بنفس ترتيب قطع الضلع).
  /// null للضلع = تلقائي؛ عنصر null داخل القائمة = تلقائي للقطعة دي.
  List<List<int?>?> sidePieceAvezOverrides = [null];

  /// نقاط الشكل المرسوم كما اعتمده المستخدم (للرسم فقط). عددها = عدد الأضلاع + 1.
  /// null = اعرض تخطيطًا تخطيطيًا افتراضيًا من الأطوال.
  List<Offset>? shapePoints;

  /// قائمة أضلاع البلكونة (مفتوحة)، كل عنصر = طول ضلع بالمتر.
  /// تدعم 1..N ضلع (افتراضيًا حتى 8).
  final List<TextEditingController> sideCtrls = [
    TextEditingController(text: '3.00'),
  ];

  /// توافق خلفي: أول 4 أضلاع كحقول مسماة.
  TextEditingController get side1 => sideCtrls[0];
  TextEditingController get side2 => _ensureSideCtrl(1);
  TextEditingController get side3 => _ensureSideCtrl(2);
  TextEditingController get side4 => _ensureSideCtrl(3);

  TextEditingController _ensureSideCtrl(int index) {
    while (sideCtrls.length <= index) {
      sideCtrls.add(TextEditingController());
    }
    return sideCtrls[index];
  }

  int get sidesCount => sideCtrls.length;
  set sidesCount(int n) {
    final target = n.clamp(1, 12).toInt();
    while (sideCtrls.length < target) {
      sideCtrls.add(TextEditingController(text: '0.00'));
      sidePieceSplits.add(null);
      sidePieceAvezOverrides.add(null);
    }
    while (sideCtrls.length > target) {
      sideCtrls.removeLast().dispose();
      if (sidePieceSplits.isNotEmpty) sidePieceSplits.removeLast();
      if (sidePieceAvezOverrides.isNotEmpty)
        sidePieceAvezOverrides.removeLast();
    }
    while (sidePieceSplits.length < sideCtrls.length) {
      sidePieceSplits.add(null);
    }
    while (sidePieceAvezOverrides.length < sideCtrls.length) {
      sidePieceAvezOverrides.add(null);
    }
  }

  double _sideValAt(int i) =>
      i < sideCtrls.length ? _Measurement.toDouble(sideCtrls[i].text) : 0.0;

  double get side1Val => _sideValAt(0);
  double get side2Val => _sideValAt(1);
  double get side3Val => _sideValAt(2);
  double get side4Val => _sideValAt(3);

  // يجمع الأضلاع الظاهرة في النص المحفوظ (parts) مثل: 3+2.5+1.2
  void syncPartsFromSides() {
    final visible = sideCtrls
        .map((c) => _Measurement.toDouble(c.text))
        .where((v) => v > 0);
    parts.text = visible.map(_fmt).join('+');
  }

  // يملأ حقول الأضلاع من النص المحفوظ (parts) عند التحميل أو النسخ
  void syncSidesFromParts() {
    final clean = parts.text
        .replaceAll('٠', '0')
        .replaceAll('١', '1')
        .replaceAll('٢', '2')
        .replaceAll('٣', '3')
        .replaceAll('٤', '4')
        .replaceAll('٥', '5')
        .replaceAll('٦', '6')
        .replaceAll('٧', '7')
        .replaceAll('٨', '8')
        .replaceAll('٩', '9')
        .replaceAll('،', '.')
        .replaceAll('٫', '.')
        .replaceAll(',', '.');
    final parsed = clean
        .split('+')
        .map((p) => double.tryParse(p.trim()) ?? 0.0)
        .where((w) => w > 0)
        .toList();
    final list = parsed.isNotEmpty ? parsed : sideList;
    final count = list.isEmpty ? 1 : list.length.clamp(1, 12).toInt();
    sidesCount = count;
    for (var i = 0; i < sideCtrls.length; i++) {
      sideCtrls[i].text = i < list.length ? _fmt(list[i]) : '';
    }
  }

  /// يضبط أطوال الأضلاع من قائمة (ويزامن parts) مع إعادة ضبط overrides للحجم.
  void setSideLengths(List<double> lengths) {
    final clean = lengths.where((l) => l > 0).toList();
    if (clean.isEmpty) return;
    sidesCount = clean.length;
    for (var i = 0; i < clean.length; i++) {
      sideCtrls[i].text = _fmt(clean[i]);
    }
    // حافظ على overrides المتوافقة في الحجم قدر الإمكان، والباقي reset
    if (sidePieceSplits.length != clean.length) {
      sidePieceSplits = List<List<double>?>.generate(clean.length, (_) => null);
    }
    if (sidePieceAvezOverrides.length != clean.length) {
      sidePieceAvezOverrides = List<List<int?>?>.generate(
        clean.length,
        (_) => null,
      );
    }
    syncPartsFromSides();
  }

  // استخراج قائمة أطوال الأضلاع كمصفوفة أرقام (من الحقول أو من parts)
  List<double> get sideList {
    // لو فيه قيم في الحقول نفضّلها، وإلا نقرا من parts
    final fromCtrls = sideCtrls
        .map((c) => _Measurement.toDouble(c.text))
        .where((v) => v > 0)
        .toList();
    if (fromCtrls.isNotEmpty) return fromCtrls;

    final clean = parts.text
        .replaceAll('٠', '0')
        .replaceAll('١', '1')
        .replaceAll('٢', '2')
        .replaceAll('٣', '3')
        .replaceAll('٤', '4')
        .replaceAll('٥', '5')
        .replaceAll('٦', '6')
        .replaceAll('٧', '7')
        .replaceAll('٨', '8')
        .replaceAll('٩', '9')
        .replaceAll('،', '.')
        .replaceAll('٫', '.')
        .replaceAll(',', '.');
    return clean
        .split('+')
        .map((p) => double.tryParse(p.trim()) ?? 0.0)
        .where((w) => w > 0)
        .toList();
  }

  // إجمالي عرض البلكونة الصافي (مجموع الأضلاع)
  double get totalWidth {
    final list = sideList;
    if (list.isEmpty) return 0.0;
    return list.fold<double>(0.0, (accumulated, item) => accumulated + item);
  }

  BalconySideLayout layoutForSide(int i) {
    final len = i < sideCtrls.length ? _sideValAt(i) : 0.0;
    final split = (i < sidePieceSplits.length) ? sidePieceSplits[i] : null;
    final avez = (i < sidePieceAvezOverrides.length)
        ? sidePieceAvezOverrides[i]
        : null;
    return layoutSide(
      len,
      pieceLengthsOverride: split,
      avezPerPieceOverride: avez,
    );
  }

  /// تخطيط كل ضلع (تقسيم مواسير + أفيز) مع احترام التعديلات اليدوية.
  List<BalconySideLayout> get sideLayouts => [
    for (var i = 0; i < sideCtrls.length; i++)
      if (_sideValAt(i) > 0) layoutForSide(i),
  ];

  /// إجمالي الأفيز الأوتوماتيكي (مع التقسيم/التعديلات اليدوية لكل ضلع).
  int get calculatedAvez {
    var total = 0;
    for (var i = 0; i < sideCtrls.length; i++) {
      if (_sideValAt(i) > 0) total += layoutForSide(i).avezCount;
    }
    return total;
  }

  // عدد الأفيز الفعلي (اليدوي إن وُجد وإلا التلقائي الهندسي)
  int get avezCount => customAvez ?? calculatedAvez;

  // الاسم اللي بيستخدمه كارت البلكونة
  int get totalAvez => avezCount;

  // قماش البلكونة = إجمالي المقاسات المفرودة × 1.5
  double get fabricMeters => ((totalWidth * 1.5 * 100).round() / 100);

  // شريط الكبس للبلكونة = نفس أمتار قماش البلكونة
  double get tapeMeters => fabricMeters;

  // عدد حلقات الكبس للبلكونة = أمتار القماش × 6 حلقات لكل متر
  int get ringsCount => (fabricMeters * 6).round();

  void dispose() {
    name.dispose();
    parts.dispose();
    height.dispose();
    for (final c in sideCtrls) {
      c.dispose();
    }
  }
}

class _Calculation {
  const _Calculation({
    required this.heavyMeters,
    required this.lightMeters,
    required this.blackoutMeters,
    required this.heavyHeight,
    required this.lightHeight,
    required this.blackoutHeight,
    required this.heavyWheels,
    required this.lightWheels,
    required this.heavySides,
    required this.wheelsFabricMeters,
    required this.heavyTapeMeters,
    required this.lightTapeMeters,
    required this.heavyWidth,
    required this.lightWidth,
    required this.blackoutWidth,
    required this.heavyRatio,
    required this.lightRatio,
    required this.blackoutRatio,
    required this.hasBlackout,
    required this.heavyEnabled,
    required this.lightEnabled,
  });

  final double heavyMeters;
  final double lightMeters;
  final double blackoutMeters;
  final double heavyHeight;
  final double lightHeight;
  final double blackoutHeight;
  final int heavyWheels;
  final int lightWheels;
  final int heavySides;

  // قماش العجل (عدد العجل × 0.148): معلومة للشغل بتتكتب تحت الكارت
  final double wheelsFabricMeters;

  // 18 + 18 لو جنبين، أو الرقم الواحد لو جنب واحد
  String get heavyWheelsLabel {
    if (heavySides == 2) {
      final half = _toArabic(heavyWheels ~/ 2);
      return '$half+$half';
    }
    return _toArabic(heavyWheels);
  }

  final double heavyTapeMeters;
  final double lightTapeMeters;

  // بيانات العرض: عروض الطبقات والنسب الفعلية بعد الاستثناءات
  final double heavyWidth;
  final double lightWidth;
  final double blackoutWidth;
  final double heavyRatio;
  final double lightRatio;
  final double blackoutRatio;
  final bool hasBlackout;
  final bool heavyEnabled;
  final bool lightEnabled;
}

class _DeletedCard {
  _DeletedCard({
    required this.isBalcony,
    required this.name,
    this.width = '3.00',
    this.height = '2.95',
    this.method = 'wave',
    this.ceiling = 'kaboli',
    this.velvetSides = 2,
    this.lightLayers = 1,
    this.lightSides = 2,
    this.wheels = '',
    this.parts = '',
    this.customAvez,
    this.enabled = true,
    this.heavyEnabled = true,
    this.heavyWidth,
    this.heavyRatio,
    this.lightWidth,
    this.lightRatio,
    this.blackoutEnabled = false,
    this.blackoutType = 'fabric_blackout3d',
    this.blackoutWidth,
    this.blackoutRatio,
    this.sideSplits,
    this.sidePieceAvez,
    this.shapePoints,
  });

  factory _DeletedCard.measurement(_Measurement m) => _DeletedCard(
    isBalcony: false,
    name: m.name.text,
    width: m.width.text,
    height: m.height.text,
    method: m.method.name,
    ceiling: m.ceiling.name,
    velvetSides: m.velvetSides,
    lightLayers: m.lightLayers,
    lightSides: m.lightSides,
    wheels: m.wheels.text,
    enabled: m.enabled,
    heavyEnabled: m.heavyEnabled,
    heavyWidth: m.heavyWidthOverride,
    heavyRatio: m.heavyRatioOverride,
    lightWidth: m.lightWidthOverride,
    lightRatio: m.lightRatioOverride,
    blackoutEnabled: m.blackoutEnabled,
    blackoutType: m.blackoutType,
    blackoutWidth: m.blackoutWidthOverride,
    blackoutRatio: m.blackoutRatioOverride,
  );

  factory _DeletedCard.balcony(_Balcony b) {
    b.syncPartsFromSides();
    return _DeletedCard(
      isBalcony: true,
      name: b.name.text,
      parts: b.parts.text,
      height: b.height.text,
      customAvez: b.customAvez,
      enabled: b.enabled,
      sideSplits: b.sidePieceSplits
          .map((e) => e == null ? null : List<double>.from(e))
          .toList(),
      sidePieceAvez: b.sidePieceAvezOverrides
          .map((e) => e == null ? null : List<int?>.from(e))
          .toList(),
      shapePoints: b.shapePoints == null
          ? null
          : List<Offset>.from(b.shapePoints!),
    );
  }

  factory _DeletedCard.fromMap(Map<String, dynamic> map) {
    final sideSplits = _decodeSideSplits(map['side_splits']);
    final sidePieceAvez = _decodeSidePieceAvez(map['side_piece_avez']);
    final pts = _decodeShapePoints(map['shape_points']);
    final shapePoints = (pts != null && pts.length >= 2) ? pts : null;
    return _DeletedCard(
      isBalcony: map['is_balcony'] == true || map['type'] == 'balcony',
      name: (map['name'] ?? '').toString(),
      width: (map['width'] ?? '3.00').toString(),
      height: (map['height'] ?? '2.95').toString(),
      method: (map['method'] ?? 'wave').toString(),
      ceiling: (map['ceiling'] ?? 'kaboli').toString(),
      velvetSides: (map['velvet_sides'] as num?)?.toInt() ?? 2,
      lightLayers: (map['light_layers'] as num?)?.toInt() ?? 1,
      lightSides: (map['light_sides'] as num?)?.toInt() ?? 2,
      wheels: (map['wheels'] ?? '').toString(),
      parts: (map['parts'] ?? '').toString(),
      customAvez: (map['custom_avez'] as num?)?.toInt(),
      enabled: map['enabled'] != false,
      heavyEnabled: map['heavy_enabled'] != false,
      heavyWidth: (map['heavy_width'] as num?)?.toDouble(),
      heavyRatio: (map['heavy_ratio'] as num?)?.toDouble(),
      lightWidth: (map['light_width'] as num?)?.toDouble(),
      lightRatio: (map['light_ratio'] as num?)?.toDouble(),
      blackoutEnabled: map['blackout_enabled'] == true,
      blackoutType: (map['blackout_type'] ?? 'fabric_blackout3d').toString(),
      blackoutWidth: (map['blackout_width'] as num?)?.toDouble(),
      blackoutRatio: (map['blackout_ratio'] as num?)?.toDouble(),
      sideSplits: sideSplits,
      sidePieceAvez: sidePieceAvez,
      shapePoints: shapePoints,
    );
  }

  final bool isBalcony;
  final String name;
  final String width;
  final String height;
  final String method;
  final String ceiling;
  final int velvetSides;
  final int lightLayers;
  final int lightSides;
  final String wheels;
  final String parts;
  final int? customAvez;
  final bool enabled;
  final bool heavyEnabled;
  final double? heavyWidth;
  final double? heavyRatio;
  final double? lightWidth;
  final double? lightRatio;
  final bool blackoutEnabled;
  final String blackoutType;
  final double? blackoutWidth;
  final double? blackoutRatio;
  final List<List<double>?>? sideSplits;
  final List<List<int?>?>? sidePieceAvez;
  final List<Offset>? shapePoints;

  Map<String, dynamic> toMap() => {
    'is_balcony': isBalcony,
    'name': name,
    'width': width,
    'height': height,
    'method': method,
    'ceiling': ceiling,
    'velvet_sides': velvetSides,
    'light_layers': lightLayers,
    'light_sides': lightSides,
    'wheels': wheels,
    'parts': parts,
    'custom_avez': customAvez,
    'enabled': enabled,
    'heavy_enabled': heavyEnabled,
    'heavy_width': heavyWidth,
    'heavy_ratio': heavyRatio,
    'light_width': lightWidth,
    'light_ratio': lightRatio,
    'blackout_enabled': blackoutEnabled,
    'blackout_type': blackoutType,
    'blackout_width': blackoutWidth,
    'blackout_ratio': blackoutRatio,
    'side_splits': _encodeSideSplits(sideSplits),
    'side_piece_avez': _encodeSidePieceAvez(sidePieceAvez),
    'shape_points': _encodeShapePoints(shapePoints),
  };

  _Measurement toMeasurement() {
    final m = _Measurement();
    m.name.text = name;
    m.width.text = width;
    m.height.text = height;
    m.method = _WorkMethod.values.firstWhere(
      (v) => v.name == method,
      orElse: () => _WorkMethod.wave,
    );
    m.ceiling = _CeilingType.values.firstWhere(
      (v) => v.name == ceiling,
      orElse: () => _CeilingType.kaboli,
    );
    m.velvetSides = velvetSides;
    m.lightLayers = lightLayers;
    m.lightSides = lightSides;
    m.wheels.text = wheels;
    m.enabled = enabled;
    m.heavyEnabled = heavyEnabled;
    m.heavyWidthOverride = heavyWidth;
    m.heavyRatioOverride = heavyRatio;
    m.lightWidthOverride = lightWidth;
    m.lightRatioOverride = lightRatio;
    m.blackoutEnabled = blackoutEnabled;
    m.blackoutType = blackoutType;
    m.blackoutWidthOverride = blackoutWidth;
    m.blackoutRatioOverride = blackoutRatio;
    return m;
  }

  _Balcony toBalcony() {
    final b = _Balcony();
    b.name.text = name;
    b.parts.text = parts;
    b.syncSidesFromParts();
    b.height.text = height;
    b.customAvez = customAvez;
    b.enabled = enabled;
    if (sideSplits != null) {
      for (
        var i = 0;
        i < sideSplits!.length && i < b.sidePieceSplits.length;
        i++
      ) {
        final e = sideSplits![i];
        b.sidePieceSplits[i] = e == null ? null : List<double>.from(e);
      }
    }
    if (sidePieceAvez != null) {
      for (
        var i = 0;
        i < sidePieceAvez!.length && i < b.sidePieceAvezOverrides.length;
        i++
      ) {
        final e = sidePieceAvez![i];
        b.sidePieceAvezOverrides[i] = e == null ? null : List<int?>.from(e);
      }
    }
    if (shapePoints != null && shapePoints!.length == b.sideCtrls.length + 1) {
      b.shapePoints = List<Offset>.from(shapePoints!);
    } else {
      b.shapePoints = null;
    }
    return b;
  }
}

enum _WorkMethod {
  wave('ويفي'),
  press('حلقات كبس'),
  doubleWave('دابل ويفي');

  const _WorkMethod(this.label);
  final String label;
}

enum _CeilingType {
  kaboli('كابولي'),
  curtainBox('بيت ستارة');

  const _CeilingType(this.label);
  final String label;
}

// ألوان وثوابت صفحة المقاسات المشتركة بين كل الملفات
// نفس هوية صفحة العملاء: كحلي داكن + ذهبي فاخر + نصوص كريمية.
const Color _luxGold = Color(0xFFD8AE65);
const Color _luxBg = Color(0xFF080D18);
const Color _luxBg2 = Color(0xFF111827);
const Color _luxSurface = Color(0xFF121B2E);
const Color _luxSurface2 = Color(0xFF18233A);
const Color _luxText = Color(0xFFF7F4EE);
const Color _luxText2 = Color(0xFFB9BAC3);
const Color _luxText3 = Color(0xFF858A98);
const Color _luxRoseGold = Color(0xFFD89A82);
const Color _luxNavyLight = Color(0xFF7FA9D8);
const Color _luxNavySoft = Color(0xFFA9C6E6);

Color get _gold => AppPalette.isDark ? _luxGold : const Color(0xFFA67C3A);

Color get _neon => AppPalette.isDark ? _luxGold : AppPalette.goldLight;

// بديل الأخضر داخل كروت المقاسات: وردي ذهبي دافئ متناسق مع الكحلي والذهبي.
Color get _roseGold =>
    AppPalette.isDark ? _luxRoseGold : const Color(0xFF9C5B47);

// بديل العنبر/البرتقالي: كحلي منور يفضل واضح على الخلفية الداكنة.
Color get _navyLight =>
    AppPalette.isDark ? _luxNavyLight : const Color(0xFF2F5F92);

Color get _navySoft =>
    AppPalette.isDark ? _luxNavySoft : const Color(0xFF4B78A8);

/// أيقونة ثلاثية الأبعاد عامة — نسخة خلفية مظللة + تدرّج لوني + لمعة.
Widget _icon3D(
  IconData icon, {
  required Color color,
  List<Color>? shades,
  double size = 18,
  required bool active,
  double alpha = 1,
}) {
  final a = active ? alpha : alpha * 0.55;
  final light = shades?[0] ?? Color.lerp(color, Colors.white, 0.62)!;
  final mid = shades?[1] ?? color;
  final dark = shades?[2] ?? Color.lerp(color, Colors.black, 0.38)!;
  final shadow = Color.lerp(color, Colors.black, 0.68)!;
  return Stack(
    alignment: Alignment.center,
    children: [
      Transform.translate(
        offset: const Offset(1.0, 1.4),
        child: Icon(
          icon,
          size: size,
          color: shadow.withValues(alpha: a * 0.9),
        ),
      ),
      ShaderMask(
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            light.withValues(alpha: a),
            mid.withValues(alpha: a),
            dark.withValues(alpha: a),
          ],
        ).createShader(bounds),
        blendMode: BlendMode.srcIn,
        child: Icon(icon, size: size, color: Colors.white),
      ),
    ],
  );
}

Widget _goldIcon3D(
  IconData icon, {
  double size = 18,
  required bool active,
  double alpha = 1,
}) {
  return _icon3D(
    icon,
    color: const Color(0xFFD8AE65),
    shades: const [Color(0xFFFFE7AE), Color(0xFFD8AE65), Color(0xFF9A6B24)],
    size: size,
    active: active,
    alpha: alpha,
  );
}

Widget _greenIcon3D(
  IconData icon, {
  double size = 18,
  required bool active,
  double alpha = 1,
}) {
  return _icon3D(
    icon,
    color: const Color(0xFF38D47C),
    shades: const [Color(0xFFD2FFE0), Color(0xFF38D47C), Color(0xFF0F7A3D)],
    size: size,
    active: active,
    alpha: alpha,
  );
}

Widget _cyanIcon3D(
  IconData icon, {
  double size = 18,
  required bool active,
  double alpha = 1,
}) {
  return _icon3D(
    icon,
    color: AppPalette.cyan,
    shades: const [Color(0xFFE0FBFF), Color(0xFF4FC3F7), Color(0xFF1667A8)],
    size: size,
    active: active,
    alpha: alpha,
  );
}

/// برواز شفاف مضيء — نفس الاستايل في كل عناصر الصفحة.
/// اللون الافتراضي ذهبي، وبيتعدّل للنيون الأزرق في كروت البلكونات.
Widget _goldFrame(
  Widget child, {
  double radius = 999,
  required bool active,
  EdgeInsetsGeometry? padding,
  Color? color,
}) {
  final c = color ?? _gold;
  return Container(
    padding: padding,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          c.withValues(alpha: active ? 0.18 : 0.10),
          Colors.transparent,
          c.withValues(alpha: active ? 0.08 : 0.05),
        ],
        stops: const [0.0, 0.55, 1.0],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: c.withValues(alpha: active ? 0.38 : 0.24)),
      boxShadow: [
        BoxShadow(
          color: c.withValues(alpha: active ? 0.16 : 0.07),
          blurRadius: 10,
        ),
      ],
    ),
    child: child,
  );
}

/// أيقونة إضافة بلمسة 3D — لونها داكن على خلفية ذهبية عشان تبان واضحة.
Widget _addIcon3D({double size = 21, IconData icon = Icons.add_rounded}) {
  return _icon3D(
    icon,
    color: const Color(0xFF2A2214),
    shades: const [Color(0xFF7A5E30), Color(0xFF2A2214), Color(0xFF0A0805)],
    size: size,
    active: true,
  );
}

/// زر إضافة مقاس/بلكونة بشكل 3D: تدرّج ذهبي + ظل مزدوج + لمعة علوية.
Widget _add3DButton({
  required String label,
  required VoidCallback onTap,
  IconData icon = Icons.add_rounded,
  double height = 46,
  double fontSize = 14,
}) {
  return SizedBox(
    height: height,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color.lerp(_gold, Colors.white, 0.30) ?? _gold,
            _gold,
            Color.lerp(_neon, Colors.black, 0.22) ?? _neon,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.38),
            blurRadius: 9,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: _gold.withValues(alpha: 0.26),
            blurRadius: 12,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // لمعة رفيعة فوق الزر — إحساس سطح معدني مصبوب.
              Positioned(
                top: 1.5,
                left: 12,
                right: 12,
                height: 1,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.white.withValues(alpha: 0.42),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _addIcon3D(size: height * 0.44, icon: icon),
                    const SizedBox(width: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: TextStyle(
                          color: _bg,
                          fontWeight: FontWeight.w900,
                          fontSize: fontSize,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// أيقونات خطوات الشغل: متر قياس / مقص / مكنة خياطة / تخريم / ستارة،
/// وعلامة صح خضرا لما خطوة التركيب تتعمل.
Widget _workStepIcon3D(
  String key, {
  required bool active,
  required bool done,
  double size = 17,
}) {
  if (key == WorkSteps.measured) {
    return _measuringTape3D(size: size, active: active, alpha: done ? 1 : 0.9);
  }
  if (key == WorkSteps.sewn) {
    return _sewingMachine3D(size: size, active: active, alpha: done ? 1 : 0.9);
  }
  if (key == WorkSteps.installed && done) {
    return _greenIcon3D(Icons.check_circle_rounded, size: size, active: true);
  }
  return _goldIcon3D(
    WorkSteps.icons[key] ?? Icons.circle_outlined,
    size: size,
    active: active,
    alpha: done ? 1 : 0.9,
  );
}

Color _workStepFrameColor(String key, bool done) =>
    (key == WorkSteps.installed && done) ? const Color(0xFF38D47C) : _gold;

/// مكنة خياطة مصغّرة بلمسة معدنية ثلاثية الأبعاد.
Widget _sewingMachine3D({
  double size = 18,
  required bool active,
  double alpha = 1,
}) {
  return SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: _SewingMachinePainter(alpha: active ? alpha : alpha * 0.55),
    ),
  );
}

/// شريط قياس (متر) مصغّر بلمسة معدنية ثلاثية الأبعاد.
Widget _measuringTape3D({
  double size = 18,
  required bool active,
  double alpha = 1,
}) {
  return SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: _MeasuringTapePainter(alpha: active ? alpha : alpha * 0.55),
    ),
  );
}

class _SewingMachinePainter extends CustomPainter {
  final double alpha;
  const _SewingMachinePainter({required this.alpha});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shader = LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [
        Color(0xFFFFE7AE).withValues(alpha: alpha),
        Color(0xFFD8AE65).withValues(alpha: alpha),
        Color(0xFF8E6222).withValues(alpha: alpha),
      ],
    ).createShader(Offset.zero & size);
    final body = Paint()..shader = shader;
    final shadow = Paint()
      ..color = Color(0xFF4A3110).withValues(alpha: alpha * 0.85);
    final hi = Paint()
      ..color = Color(0xFFFFF6D6).withValues(alpha: alpha * 0.95)
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round;
    final needle = Paint()
      ..color = Color(0xFFFFF1C4).withValues(alpha: alpha)
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round;

    final base = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.72, w * 0.82, h * 0.20),
      Radius.circular(h * 0.06),
    );
    final column = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.58, h * 0.30, w * 0.22, h * 0.46),
      Radius.circular(w * 0.05),
    );
    final arm = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.18, h * 0.18, w * 0.62, h * 0.18),
      Radius.circular(h * 0.07),
    );

    canvas.save();
    canvas.translate(w * 0.05, h * 0.07);
    canvas.drawRRect(base, shadow);
    canvas.drawRRect(column, shadow);
    canvas.drawRRect(arm, shadow);
    canvas.restore();

    canvas.drawRRect(base, body);
    canvas.drawRRect(column, body);
    canvas.drawRRect(arm, body);

    final wheel = Offset(w * 0.78, h * 0.36);
    final wheelPaint = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055;
    canvas.drawCircle(wheel, h * 0.10, wheelPaint);
    canvas.drawLine(
      Offset(w * 0.34, h * 0.38),
      Offset(w * 0.34, h * 0.72),
      needle,
    );
    canvas.drawLine(Offset(w * 0.34, h * 0.38), Offset(w * 0.18, h * 0.48), hi);
    canvas.drawLine(Offset(w * 0.24, h * 0.22), Offset(w * 0.68, h * 0.22), hi);
  }

  @override
  bool shouldRepaint(covariant _SewingMachinePainter oldDelegate) =>
      oldDelegate.alpha != alpha;
}

class _MeasuringTapePainter extends CustomPainter {
  final double alpha;
  const _MeasuringTapePainter({required this.alpha});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shader = LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [
        Color(0xFFFFE7AE).withValues(alpha: alpha),
        Color(0xFFD8AE65).withValues(alpha: alpha),
        Color(0xFF8E6222).withValues(alpha: alpha),
      ],
    ).createShader(Offset.zero & size);
    final body = Paint()..shader = shader;
    final shadow = Paint()
      ..color = Color(0xFF4A3110).withValues(alpha: alpha * 0.85);
    final dark = Paint()
      ..color = Color(0xFF6B4A19).withValues(alpha: alpha * 0.9)
      ..strokeWidth = w * 0.035;

    final tape = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.06, h * 0.40, w * 0.62, h * 0.18),
      Radius.circular(h * 0.04),
    );
    final reel = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.56, h * 0.26, w * 0.38, h * 0.52),
      Radius.circular(w * 0.12),
    );

    canvas.save();
    canvas.translate(w * 0.05, h * 0.07);
    canvas.drawRRect(tape, shadow);
    canvas.drawRRect(reel, shadow);
    canvas.restore();

    canvas.drawRRect(tape, body);
    for (var i = 1; i <= 4; i++) {
      final x = w * (0.12 + i * 0.11);
      canvas.drawLine(Offset(x, h * 0.43), Offset(x, h * 0.55), dark);
    }
    canvas.drawRRect(reel, body);
    canvas.drawCircle(
      Offset(w * 0.75, h * 0.52),
      w * 0.09,
      Paint()..color = Color(0xFF6B4A19).withValues(alpha: alpha * 0.85),
    );
    canvas.drawLine(
      Offset(w * 0.62, h * 0.32),
      Offset(w * 0.84, h * 0.32),
      Paint()
        ..color = Color(0xFFFFF6D6).withValues(alpha: alpha * 0.9)
        ..strokeWidth = w * 0.04
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MeasuringTapePainter oldDelegate) =>
      oldDelegate.alpha != alpha;
}

Color get _bg => AppPalette.isDark ? _luxBg : AppPalette.bg;

Color get _panel => AppPalette.isDark ? _luxSurface : AppPalette.panel;

// ألوان إضافية مطابقة لصفحة العملاء
Color get _line =>
    AppPalette.isDark ? _luxGold.withValues(alpha: 0.18) : AppPalette.line;

Color get _muted => AppPalette.isDark ? _luxText3 : AppPalette.muted;

Color get _text => AppPalette.isDark ? _luxText : AppPalette.text;

Color get _textSoft => AppPalette.isDark ? _luxText2 : AppPalette.textSoft;

Color get _cream => AppPalette.isDark ? _luxText : AppPalette.cream;

Color get _inset => AppPalette.isDark ? _luxBg2 : AppPalette.inset;

Color get _insetAlt => AppPalette.isDark ? _luxSurface : AppPalette.insetAlt;

// ============================================================================
// كارت المقاس: مصغّر في القائمة، وبلمسة واحدة نفس الكارت يكبر (Pop-up)
// ويظهر معاه التعديل، ولما تقفله بيصغر ويرجع مكانه.
// ============================================================================
const double _compactZoom = 0.80;

// ============================================================================
// قوالب المقاسات: إعدادات جاهزة بتتضاف بضغطة
//
// كل قالب ليه غرفة (صالة / بلكونة صالة / طرقة / ليفينج / نوم / أطفال / مطبخ)
// ورقم ثابت (id) عشان يتزامن مع السحابة من غير تكرار. القوالب بتتحفظ على
// الجهاز **وعلى Firestore** (public_config/measurement_templates).
// ============================================================================

/// الغرف الافتراضية — أي اسم تاني بيتضاف كغرفة جديدة تلقائيًا.
const List<String> _defaultTemplateRooms = [
  'صالة',
  'بلكونة صالة',
  'طرقة',
  'ليفينج',
  'نوم',
  'أطفال',
  'مطبخ',
  'أخرى',
];

class _MeasurementTemplate {
  const _MeasurementTemplate({
    required this.id,
    required this.room,
    required this.name,
    required this.width,
    required this.height,
    required this.method,
    required this.ceiling,
    required this.velvetSides,
    required this.lightLayers,
    required this.lightSides,
    this.heavyEnabled = true,
    this.heavyWidth,
    this.heavyRatio,
    this.lightWidth,
    this.lightRatio,
    this.blackoutEnabled = false,
    this.blackoutType = 'fabric_blackout3d',
    this.blackoutWidth,
    this.blackoutRatio,
    this.updatedAt = 0,
    this.deleted = false,
  });

  final String id;
  final String room;
  final String name;
  final String width;
  final String height;
  final _WorkMethod method;
  final _CeilingType ceiling;
  final int velvetSides;
  final int lightLayers;
  final int lightSides;
  final bool heavyEnabled;
  final double? heavyWidth;
  final double? heavyRatio;
  final double? lightWidth;
  final double? lightRatio;
  final bool blackoutEnabled;
  final String blackoutType;
  final double? blackoutWidth;
  final double? blackoutRatio;

  /// وقت آخر تعديل (ملي ثانية) — بيحكم مين يكسب لو الجهازين عدّلوا نفس القالب.
  final int updatedAt;

  /// علامة حذف: بترحّل للسحابة عشان القالب المحذوف مايرجعش من جهاز تاني.
  final bool deleted;

  double get widthValue => _Measurement.toDouble(width);
  double get heightValue => _Measurement.toDouble(height);

  /// ملخص قصير يظهر في شاشة القوالب.
  String get summary =>
      '${_fmtAr(widthValue)} × ${_fmtAr(heightValue)} م • ${method.label} • ${ceiling.label}';

  _MeasurementTemplate copyWith({
    String? room,
    String? name,
    String? width,
    String? height,
    _WorkMethod? method,
    _CeilingType? ceiling,
    int? velvetSides,
    int? lightLayers,
    int? lightSides,
    bool? heavyEnabled,
    int? updatedAt,
    bool? deleted,
  }) {
    return _MeasurementTemplate(
      id: id,
      room: room ?? this.room,
      name: name ?? this.name,
      width: width ?? this.width,
      height: height ?? this.height,
      method: method ?? this.method,
      ceiling: ceiling ?? this.ceiling,
      velvetSides: velvetSides ?? this.velvetSides,
      lightLayers: lightLayers ?? this.lightLayers,
      lightSides: lightSides ?? this.lightSides,
      heavyEnabled: heavyEnabled ?? this.heavyEnabled,
      heavyWidth: heavyWidth,
      heavyRatio: heavyRatio,
      lightWidth: lightWidth,
      lightRatio: lightRatio,
      blackoutEnabled: blackoutEnabled,
      blackoutType: blackoutType,
      blackoutWidth: blackoutWidth,
      blackoutRatio: blackoutRatio,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'room': room,
    'name': name,
    'width': width,
    'height': height,
    'method': method.name,
    'ceiling': ceiling.name,
    'velvet_sides': velvetSides,
    'light_layers': lightLayers,
    'light_sides': lightSides,
    'heavy_enabled': heavyEnabled,
    'heavy_width': heavyWidth,
    'heavy_ratio': heavyRatio,
    'light_width': lightWidth,
    'light_ratio': lightRatio,
    'blackout_enabled': blackoutEnabled,
    'blackout_type': blackoutType,
    'blackout_width': blackoutWidth,
    'blackout_ratio': blackoutRatio,
    'updated_at': updatedAt,
    'deleted': deleted,
  };

  static _MeasurementTemplate? fromMap(dynamic raw) {
    if (raw is! Map) return null;
    final name = (raw['name'] ?? '').toString().trim();
    if (name.isEmpty) return null;
    int intOf(dynamic v, int fallback) => v is num ? v.toInt() : fallback;
    double? dblOf(dynamic v) => v is num ? v.toDouble() : null;
    final id = (raw['id'] ?? '').toString().trim();
    var room = (raw['room'] ?? '').toString().trim();
    // تصحيح الاسم القديم اللي كان مكتوب غلط.
    if (room == 'كركة') room = 'طرقة';
    final updatedAt = intOf(raw['updated_at'], 0);
    return _MeasurementTemplate(
      // القوالب القديمة (v1) ملهاش id: بنولّد واحد ثابت من الاسم عشان
      // مايتكررش كل مرة نحمّلها.
      id: id.isEmpty ? 't${name.hashCode.abs()}' : id,
      room: room.isEmpty ? 'أخرى' : room,
      name: name,
      width: (raw['width'] ?? '3.00').toString(),
      height: (raw['height'] ?? '2.95').toString(),
      method: _WorkMethod.values.firstWhere(
        (v) => v.name == raw['method'],
        orElse: () => _WorkMethod.wave,
      ),
      ceiling: _CeilingType.values.firstWhere(
        (v) => v.name == raw['ceiling'],
        orElse: () => _CeilingType.kaboli,
      ),
      velvetSides: intOf(raw['velvet_sides'], 2).clamp(1, 2).toInt(),
      lightLayers: intOf(raw['light_layers'], 1).clamp(0, 1).toInt(),
      lightSides: intOf(raw['light_sides'], 2).clamp(1, 2).toInt(),
      heavyEnabled: raw['heavy_enabled'] != false,
      heavyWidth: dblOf(raw['heavy_width']),
      heavyRatio: dblOf(raw['heavy_ratio']),
      lightWidth: dblOf(raw['light_width']),
      lightRatio: dblOf(raw['light_ratio']),
      blackoutEnabled: raw['blackout_enabled'] == true,
      blackoutType: (raw['blackout_type'] ?? 'fabric_blackout3d').toString(),
      blackoutWidth: dblOf(raw['blackout_width']),
      blackoutRatio: dblOf(raw['blackout_ratio']),
      updatedAt: updatedAt,
      deleted: raw['deleted'] == true,
    );
  }

  void applyTo(_Measurement m) {
    m.name.text = name;
    m.width.text = width;
    m.height.text = height;
    m.method = method;
    m.ceiling = ceiling;
    m.velvetSides = velvetSides;
    m.lightLayers = lightLayers;
    m.lightSides = lightSides;
    m.heavyEnabled = heavyEnabled;
    m.heavyWidthOverride = heavyWidth;
    m.heavyRatioOverride = heavyRatio;
    m.lightWidthOverride = lightWidth;
    m.lightRatioOverride = lightRatio;
    m.blackoutEnabled = blackoutEnabled;
    m.blackoutType = blackoutType;
    m.blackoutWidthOverride = blackoutWidth;
    m.blackoutRatioOverride = blackoutRatio;
  }
}

// مخزن القوالب (محلي + سحابة) موجود في measurement_templates.dart
