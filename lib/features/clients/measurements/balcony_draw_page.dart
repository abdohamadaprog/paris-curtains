part of 'paris_client_measurements_page.dart';

/// نتيجة صفحة رسم البلكونة: أطوال الأضلاع + تعديلات يدوية اختيارية + شكل مرسوم.
class _BalconyDrawResult {
  const _BalconyDrawResult({
    required this.sideLengths,
    this.sidePieceSplits,
    this.sidePieceAvez,
    this.shapePoints,
  });
  final List<double> sideLengths;
  final List<List<double>?>? sidePieceSplits;
  final List<List<int?>?>? sidePieceAvez;

  /// نقاط الشكل المرسوم (للرسم فقط). null = تخطيط تخطيطي افتراضي.
  final List<Offset>? shapePoints;
}

/// صفحة رسم البلكونة بنظام شبكة ٥٠ سم (وضع الرسم الوحيد).
class _BalconyDrawPage extends StatefulWidget {
  const _BalconyDrawPage({
    this.initialLengths,
    this.initialSplits,
    this.initialPieceAvez,
    this.initialShapePoints,
  });

  /// أطوال أضلاع مبدئية (لو بتعديل بلكونة موجودة).
  final List<double>? initialLengths;
  final List<List<double>?>? initialSplits;
  final List<List<int?>?>? initialPieceAvez;

  /// شكل مرسوم سابق (إن وجد) لاستعادته بدل التخطيط الافتراضي.
  final List<Offset>? initialShapePoints;

  @override
  State<_BalconyDrawPage> createState() => _BalconyDrawPageState();
}

class _BalconyDrawPageState extends State<_BalconyDrawPage> {
  /// مسار الشبكة (إحداثيات نقط الشبكة: كل خطوة = 0.5م).
  final List<math.Point<int>> _gridPath = [];

  /// الشكل المقوّم (نقاط متتابعة) كما رُسم، للرسم في المعاينة.
  /// null = اعرض تخطيطًا تخطيطيًا افتراضيًا من الأطوال.
  List<Offset>? _shapePoints;

  /// أطوال الأضلاع الحالية (بالمتر) بعد التقويم/الضبط.
  List<double> _lengths = [3.0];
  List<TextEditingController> _ctrls = [];

  /// تعديلات يدوية اختيارية لكل ضلع (تقسيم/أفيز القطع).
  List<List<double>?> _splits = [null];
  List<List<int?>?> _pieceAvez = [null];

  /// يوجد شكل معتمد/جاهز للمعاينة.
  bool _hasShape = false;

  /// بنعدّل شكل محفوظ على الشبكة بدل ما نرسم من الصفر.
  bool _editingShape = false;

  /// مؤشر النقطة اللي المستخدم بيسحبها أثناء التعديل (إن وجدت).
  int? _draggingPoint;

  /// تكبير مساحة الرسم (إخفاء لوحة التفاصيل) للمقاسات الكبيرة.
  bool _canvasExpanded = false;

  @override
  void initState() {
    super.initState();
    final init = widget.initialLengths?.where((l) => l > 0).toList();
    if (init != null && init.isNotEmpty) {
      final shp = widget.initialShapePoints;
      final hasSavedShape = shp != null && shp.length == init.length + 1;
      _setLengths(init, markShape: hasSavedShape, keepOverrides: false);
      _splits = List<List<double>?>.generate(init.length, (i) {
        final s = widget.initialSplits;
        if (s != null && i < s.length && s[i] != null) {
          return List<double>.from(s[i]!);
        }
        return null;
      });
      _pieceAvez = List<List<int?>?>.generate(init.length, (i) {
        final a = widget.initialPieceAvez;
        if (a != null && i < a.length && a[i] != null) {
          return List<int?>.from(a[i]!);
        }
        return null;
      });
      if (hasSavedShape) {
        _shapePoints = List<Offset>.from(shp);
        // الشكل المحفوظ يرجع على الشبكة كنقط قابلة للسحب/الزيادة،
        // فالتعديل بيكون على نفس الرسم من غير مسحه وإعادة رسمه.
        _restoreGridPathFromShape();
        _hasShape = true;
        _editingShape = _gridPath.length >= 2;
      } else {
        // من غير شكل مرسوم محفوظ: افتح وضع شبكة ٥٠ سم مباشرة عشان يقدر يرسم.
        _shapePoints = null;
        _hasShape = false;
        _editingShape = false;
        _gridPath.clear();
      }
      setState(() {});
    } else {
      _setLengths([3.0], markShape: false);
    }
  }

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _setLengths(
    List<double> lengths, {
    bool? markShape,
    bool keepOverrides = false,
  }) {
    for (final c in _ctrls) {
      c.dispose();
    }
    final safe = lengths.isEmpty ? [3.0] : lengths;
    _lengths = safe.map((l) => l <= 0 ? 1.0 : l).toList();
    _ctrls = _lengths.map((l) => TextEditingController(text: _fmt(l))).toList();
    if (keepOverrides) {
      while (_splits.length < _lengths.length) {
        _splits.add(null);
      }
      while (_pieceAvez.length < _lengths.length) {
        _pieceAvez.add(null);
      }
      if (_splits.length > _lengths.length) {
        _splits = _splits.sublist(0, _lengths.length);
      }
      if (_pieceAvez.length > _lengths.length) {
        _pieceAvez = _pieceAvez.sublist(0, _lengths.length);
      }
    } else {
      _splits = List<List<double>?>.generate(_lengths.length, (_) => null);
      _pieceAvez = List<List<int?>?>.generate(_lengths.length, (_) => null);
    }
    if (markShape != null) _hasShape = markShape;
    setState(() {});
  }

  /// يحوّل نقاط الشكل المحفوظ (بكسلات الشبكة) لنقاط شبكة قابلة للتعديل.
  void _restoreGridPathFromShape() {
    _gridPath.clear();
    final shp = _shapePoints;
    if (shp == null) return;
    for (final p in shp) {
      final gp = math.Point<int>(
        (p.dx / _gridCellPx).round(),
        (-p.dy / _gridCellPx).round(),
      );
      if (_gridPath.isEmpty || _gridPath.last != gp) _gridPath.add(gp);
    }
  }

