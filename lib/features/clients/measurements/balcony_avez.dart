/// حساب تقسيم المواسير والأفيز لأضلاع البلكونة.
///
/// القاعدة المعتمدة:
/// - أقصى طول لقطعة ماسورة واحدة = 6م.
/// - لو الضلع > 6م يتقسم لعدد قطع متساوية = ceil(الطول/6) بحيث كل قطعة ≤ 6م.
/// - أفيز كل قطعة: أقل من 3م = 2، من 3م إلى أقل من 5م = 3، من 5م إلى 6م = 4.
class BalconyPiece {
  const BalconyPiece({
    required this.length,
    required this.avezCount,
    required this.start,
    required this.end,
  });

  /// طول القطعة بالمتر.
  final double length;

  /// عدد الأفيز على القطعة.
  final int avezCount;

  /// بداية القطعة كنسبة من طول الضلع (0..1).
  final double start;

  /// نهاية القطعة كنسبة من طول الضلع (0..1).
  final double end;
}

class BalconySideLayout {
  const BalconySideLayout({
    required this.sideLength,
    required this.pieces,
    required this.avezCount,
    required this.avezPositions,
    required this.jointPositions,
  });

  final double sideLength;
  final List<BalconyPiece> pieces;
  final int avezCount;

  /// أماكن الأفيز كنسب من طول الضلع (0..1) من البداية للنهاية.
  final List<double> avezPositions;

  /// أماكن الوصلات/الفواصل بين القطع كنسب من طول الضلع (0..1)، بدون الأطراف.
  final List<double> jointPositions;

  bool get isSplit => pieces.length > 1;

  /// وصف نصي للتقسيم (مثال: 4م + 4م) أو فارغ لو قطعة واحدة.
  String get splitLabel {
    if (!isSplit) return '';
    return pieces.map((p) => _fmtLen(p.length)).join(' + ');
  }
}

String _fmtLen(double v) {
  if (v <= 0) return '0';
  var s = v.toStringAsFixed(2);
  s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  return s;
}

/// عدد الأفيز لقطعة ماسورة واحدة (بطول <= 6م).
int avezForPiece(double length) {
  if (length <= 0 || length.isNaN || length.isInfinite) return 0;
  if (length < 3.0 - 1e-9) return 2;
  if (length < 5.0 - 1e-9) return 3;
  return 4;
}

/// تقسم ضلعًا إلى قطع مواسير متساوية (كل قطعة ≤ 6م).
List<double> splitSideLength(double length) {
  if (length <= 0 || length.isNaN || length.isInfinite) return const [];
  if (length <= 6.0 + 1e-9) return [length];
  var n = (length / 6.0).ceil();
  if (n < 2) n = 2;
  // ضمان ألا تتجاوز أي قطعة 6م بسبب الفاصلة العشرية.
  while (n < 1000 && (length / n) > 6.0 + 1e-9) {
    n++;
  }
  final piece = length / n;
  return List<double>.generate(n, (_) => piece);
}

/// يحسب توزيع الأفيز التلقائي (موزع بالتساوي) لعدد [count] على قطعة نسبتها [start..end].
List<double> _evenPositions(int count, double start, double end) {
  if (count <= 0) return const [];
  final span = end - start;
  if (span <= 0) return const [];
  return [
    for (var i = 1; i <= count; i++) start + span * (i / (count + 1)),
  ];
}

/// تخطيط ضلع أوتوماتيكي (تقسيم + أفيز + أماكن) حسب القواعد.
///
/// [pieceLengthsOverride] لو موجودة (مجموعها = طول الضلع) تُستخدم كتقسيم يدوي.
/// [avezPerPieceOverride] لو موجودة (بنفس عدد القطع) تُستخدم كأعداد أفيز يدوية.
///   عنصر null داخلها = حساب تلقائي للقطعة دي.
/// [avezPositionsOverride] لو موجودة تُستخدم كأماكن أفيز يدوية (نسب 0..1).
BalconySideLayout layoutSide(
  double sideLength, {
  List<double>? pieceLengthsOverride,
  List<int?>? avezPerPieceOverride,
  List<double>? avezPositionsOverride,
}) {
  if (sideLength <= 0 || sideLength.isNaN || sideLength.isInfinite) {
    return const BalconySideLayout(
      sideLength: 0,
      pieces: [],
      avezCount: 0,
      avezPositions: [],
      jointPositions: [],
    );
  }

  var lengths = pieceLengthsOverride;
  if (lengths == null || lengths.isEmpty) {
    lengths = splitSideLength(sideLength);
  } else {
    lengths = lengths.where((l) => l > 0).toList();
    if (lengths.isEmpty) lengths = splitSideLength(sideLength);
  }

  final pieces = <BalconyPiece>[];
  final autoPositions = <double>[];
  var cursor = 0.0;
  var totalAvez = 0;
  for (var i = 0; i < lengths.length; i++) {
    final len = lengths[i];
    final start = cursor / sideLength;
    cursor += len;
    final end = (i == lengths.length - 1) ? 1.0 : (cursor / sideLength);
    final override =
        (avezPerPieceOverride != null && i < avezPerPieceOverride.length)
            ? avezPerPieceOverride[i]
            : null;
    final count = override != null
        ? (override < 0 ? 0 : override)
        : avezForPiece(len);
    totalAvez += count;
    pieces.add(
      BalconyPiece(length: len, avezCount: count, start: start, end: end),
    );
    autoPositions.addAll(_evenPositions(count, start, end));
  }

  final joints = <double>[];
  var acc = 0.0;
  for (var i = 0; i < lengths.length - 1; i++) {
    acc += lengths[i];
    joints.add((acc / sideLength).clamp(0.0, 1.0));
  }

  final positions =
      (avezPositionsOverride != null && avezPositionsOverride.isNotEmpty)
          ? (avezPositionsOverride.toList()..sort())
          : autoPositions;

  return BalconySideLayout(
    sideLength: sideLength,
    pieces: pieces,
    avezCount: totalAvez,
    avezPositions: positions,
    jointPositions: joints,
  );
}

/// إجمالي الأفيز التلقائي لقائمة أضلاع.
int autoAvezForSides(List<double> sides) {
  var total = 0;
  for (final s in sides) {
    total += layoutSide(s).avezCount;
  }
  return total;
}

/// وصف تقسيم ضلع (للعرض) مثل "4م + 4م (3+3 أفيز)"، أو فارغ لو قطعة واحدة.
String sideBreakdownLabel(double sideLength) {
  final lay = layoutSide(sideLength);
  if (!lay.isSplit) return '';
  final parts = lay.pieces
      .map((p) => '${_fmtLen(p.length)}م (${p.avezCount})')
      .join(' + ');
  return parts;
}