  /// يعيد حساب الأطوال ونقاط الشكل من مسار الشبكة الحالي،
  /// من غير ما يخرج المستخدم من وضع تعديل الشكل.
  void _applyGridGeometry() {
    if (_gridPath.length < 2) return;
    final pts = <Offset>[];
    final lengths = <double>[];
    for (final gp in _gridPath) {
      pts.add(Offset(gp.x * _gridCellPx, -gp.y * _gridCellPx));
    }
    for (var i = 0; i < _gridPath.length - 1; i++) {
      lengths.add(
        double.parse(
          _segmentMeters(_gridPath[i], _gridPath[i + 1]).toStringAsFixed(2),
        ),
      );
    }
    for (final c in _ctrls) {
      c.dispose();
    }
    _lengths = lengths;
    _ctrls = _lengths.map((l) => TextEditingController(text: _fmt(l))).toList();
    // تغيير هندسة الشكل يلغي التقسيم اليدوي اللي كان مبني على الأطوال القديمة.
    _splits = List<List<double>?>.generate(_lengths.length, (_) => null);
    _pieceAvez = List<List<int?>?>.generate(_lengths.length, (_) => null);
    _shapePoints = pts;
    _hasShape = true;
    _draggingPoint = null;
  }

  String _fmt(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v
        .toStringAsFixed(2)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }

  void _syncLengthsFromCtrls() {
    _lengths = List<double>.generate(_ctrls.length, (i) {
      final v = _Measurement.toDouble(_ctrls[i].text);
      return v <= 0 ? 0.0 : v;
    });
    // لو المقاس اتغير عن تقسيم يدوي، التوزيع التلقائي أنسب
    for (var i = 0; i < _lengths.length; i++) {
      final sp = i < _splits.length ? _splits[i] : null;
      if (sp != null && _lengths[i] > 0) {
        final sum = sp.fold<double>(0, (a, b) => a + b);
        if ((sum - _lengths[i]).abs() > 0.05) {
          _splits[i] = null;
          _pieceAvez[i] = null;
        }
      }
    }
    setState(() {});
  }

  // ------------------------------- شبكة النقط (50 سم) ---------------------

  static const double _gridStepMeters = 0.5;
  static const double _gridCellPx = 30.0;

  Offset _gridOrigin(Size size) {
    // حط (0,0) للشبكة قريب من أسفل-يسار مع هامش، عشان الرسم يطلع فوق ويمين بشكل طبيعي
    const margin = 28.0;
    final ox = margin + _gridCellPx * 2;
    final oy = size.height - margin - _gridCellPx * 2;
    return Offset(
      ox.clamp(margin, size.width - margin),
      oy.clamp(margin, size.height - margin),
    );
  }

  math.Point<int> _snapToGrid(Offset local, Size size) {
    final o = _gridOrigin(size);
    final gx = ((local.dx - o.dx) / _gridCellPx).round();
    final gy = ((o.dy - local.dy) / _gridCellPx).round(); // y لأعلى = موجب
    return math.Point<int>(gx, gy);
  }

  bool _isAlignedStep(math.Point<int> from, math.Point<int> to) {
    final dx = to.x - from.x;
    final dy = to.y - from.y;
    if (dx == 0 && dy == 0) return false;
    // أفقي/رأسي أو قطري 45° (نفس عدد الخطوات)
    return dx == 0 || dy == 0 || dx.abs() == dy.abs();
  }

  double _segmentMeters(math.Point<int> from, math.Point<int> to) {
    final dx = (to.x - from.x).abs();
    final dy = (to.y - from.y).abs();
    final steps = math.max(dx, dy);
    if (dx != 0 && dy != 0) {
      // قطري 45°
      return steps * _gridStepMeters * math.sqrt2;
    }
    return steps * _gridStepMeters;
  }

  void _onGridTap(TapUpDetails d, Size size) {
    final p = _snapToGrid(d.localPosition, size);
    setState(() {
      if (_editingShape && _gridPath.length >= 2) {
        // النقر على نقطة موجودة معناه سحب/تعديل، مش إضافة ضلع جديد.
        if (_nearestGridPointIndex(d.localPosition, size) != null) return;
        final last = _gridPath.last;
        if (p == last || !_isAlignedStep(last, p)) return;
        _gridPath.add(p);
        _applyGridGeometry();
        return;
      }
      if (_hasShape) return; // شكل معتمد: امسح الأول لو عايز ترسم من جديد
      if (_gridPath.isEmpty) {
        _gridPath.add(p);
      } else {
        final last = _gridPath.last;
        if (p == last) return;
        if (_isAlignedStep(last, p)) {
          _gridPath.add(p);
        } else {
          // مش على استقامة 0/90/45 — تجاهل النقرة عشان نحافظ على زوايا صحيحة
          return;
        }
      }
      _hasShape = false;
      _shapePoints = null;
    });
  }

  /// أقرب نقطة في المسار للّمس، لو دخل في نطاق الإصبع.
  int? _nearestGridPointIndex(Offset local, Size size) {
    const radius = 18.0;
    var best = radius;
    int? found;
    final o = _gridOrigin(size);
    for (var i = 0; i < _gridPath.length; i++) {
      final gp = _gridPath[i];
      final p = Offset(o.dx + gp.x * _gridCellPx, o.dy - gp.y * _gridCellPx);
      final d = (p - local).distance;
      if (d < best) {
        best = d;
        found = i;
      }
    }
    return found;
  }

  /// النقطة المتحركة لازم تفضل على استقامة 0/90/45 مع جيرانها.
  bool _canMovePoint(int index, math.Point<int> next) {
    if (next == _gridPath[index]) return true;
    if (index > 0) {
      if (next == _gridPath[index - 1]) return false;
      if (!_isAlignedStep(_gridPath[index - 1], next)) return false;
    }
    if (index < _gridPath.length - 1) {
      if (next == _gridPath[index + 1]) return false;
      if (!_isAlignedStep(next, _gridPath[index + 1])) return false;
    }
    return true;
  }

  void _startPointDrag(DragStartDetails d, Size size) {
    if (!_editingShape) return;
    final idx = _nearestGridPointIndex(d.localPosition, size);
    if (idx == null) return;
    setState(() => _draggingPoint = idx);
  }

  void _updatePointDrag(DragUpdateDetails d, Size size) {
    final idx = _draggingPoint;
    if (!_editingShape || idx == null || idx >= _gridPath.length) return;
    final p = _snapToGrid(d.localPosition, size);
    if (p == _gridPath[idx] || !_canMovePoint(idx, p)) return;
    setState(() {
      _gridPath[idx] = p;
      _applyGridGeometry();
    });
  }

  void _endPointDrag(DragEndDetails _) {
    if (_draggingPoint == null) return;
    setState(() => _draggingPoint = null);
  }

  void _undoGrid() {
    if (_gridPath.isEmpty) return;
    setState(() {
      _gridPath.removeLast();
      if (_editingShape && _gridPath.length >= 2) {
        // التراجع أثناء تعديل شكل محفوظ لسه بيحتفظ بالشكل المعدّل.
        _applyGridGeometry();
        return;
      }
      _editingShape = false;
      _hasShape = false;
      _shapePoints = null;
    });
  }

  bool _commitGridPath({bool notify = true}) {
    if (_gridPath.length < 2) return false;
    void apply() {
      _applyGridGeometry();
      _editingShape = false;
      _draggingPoint = null;
      _gridPath.clear();
    }

    if (notify) {
      setState(apply);
    } else {
      apply();
    }
    return true;
  }

  void _finishGrid() {
    _commitGridPath();
  }

  double _gridTotalMeters() {
    var total = 0.0;
    for (int i = 0; i < _gridPath.length - 1; i++) {
      total += _segmentMeters(_gridPath[i], _gridPath[i + 1]);
    }
    return total;
  }

  // ------------------------------- قوالب سريعة -----------------------------

  void _applyPreset(List<double> preset) {
    _gridPath.clear();
    _shapePoints = null;
    _editingShape = false;
    _draggingPoint = null;
    _setLengths(preset, markShape: true);
  }

  // ------------------------------- تحرير الأضلاع ---------------------------

  void _addSide() {
    if (_ctrls.length >= 8) return;
    setState(() {
      final canEditShape =
          (_editingShape || (_hasShape && _shapePoints != null)) &&
          _ctrls.length < 8;
      if (canEditShape) {
        if (_gridPath.length < 2 && _shapePoints != null) {
          _restoreGridPathFromShape();
        }
        if (_gridPath.isNotEmpty) {
          final last = _gridPath.last;
          math.Point<int> dir;
          if (_gridPath.length >= 2) {
            final prev = _gridPath[_gridPath.length - 2];
            final dx = last.x - prev.x;
            final dy = last.y - prev.y;
            final steps = math.max(dx.abs(), dy.abs());
            dir = steps == 0
                ? const math.Point<int>(1, 0)
                : math.Point<int>((dx / steps).round(), (dy / steps).round());
          } else {
            dir = const math.Point<int>(1, 0);
          }
          // الضلع الجديد ١ م = خطوتين على الشبكة، بنكمّل نفس اتجاه آخر ضلع.
          _gridPath.add(
            math.Point<int>(last.x + dir.x * 2, last.y + dir.y * 2),
          );
          _applyGridGeometry();
          _editingShape = true;
          return;
        }
      }
      _lengths.add(1.0);
      _ctrls.add(TextEditingController(text: '1.00'));
      _splits.add(null);
      _pieceAvez.add(null);
      // الشكل المرسوم مربوط بعدد الأضلاع — تغييره هيكسره، فنعرض تخطيط افتراضي
      _shapePoints = null;
      _gridPath.clear();
      _hasShape = true;
      _editingShape = false;
    });
  }

  void _removeSide(int index) {
    if (_ctrls.length <= 1) return;
    setState(() {
      final canEditShape =
          index == _ctrls.length - 1 &&
          (_editingShape || (_hasShape && _shapePoints != null));
      if (canEditShape) {
        if (_gridPath.length < 2 && _shapePoints != null) {
          _restoreGridPathFromShape();
        }
        if (_gridPath.length >= 3) {
          _gridPath.removeLast();
          _applyGridGeometry();
          _editingShape = true;
          return;
        }
      }
      _ctrls[index].dispose();
      _ctrls.removeAt(index);
      _lengths.removeAt(index);
      if (index < _splits.length) _splits.removeAt(index);
      if (index < _pieceAvez.length) _pieceAvez.removeAt(index);
      _shapePoints = null;
      _gridPath.clear();
      _editingShape = false;
    });
  }

  void _clearDrawing() {
    setState(() {
      _gridPath.clear();
      _shapePoints = null;
      _hasShape = false;
      _editingShape = false;
      _draggingPoint = null;
    });
  }

  /// يرجّع شكل محفوظ للشبكة للتعديل من غير ما يمسحه.
  void _startEditingShape() {
    if (_shapePoints == null) {
      _clearDrawing();
      return;
    }
    setState(() {
      _restoreGridPathFromShape();
      _hasShape = true;
      _editingShape = _gridPath.length >= 2;
      _draggingPoint = null;
    });
  }

  void _apply() {
    if ((!_hasShape || _editingShape) && _gridPath.length >= 2) {
      // لو المستخدم عدّل الشكل وماعتمدش "اعتماد الشكل"، نعتمده تلقائيًا.
      _commitGridPath(notify: false);
    }
    _syncLengthsFromCtrls();
    final indices = <int>[];
    for (var i = 0; i < _lengths.length; i++) {
      if (_lengths[i] > 0) indices.add(i);
    }
    if (indices.isEmpty) return;
    final clean = <double>[];
    final splits = <List<double>?>[];
    final avez = <List<int?>?>[];
    for (final i in indices) {
      clean.add(_lengths[i]);
      splits.add(i < _splits.length ? _splits[i] : null);
      avez.add(i < _pieceAvez.length ? _pieceAvez[i] : null);
    }
    List<Offset>? outShape;
    if (_hasShape &&
        _shapePoints != null &&
        _shapePoints!.length == clean.length + 1) {
      outShape = List<Offset>.from(_shapePoints!);
    }
    Navigator.of(context).pop(
      _BalconyDrawResult(
        sideLengths: clean,
        sidePieceSplits: splits,
        sidePieceAvez: avez,
        shapePoints: outShape,
      ),
    );
  }

  // ------------------------------- واجهة المستخدم --------------------------

  @override
  Widget build(BuildContext context) {
    final gold = _gold;
    final panel = _panel;
    final line = _line;
    final muted = _muted;
    final cyan = AppPalette.cyan;

    final total = _lengths.fold<double>(0, (a, b) => a + (b > 0 ? b : 0));
    var totalAvez = 0;
    for (var i = 0; i < _lengths.length; i++) {
      if (_lengths[i] > 0) {
        totalAvez += layoutSide(
          _lengths[i],
          pieceLengthsOverride: i < _splits.length ? _splits[i] : null,
          avezPerPieceOverride: i < _pieceAvez.length ? _pieceAvez[i] : null,
        ).avezCount;
      }
    }

    final sideCount = _lengths.where((l) => l > 0).length;
    final fabric = total * 1.5;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: _canvasExpanded
            ? null
            : AppBar(
                backgroundColor: _panel,
                elevation: 0,
                scrolledUnderElevation: 0,
                titleSpacing: 0,
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            cyan.withValues(alpha: 0.22),
                            gold.withValues(alpha: 0.14),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: cyan.withValues(alpha: 0.25)),
                        boxShadow: [
                          BoxShadow(
                            color: cyan.withValues(alpha: 0.10),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Icon(Icons.grid_on_rounded, color: cyan, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'رسم البلكونة (شبكة ٥٠ سم)',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15.5,
                            ),
                          ),
                          Text(
                            '${_toArabic(sideCount)} أضلاع • ${_fmtAr(total)} م • ${_toArabic(totalAvez)} أفيز',
                            style: TextStyle(
                              color: muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                leading: IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                actions: [
                  IconButton(
                    tooltip: _canvasExpanded
                        ? 'إظهار التفاصيل'
                        : 'ملء الشاشة بالرسم',
                    onPressed: () =>
                        setState(() => _canvasExpanded = !_canvasExpanded),
                    icon: Icon(
                      _canvasExpanded
                          ? Icons.fullscreen_exit_rounded
                          : Icons.fullscreen_rounded,
                      color: cyan,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: FilledButton.icon(
                      onPressed: _apply,
                      style: FilledButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: _bg,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 36),
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text(
                        'اعتماد',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
        body: SafeArea(
          top: _canvasExpanded,
          bottom: false,
          child: Column(
            children: [
              Expanded(
                flex: _canvasExpanded ? 1 : 13,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    10,
                    _canvasExpanded ? 8 : 8,
                    10,
                    _canvasExpanded ? 8 : 6,
                  ),
                  child: _buildCanvas(
                    total: total,
                    totalAvez: totalAvez,
                    sideCount: sideCount,
                    fabric: fabric,
                    gold: gold,
                    cyan: cyan,
                    muted: muted,
                    line: line,
                  ),
                ),
              ),
              if (!_canvasExpanded) ...[
                _buildPresets(cyan),
                const SizedBox(height: 4),
                Expanded(
                  flex: 7,
                  child: _buildDetailsPanel(
                    total: total,
                    totalAvez: totalAvez,
                    fabric: fabric,
                    gold: gold,
                    panel: panel,
                    line: line,
                    muted: muted,
                    cyan: cyan,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCanvas({
    required double total,
    required int totalAvez,
    required int sideCount,
    required double fabric,
    required Color gold,
    required Color cyan,
    required Color muted,
    required Color line,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _inset,
            _insetAlt.withValues(alpha: 0.96),
            _panel.withValues(alpha: 0.92),
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cyan.withValues(alpha: 0.30), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: cyan.withValues(alpha: 0.10),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: _bg.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final sz = Size(constraints.maxWidth, constraints.maxHeight);
          final drawingPath =
              (!_hasShape || _editingShape) && _gridPath.isNotEmpty;
          return Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.2, -0.4),
                      radius: 1.2,
                      colors: [
                        cyan.withValues(alpha: 0.06),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              if (_hasShape && !_editingShape)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _DrawPreviewPainter(
                      lengths: List<double>.from(_lengths),
                      shapePoints: _shapePoints,
                      layouts: [
                        for (var i = 0; i < _lengths.length; i++)
                          layoutSide(
                            _lengths[i],
                            pieceLengthsOverride: i < _splits.length
                                ? _splits[i]
                                : null,
                            avezPerPieceOverride: i < _pieceAvez.length
                                ? _pieceAvez[i]
                                : null,
                          ),
                      ],
                    ),
                  ),
                ),
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _onGridTap(d, sz),
                  onPanStart: (d) => _startPointDrag(d, sz),
                  onPanUpdate: (d) => _updatePointDrag(d, sz),
                  onPanEnd: _endPointDrag,
                  child: CustomPaint(
                    painter: _hasShape && !_editingShape
                        ? null
                        : _GridPainter(
                            origin: _gridOrigin(sz),
                            cell: _gridCellPx,
                            size: sz,
                            path: List.of(_gridPath),
                            activeMeters: drawingPath
                                ? _gridTotalMeters()
                                : null,
                          ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
              if (!_hasShape && _gridPath.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: _panel.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cyan.withValues(alpha: 0.20)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  cyan.withValues(alpha: 0.22),
                                  gold.withValues(alpha: 0.12),
                                ],
                              ),
                            ),
                            child: Icon(
                              Icons.grid_on_rounded,
                              color: cyan,
                              size: 30,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'ابدأ الرسم على الشبكة',
                            style: TextStyle(
                              color: _text,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'اضغط نقط متجاورة بالترتيب (أفقي/رأسي أو قطري ٤٥°)\nكل خطوة = ٠٫٥ م • الخط القطري ≈ ٠٫٧١ م',
                            style: TextStyle(
                              color: muted,
                              fontSize: 11.5,
                              height: 1.35,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 8,
                left: 8,
                right: 8,
                child: Row(
                  children: [
                    _glassBtn(
                      icon: Icons.refresh_rounded,
                      label: 'مسح',
                      onTap: _clearDrawing,
                      color: muted,
                    ),
                    const SizedBox(width: 6),
                    _glassIconBtn(
                      icon: _canvasExpanded
                          ? Icons.fullscreen_exit_rounded
                          : Icons.fullscreen_rounded,
                      tooltip: _canvasExpanded ? 'تصغير' : 'ملء الشاشة',
                      onTap: () =>
                          setState(() => _canvasExpanded = !_canvasExpanded),
                      color: cyan,
                    ),
                    const Spacer(),
                    if (_editingShape)
                      _infoPill(
                        'عدّل الشكل: اسحب النقطة أو أضف نقط',
                        gold,
                        icon: Icons.edit_note_rounded,
                      )
                    else if (drawingPath)
                      _infoPill(
                        '${_toArabic(_gridPath.length)} نقط • ${_fmtAr(_gridTotalMeters())} م',
                        cyan,
                        icon: Icons.straighten_rounded,
                      )
                    else if (_hasShape)
                      _infoPill(
                        '${_toArabic(sideCount)} أضلاع • ${_toArabic(totalAvez)} أفيز',
                        gold,
                        icon: Icons.check_circle_rounded,
                      )
                    else
                      _infoPill(
                        'شبكة ٥٠ سم',
                        cyan,
                        icon: Icons.grid_on_rounded,
                      ),
                  ],
                ),
              ),
              if ((!_hasShape || _editingShape) && _gridPath.isNotEmpty)
                Positioned(
                  bottom: 8,
                  left: 8,
                  right: 8,
                  child: Row(
                    children: [
                      _glassBtn(
                        icon: Icons.undo_rounded,
                        label: 'تراجع',
                        onTap: _undoGrid,
                        color: muted,
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: _gridPath.length >= 2 ? _finishGrid : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: gold,
                          foregroundColor: _bg,
                          disabledBackgroundColor: gold.withValues(alpha: 0.35),
                          disabledForegroundColor: _bg.withValues(alpha: 0.6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          minimumSize: const Size(0, 38),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const Text(
                          'اعتماد الشكل',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_canvasExpanded)
                Positioned(
                  bottom: 8,
                  left: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    decoration: BoxDecoration(
                      color: _panel.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: line.withValues(alpha: 0.8)),
                      boxShadow: [
                        BoxShadow(
                          color: _bg.withValues(alpha: 0.35),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _miniStat('الإجمالي', '${_fmtAr(total)} م', cyan),
                            _miniStat(
                              'الأفيز',
                              '${_toArabic(totalAvez)}',
                              gold,
                            ),
                            _miniStat(
                              'القماش',
                              '${_fmtAr(fabric)} م',
                              AppPalette.cyanLight,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    setState(() => _canvasExpanded = false),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _hasShape ? cyan : muted,
                                  side: BorderSide(
                                    color: _hasShape
                                        ? cyan.withValues(alpha: 0.35)
                                        : line,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: Icon(
                                  _hasShape
                                      ? Icons.edit_note_rounded
                                      : Icons.tune_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  _hasShape ? 'تعديل الأضلاع' : 'التفاصيل',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: FilledButton.icon(
                                onPressed: _apply,
                                style: FilledButton.styleFrom(
                                  backgroundColor: gold,
                                  foregroundColor: _bg,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                ),
                                label: const Text(
                                  'اعتماد الشكل والمقاسات',
                                  style: TextStyle(fontWeight: FontWeight.w900),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              if (!_canvasExpanded && _hasShape && !_editingShape)
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: _glassBtn(
                    icon: _shapePoints != null
                        ? Icons.edit_note_rounded
                        : Icons.grid_on_rounded,
                    label: _shapePoints != null
                        ? 'تعديل الشكل'
                        : 'ارسم من جديد',
                    onTap: _startEditingShape,
                    color: AppPalette.cyan,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPresets(Color cyan) {
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          _presetChip('ضلع', [3.0], cyan),
          _presetChip('L ضلعين', [3.0, 2.0], cyan),
          _presetChip('U 3 أضلاع', [1.5, 3.0, 1.5], cyan),
          _presetChip('4 أضلاع', [1.5, 3.0, 1.5, 3.0], cyan),
          _presetChip('5 أضلاع مفتوح', [1.2, 2.0, 2.5, 2.0, 1.2], cyan),
        ],
      ),
    );
  }

  Widget _buildDetailsPanel({
    required double total,
    required int totalAvez,
    required double fabric,
    required Color gold,
    required Color panel,
    required Color line,
    required Color muted,
    required Color cyan,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: panel,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: line)),
        boxShadow: [
          BoxShadow(
            color: _bg.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: line,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
            child: Row(
              children: [
                Icon(Icons.straighten_rounded, color: cyan, size: 18),
                const SizedBox(width: 6),
                Text(
                  'الأضلاع والمقاسات',
                  style: TextStyle(
                    color: _text,
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'حذف آخر ضلع',
                  visualDensity: VisualDensity.compact,
                  onPressed: _ctrls.length > 1
                      ? () => _removeSide(_ctrls.length - 1)
                      : null,
                  icon: Icon(
                    Icons.remove_circle_outline,
                    color: muted,
                    size: 20,
                  ),
                ),
                IconButton(
                  tooltip: 'إضافة ضلع',
                  visualDensity: VisualDensity.compact,
                  onPressed: _ctrls.length < 8 ? _addSide : null,
                  icon: Icon(Icons.add_circle_outline, color: gold, size: 20),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              itemCount: _ctrls.length,
              itemBuilder: (context, i) {
                final len = i < _lengths.length ? _lengths[i] : 0.0;
                final lay = layoutSide(
                  len,
                  pieceLengthsOverride: i < _splits.length ? _splits[i] : null,
                  avezPerPieceOverride: i < _pieceAvez.length
                      ? _pieceAvez[i]
                      : null,
                );
                final split = lay.isSplit
                    ? lay.pieces
                          .map((p) => '${_fmt(p.length)}م→${p.avezCount}')
                          .join(' + ')
                    : null;
                final tuned =
                    (i < _splits.length && _splits[i] != null) ||
                    (i < _pieceAvez.length && _pieceAvez[i] != null);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_insetAlt, _inset.withValues(alpha: 0.9)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: tuned
                          ? gold.withValues(alpha: 0.35)
                          : line.withValues(alpha: 0.9),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              cyan.withValues(alpha: 0.22),
                              cyan.withValues(alpha: 0.10),
                            ],
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: cyan.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          _toArabic(i + 1),
                          style: TextStyle(
                            color: cyan,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _sideLabel(i, _ctrls.length),
                              style: TextStyle(
                                color: _text,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                            Text(
                              split != null
                                  ? 'تقسيم: $split = ${lay.avezCount} أفيز'
                                  : '${lay.avezCount} أفيز',
                              style: TextStyle(
                                color: split != null ? gold : muted,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'تقسيم/أفيز يدوي',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _editSideConfig(i),
                        icon: Icon(
                          Icons.tune_rounded,
                          size: 18,
                          color: tuned ? gold : muted,
                        ),
                      ),
                      SizedBox(
                        width: 98,
                        child: TextField(
                          controller: _ctrls[i],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textAlign: TextAlign.center,
                          onChanged: (_) => _syncLengthsFromCtrls(),
                          style: TextStyle(
                            color: _text,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            suffixText: 'م',
                            suffixStyle: TextStyle(color: muted, fontSize: 11),
                            filled: true,
                            fillColor: _panel,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: line),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: line),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                color: cyan.withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            decoration: BoxDecoration(
              color: _bg,
              border: Border(top: BorderSide(color: line)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _miniStat('الإجمالي', '${_fmtAr(total)} م', cyan),
                      _miniStat('الأفيز', '${_toArabic(totalAvez)} أفيز', gold),
                      _miniStat(
                        'القماش',
                        '${_fmtAr(fabric)} م',
                        AppPalette.cyanLight,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: _apply,
                      style: FilledButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: _bg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.check_circle_rounded),
                      label: const Text(
                        'اعتماد الشكل والمقاسات',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _sideLabel(int index, int total) {
    if (total == 1) return 'الواجهة';
    if (total == 2) return index == 0 ? 'الواجهة' : 'الجانب';
    if (total == 3) return ['الواجهة', 'اليمين', 'الشمال'][index];
    if (total == 4) return ['الواجهة', 'اليمين', 'الشمال', 'الخلفي'][index];
    return 'ضلع ${_toArabic(index + 1)}';
  }

  Widget _presetChip(String label, List<double> preset, Color color) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ActionChip(
        avatar: Icon(Icons.auto_awesome_mosaic_rounded, size: 15, color: color),
        label: Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
        backgroundColor: color.withValues(alpha: 0.10),
        side: BorderSide(color: color.withValues(alpha: 0.30)),
        onPressed: () => _applyPreset(preset),
      ),
    );
  }

  Widget _glassBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color color,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: _panel.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _line.withValues(alpha: 0.8)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glassIconBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: _panel.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _line.withValues(alpha: 0.8)),
          ),
          child: Icon(icon, size: 17, color: color),
        ),
      ),
    );
  }

  Widget _infoPill(String text, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _panel.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: TextStyle(color: _muted, fontSize: 10.5)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w900,
            fontSize: 14.5,
          ),
        ),
      ],
    );
  }

  Future<void> _editSideConfig(int index) async {
    if (index < 0 || index >= _lengths.length) return;
    final sideLen = _lengths[index] <= 0 ? 1.0 : _lengths[index];
    var split = index < _splits.length ? _splits[index] : null;
    var avecOv = index < _pieceAvez.length ? _pieceAvez[index] : null;

    List<double> currentPieceLens() {
      if (split != null && split!.isNotEmpty) return List<double>.from(split!);
      return splitSideLength(sideLen);
    }

    List<int?> currentAvez(int piecesCount) {
      final base = List<int?>.generate(piecesCount, (_) => null);
      if (avecOv != null) {
        for (var i = 0; i < piecesCount && i < avecOv!.length; i++) {
          base[i] = avecOv![i];
        }
      }
      return base;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        var piecesCount = currentPieceLens().length;
        var pieceAvezLocal = currentAvez(piecesCount);
        var manualSplit = split != null;
        return StatefulBuilder(
          builder: (ctx, setM) {
            List<double> lens() {
              if (manualSplit &&
                  split != null &&
                  split!.length == piecesCount) {
                return List<double>.from(split!);
              }
              if (piecesCount <= 1) return [sideLen];
              final each = sideLen / piecesCount;
              return List<double>.generate(
                piecesCount,
                (_) => double.parse(each.toStringAsFixed(4)),
              );
            }

            final ls = lens();
            int avezFor(int i) {
              final ov = (i < pieceAvezLocal.length) ? pieceAvezLocal[i] : null;
              return ov ?? (i < ls.length ? layoutSide(ls[i]).avezCount : 0);
            }

            void applyAndClose({bool reset = false}) {
              if (reset) {
                split = null;
                avecOv = null;
              } else {
                if (piecesCount <= 1) {
                  split = null;
                } else {
                  split = ls;
                  manualSplit = true;
                }
                final hasAny = pieceAvezLocal.any((v) => v != null);
                avecOv = hasAny ? List<int?>.from(pieceAvezLocal) : null;
              }
              setState(() {
                if (index < _splits.length) _splits[index] = split;
                if (index < _pieceAvez.length) _pieceAvez[index] = avecOv;
              });
              Navigator.of(ctx).pop();
            }

            return Directionality(
              textDirection: TextDirection.rtl,
              child: Container(
                margin: EdgeInsets.only(
                  top: MediaQuery.of(ctx).size.height * 0.18,
                ),
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                ),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(22),
                  ),
                  border: Border(top: BorderSide(color: _line)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: _line,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'تعديل ضلع ${_toArabic(index + 1)} — ${_fmtAr(sideLen)} م',
                          style: TextStyle(
                            color: _text,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'حرر التقسيم وعدد الأفيز لكل قطعة (أو ارجع للتلقائي).',
                          style: TextStyle(color: _muted, fontSize: 11.5),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              'عدد القطع (تقسيم)',
                              style: TextStyle(
                                color: _muted,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: piecesCount > 1
                                  ? () => setM(() {
                                      piecesCount -= 1;
                                      pieceAvezLocal = currentAvez(piecesCount);
                                      if (piecesCount <= 1) {
                                        manualSplit = false;
                                        split = null;
                                      } else {
                                        split = null;
                                        manualSplit = true;
                                      }
                                    })
                                  : null,
                              icon: Icon(
                                Icons.remove_circle_outline,
                                color: _muted,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppPalette.cyan.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _toArabic(piecesCount),
                                style: TextStyle(
                                  color: AppPalette.cyan,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: piecesCount < 6
                                  ? () => setM(() {
                                      piecesCount += 1;
                                      final old = List<int?>.from(
                                        pieceAvezLocal,
                                      );
                                      pieceAvezLocal = List<int?>.generate(
                                        piecesCount,
                                        (_) => null,
                                      );
                                      for (
                                        var i = 0;
                                        i < old.length && i < piecesCount;
                                        i++
                                      ) {
                                        pieceAvezLocal[i] = old[i];
                                      }
                                      split = null;
                                      manualSplit = piecesCount > 1;
                                    })
                                  : null,
                              icon: Icon(
                                Icons.add_circle_outline,
                                color: _gold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        for (var i = 0; i < ls.length; i++) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _insetAlt,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _line),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'قطعة ${_toArabic(i + 1)}: ${_fmtAr(ls[i])} م',
                                    style: TextStyle(
                                      color: _text,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                Text(
                                  'أفيز',
                                  style: TextStyle(color: _muted, fontSize: 11),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 30,
                                    height: 30,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: () => setM(() {
                                    final cur = (i < pieceAvezLocal.length)
                                        ? pieceAvezLocal[i]
                                        : null;
                                    final v = (cur ?? avezFor(i)) - 1;
                                    while (pieceAvezLocal.length <= i) {
                                      pieceAvezLocal.add(null);
                                    }
                                    pieceAvezLocal[i] = v < 0 ? 0 : v;
                                  }),
                                  icon: Icon(
                                    Icons.remove,
                                    size: 16,
                                    color: _muted,
                                  ),
                                ),
                                Container(
                                  width: 34,
                                  alignment: Alignment.center,
                                  child: Text(
                                    _toArabic(avezFor(i)),
                                    style: TextStyle(
                                      color: _navyLight,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 30,
                                    height: 30,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: () => setM(() {
                                    final cur = (i < pieceAvezLocal.length)
                                        ? pieceAvezLocal[i]
                                        : null;
                                    final v = (cur ?? avezFor(i)) + 1;
                                    while (pieceAvezLocal.length <= i) {
                                      pieceAvezLocal.add(null);
                                    }
                                    pieceAvezLocal[i] = v;
                                  }),
                                  icon: Icon(Icons.add, size: 16, color: _gold),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            TextButton.icon(
                              onPressed: () => applyAndClose(reset: true),
                              icon: Icon(
                                Icons.auto_fix_high,
                                color: AppPalette.cyan,
                                size: 18,
                              ),
                              label: Text(
                                'تلقائي',
                                style: TextStyle(
                                  color: AppPalette.cyan,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const Spacer(),
                            FilledButton(
                              onPressed: () => applyAndClose(),
                              style: FilledButton.styleFrom(
                                backgroundColor: _gold,
                                foregroundColor: _bg,
                              ),
                              child: const Text(
                                'اعتماد',
                                style: TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// يرسم معاينة الشكل المقوّم مع الأفيز والتقسيمات.
class _DrawPreviewPainter extends CustomPainter {
  _DrawPreviewPainter({required this.lengths, this.layouts, this.shapePoints});
  final List<double> lengths;
  final List<BalconySideLayout>? layouts;

  /// نقاط الشكل كما رُسم (مساحة نسبية)؛ لو موجودة نرسمها بدل التخطيط الافتراضي.
  final List<Offset>? shapePoints;

  @override
  void paint(Canvas canvas, Size size) {
    final all = lengths;
    if (!all.any((l) => l > 0)) return;

    final useShape =
        shapePoints != null && shapePoints!.length == all.length + 1;
    final fittedShape = useShape ? _fitPoints(shapePoints!, size) : null;
    final posLens = all.where((l) => l > 0).toList();
    final fallbackPts = fittedShape == null ? _layout(posLens, size) : null;

    final ptsForHalo = fittedShape ?? fallbackPts ?? const <Offset>[];
    if (ptsForHalo.length >= 2) {
      final halo = Path()..moveTo(ptsForHalo.first.dx, ptsForHalo.first.dy);
      for (var i = 1; i < ptsForHalo.length; i++) {
        halo.lineTo(ptsForHalo[i].dx, ptsForHalo[i].dy);
      }
      canvas.drawPath(
        halo,
        Paint()
          ..color = AppPalette.cyan.withValues(alpha: 0.08)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 18
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }

    final wall = Paint()
      ..shader = LinearGradient(
        colors: [AppPalette.cyanLight, AppPalette.cyan],
      ).createShader(Offset.zero & size)
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final glow = Paint()
      ..color = AppPalette.cyan.withValues(alpha: 0.20)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final dot = Paint()
      ..color = _navyLight
      ..style = PaintingStyle.fill;

    var fallbackIdx = 0;
    for (int i = 0; i < all.length; i++) {
      if (all[i] <= 0) continue;
      Offset a, b;
      if (fittedShape != null) {
        a = fittedShape[i];
        b = fittedShape[i + 1];
      } else {
        if (fallbackPts == null || fallbackIdx + 1 >= fallbackPts.length) break;
        a = fallbackPts[fallbackIdx];
        b = fallbackPts[fallbackIdx + 1];
        fallbackIdx++;
      }
      canvas.drawLine(a, b, glow);
      canvas.drawLine(a, b, wall);
      final lay = (layouts != null && i < layouts!.length)
          ? layouts![i]
          : layoutSide(all[i]);
      for (final j in lay.jointPositions) {
        final jp = Offset(a.dx + (b.dx - a.dx) * j, a.dy + (b.dy - a.dy) * j);
        canvas.drawCircle(jp, 5.2, Paint()..color = _bg);
        canvas.drawCircle(
          jp,
          4.2,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
      for (final t in lay.avezPositions) {
        final pt = Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);
        canvas.drawCircle(
          pt,
          6.2,
          Paint()
            ..color = _navyLight.withValues(alpha: 0.22)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        canvas.drawCircle(pt, 3.6, dot);
        canvas.drawCircle(
          pt,
          3.6,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8,
        );
      }
    }

    final cornerPts = fittedShape ?? fallbackPts ?? const <Offset>[];
    for (var i = 0; i < cornerPts.length; i++) {
      final p = cornerPts[i];
      final isEnd = i == 0 || i == cornerPts.length - 1;
      canvas.drawCircle(
        p,
        isEnd ? 5.2 : 4.0,
        Paint()..color = _bg.withValues(alpha: 0.9),
      );
      canvas.drawCircle(
        p,
        isEnd ? 3.8 : 2.8,
        Paint()..color = isEnd ? _gold : AppPalette.cyanLight,
      );
    }
  }

  List<Offset> _fitPoints(List<Offset> src, Size size) {
    double minX = src.first.dx,
        maxX = src.first.dx,
        minY = src.first.dy,
        maxY = src.first.dy;
    for (final p in src) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    final bw = (maxX - minX).abs();
    final bh = (maxY - minY).abs();
    const pad = 34.0;
    final sx = bw == 0 ? 1.0 : (size.width - pad * 2) / bw;
    final sy = bh == 0 ? 1.0 : (size.height - pad * 2) / bh;
    final s = math.min(sx, sy);
    final ox = (size.width - bw * s) / 2 - minX * s;
    final oy = (size.height - bh * s) / 2 - minY * s;
    return src.map((p) => Offset(p.dx * s + ox, p.dy * s + oy)).toList();
  }

  List<Offset> _layout(List<double> ls, Size size) {
    final n = ls.length;
    List<Offset> dirs;
    if (n == 1) {
      dirs = const [Offset(1, 0)];
    } else if (n == 2) {
      dirs = const [Offset(1, 0), Offset(0, -1)];
    } else if (n == 3) {
      dirs = const [Offset(0, 1), Offset(1, 0), Offset(0, -1)];
    } else if (n == 4) {
      dirs = const [Offset(0, 1), Offset(1, 0), Offset(0, -1), Offset(-1, 0)];
    } else {
      const base = [
        Offset(1, 0),
        Offset(0, -1),
        Offset(-1, 0),
        Offset(0, -1),
        Offset(1, 0),
        Offset(0, -1),
        Offset(-1, 0),
        Offset(0, -1),
      ];
      dirs = [for (var i = 0; i < n; i++) base[i % base.length]];
    }
    final pts = <Offset>[Offset.zero];
    for (var i = 0; i < n; i++) {
      final d = dirs[i % dirs.length];
      final prev = pts.last;
      pts.add(Offset(prev.dx + d.dx * ls[i], prev.dy + d.dy * ls[i]));
    }
    double minX = pts.first.dx,
        maxX = pts.first.dx,
        minY = pts.first.dy,
        maxY = pts.first.dy;
    for (final p in pts) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    final bw = (maxX - minX).abs();
    final bh = (maxY - minY).abs();
    const pad = 34.0;
    final sx = bw == 0 ? 1.0 : (size.width - pad * 2) / bw;
    final sy = bh == 0 ? 1.0 : (size.height - pad * 2) / bh;
    final s = math.min(sx, sy);
    final ox = (size.width - bw * s) / 2 - minX * s;
    final oy = (size.height - bh * s) / 2 - minY * s;
    return pts.map((p) => Offset(p.dx * s + ox, p.dy * s + oy)).toList();
  }

  @override
  bool shouldRepaint(covariant _DrawPreviewPainter old) {
    if (!identical(old.shapePoints, shapePoints) &&
        (old.shapePoints == null) != (shapePoints == null))
      return true;
    if (old.lengths.length != lengths.length) return true;
    for (int i = 0; i < lengths.length; i++) {
      if ((old.lengths[i] - lengths[i]).abs() > 1e-9) return true;
    }
    final a = layouts ?? const <BalconySideLayout>[];
    final b = old.layouts ?? const <BalconySideLayout>[];
    if (a.length != b.length) return true;
    for (var i = 0; i < a.length; i++) {
      if (a[i].avezCount != b[i].avezCount) return true;
      if (a[i].pieces.length != b[i].pieces.length) return true;
      if (a[i].jointPositions.length != b[i].jointPositions.length) return true;
    }
    return false;
  }
}

/// يرسم شبكة نقط (50 سم) والمسار المختار عليها.
class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.origin,
    required this.cell,
    required this.size,
    required this.path,
    this.activeMeters,
  });

  final Offset origin;
  final double cell;
  final Size size;
  final List<math.Point<int>> path;
  final double? activeMeters;

  Offset _toLocal(math.Point<int> p) =>
      Offset(origin.dx + p.x * cell, origin.dy - p.y * cell);

  @override
  void paint(Canvas canvas, Size size) {
    final minor = Paint()
      ..color = AppPalette.cyan.withValues(alpha: 0.09)
      ..strokeWidth = 1;
    final major = Paint()
      ..color = AppPalette.cyan.withValues(alpha: 0.16)
      ..strokeWidth = 1.2;
    final dot = Paint()..style = PaintingStyle.fill;

    final minX = ((-origin.dx) / cell).floor() - 1;
    final maxX = ((size.width - origin.dx) / cell).ceil() + 1;
    final minY = ((origin.dy - size.height) / cell).floor() - 1;
    final maxY = (origin.dy / cell).ceil() + 1;

    for (int gx = minX; gx <= maxX; gx++) {
      final x = origin.dx + gx * cell;
      if (x < -2 || x > size.width + 2) continue;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        gx % 2 == 0 ? major : minor,
      );
    }
    for (int gy = minY; gy <= maxY; gy++) {
      final y = origin.dy - gy * cell;
      if (y < -2 || y > size.height + 2) continue;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        gy % 2 == 0 ? major : minor,
      );
    }

    for (int gx = minX; gx <= maxX; gx++) {
      for (int gy = minY; gy <= maxY; gy++) {
        final p = Offset(origin.dx + gx * cell, origin.dy - gy * cell);
        if (p.dx < -4 ||
            p.dy < -4 ||
            p.dx > size.width + 4 ||
            p.dy > size.height + 4) {
          continue;
        }
        final isMajor = gx % 2 == 0 && gy % 2 == 0;
        final isAxis = gx == 0 || gy == 0;
        dot.color = isAxis
            ? AppPalette.cyanLight.withValues(alpha: 0.28)
            : isMajor
            ? AppPalette.cyan.withValues(alpha: 0.22)
            : AppPalette.cyan.withValues(alpha: 0.12);
        canvas.drawCircle(p, isAxis ? 2.0 : (isMajor ? 1.7 : 1.2), dot);
      }
    }

    final o = origin;
    if (o.dx >= -10 &&
        o.dx <= size.width + 10 &&
        o.dy >= -10 &&
        o.dy <= size.height + 10) {
      canvas.drawCircle(
        o,
        5.5,
        Paint()..color = AppPalette.cyan.withValues(alpha: 0.12),
      );
      canvas.drawCircle(
        o,
        3.2,
        Paint()
          ..color = AppPalette.cyanLight.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    if (path.length >= 2) {
      final pts = path.map(_toLocal).toList();
      final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 1; i < pts.length; i++) {
        linePath.lineTo(pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(
        linePath,
        Paint()
          ..color = AppPalette.cyan.withValues(alpha: 0.18)
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawPath(
        linePath,
        Paint()
          ..shader = LinearGradient(
            colors: [
              AppPalette.cyanLight,
              AppPalette.cyan,
              _gold.withValues(alpha: 0.85),
            ],
          ).createShader(Offset.zero & size)
          ..strokeWidth = 3.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
      canvas.drawPath(
        linePath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.18)
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
      for (int i = 0; i < pts.length - 1; i++) {
        final a = pts[i];
        final b = pts[i + 1];
        final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
        final m = _segMeters(path[i], path[i + 1]);
        _drawLabel(canvas, '${_fmtArNum(m)}م', mid);
      }
    }

    if (path.isNotEmpty) {
      for (int i = 0; i < path.length; i++) {
        final p = _toLocal(path[i]);
        final isFirst = i == 0;
        final isLast = i == path.length - 1;
        final isEnd = isFirst || isLast;
        canvas.drawCircle(
          p,
          isEnd ? 9.0 : 6.2,
          Paint()..color = _bg.withValues(alpha: 0.9),
        );
        if (isEnd) {
          canvas.drawCircle(
            p,
            8.5,
            Paint()
              ..color = (isFirst ? _navyLight : _gold).withValues(alpha: 0.22)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
          );
        }
        canvas.drawCircle(
          p,
          isEnd ? 5.6 : 3.8,
          Paint()
            ..color = isFirst
                ? _navyLight
                : (isLast ? _gold : AppPalette.cyanLight),
        );
        canvas.drawCircle(
          p,
          isEnd ? 6.8 : 4.8,
          Paint()
            ..color = (isFirst ? _navyLight : AppPalette.cyan).withValues(
              alpha: 0.7,
            )
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
    }

    if (activeMeters != null && path.length >= 2) {
      final last = _toLocal(path.last);
      _drawLabel(
        canvas,
        'الإجمالي ${_fmtArNum(activeMeters!)} م',
        last + const Offset(0, -18),
        accent: _gold,
      );
    }
  }

  double _segMeters(math.Point<int> from, math.Point<int> to) {
    final dx = (to.x - from.x).abs();
    final dy = (to.y - from.y).abs();
    final steps = math.max(dx, dy);
    if (dx != 0 && dy != 0) return steps * 0.5 * math.sqrt2;
    return steps * 0.5;
  }

  String _fmtArNum(double v) {
    var s = v.toStringAsFixed(2);
    s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    const e = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9', '.'];
    const a = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩', '٫'];
    for (var i = 0; i < e.length; i++) {
      s = s.replaceAll(e[i], a[i]);
    }
    return s;
  }

  void _drawLabel(Canvas canvas, String text, Offset center, {Color? accent}) {
    final a = accent ?? AppPalette.cyan;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: _text,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    const padX = 6.0;
    const padY = 3.0;
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: tp.width + padX * 2,
        height: tp.height + padY * 2,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(rect, Paint()..color = _panel.withValues(alpha: 0.88));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = a.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke,
    );
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _GridPainter old) {
    if (old.path.length != path.length ||
        old.cell != cell ||
        old.origin != origin ||
        old.size != size ||
        old.activeMeters != activeMeters) {
      return true;
    }
    for (var i = 0; i < path.length; i++) {
      if (old.path[i] != path[i]) return true;
    }
    return false;
  }
}
