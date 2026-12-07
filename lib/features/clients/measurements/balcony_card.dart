part of 'paris_client_measurements_page.dart';

/// قالب جاهز لبلكونة استاندرد — بيضبط الأضلاع والأفيز الأوتوماتيكي.
class _BalconyQuickTemplate {
  const _BalconyQuickTemplate(this.label, this.hint, this.sides, this.icon);

  final String label;
  final String hint;
  final List<double> sides;
  final IconData icon;
}

const List<_BalconyQuickTemplate> _balconyQuickTemplates = [
  _BalconyQuickTemplate('واجهة مستقيمة', 'ضلع واحد ٤ م', [
    4.0,
  ], Icons.straighten_rounded),
  _BalconyQuickTemplate('بلكونة صغيرة', '٣ أضلاع: ٣ + ٢ + ٢', [
    3.0,
    2.0,
    2.0,
  ], Icons.balcony_rounded),
  _BalconyQuickTemplate('بلكونة متوسطة', '٤ أضلاع: ٤ + ٣ + ٣ + ٢', [
    4.0,
    3.0,
    3.0,
    2.0,
  ], Icons.auto_awesome_rounded),
  _BalconyQuickTemplate('بلكونة كبيرة', '٤ أضلاع: ٥ + ٤ + ٣ + ٣', [
    5.0,
    4.0,
    3.0,
    3.0,
  ], Icons.account_balance_rounded),
  _BalconyQuickTemplate('دوران L', '٣ أضلاع: ٣٫٥ + ٢٫٥ + ٢', [
    3.5,
    2.5,
    2.0,
  ], Icons.call_split_rounded),
];

extension _BalconyCardUi on _ParisClientMeasurementsPageState {
  // ============================================================================
  // كارت البلكونة الخارجية المطور مع الرسم الهندسي التفاعلي والأفيز التلقائي
  // ============================================================================
  Widget _balconyCard(_Balcony item, int index, {Key? key}) {
    final disabled = !item.enabled;
    final cardDecoration = disabled ? TextDecoration.lineThrough : null;
    final cardDecorColor = disabled
        ? AppPalette.redStrong.withValues(alpha: 0.8)
        : null;

    final wTotal = item.totalWidth;
    final fMeters = item.fabricMeters;
    final totalAvez = item.totalAvez;
    final sideCount = item.sideList.where((l) => l > 0).length;
    final hasCustomShape =
        item.shapePoints != null &&
        item.shapePoints!.length == item.sideList.length + 1;
    final hasSplit = item.sideLayouts.any((l) => l.isSplit);

    final cyan = AppPalette.cyan;
    final cyanLight = AppPalette.cyanLight;

    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: disabled
              ? const [_luxSurface, _luxBg2]
              : const [Color(0xFF2A2A24), _luxSurface2, _luxBg2],
          stops: disabled ? const [0.0, 1.0] : const [0.0, 0.42, 1.0],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.black.withValues(
            alpha: AppPalette.isDark ? 0.72 : 0.88,
          ),
          width: 1.3,
        ),
        boxShadow: disabled
            ? const []
            : [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: AppPalette.isDark ? 0.18 : 0.06,
                  ),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(color: cyan.withValues(alpha: 0.16), blurRadius: 16),
              ],
      ),
      child: Stack(
        children: [
          // لمعة نيون علوية + هالة زرقاء — نفس فكرة كارت المقاس العادي.
          if (!disabled) ...[
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        cyan.withValues(alpha: 0.0),
                        cyan.withValues(alpha: 0.35),
                        cyanLight.withValues(alpha: 0.75),
                        cyan.withValues(alpha: 0.35),
                        cyan.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.18, 0.5, 0.82, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: -34,
              right: -18,
              child: IgnorePointer(
                child: Container(
                  width: 150,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        cyan.withValues(alpha: AppPalette.isDark ? 0.24 : 0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        cyan.withValues(alpha: 0.13),
                        Colors.transparent,
                        Colors.transparent,
                        Color(0xFF05080F).withValues(alpha: 0.22),
                      ],
                      stops: const [0.0, 0.34, 0.68, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          ],
          Opacity(
            opacity: disabled ? 0.5 : 1.0,
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                    onTap: () => _openBalconyQuickEdit(item),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
                      child: Row(
                        children: [
                          // زر التفعيل بنفس حجم كارت المقاس العادي.
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              _rebuild(() => item.enabled = !item.enabled);
                              _triggerAutoSave();
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                gradient: item.enabled
                                    ? LinearGradient(
                                        colors: [cyan, AppPalette.cyanDeep],
                                      )
                                    : null,
                                color: item.enabled ? null : Colors.transparent,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: item.enabled
                                      ? cyan.withValues(alpha: 0.55)
                                      : _line,
                                ),
                                boxShadow: item.enabled
                                    ? [
                                        BoxShadow(
                                          color: cyan.withValues(alpha: 0.28),
                                          blurRadius: 8,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Icon(
                                item.enabled
                                    ? Icons.check_rounded
                                    : Icons.circle_outlined,
                                size: 14,
                                color: item.enabled
                                    ? _bg
                                    : _text.withValues(alpha: 0.30),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _windowBadge(
                            icon: Icons.balcony_rounded,
                            color: cyan,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Center(
                              // زي كارت المقاس العادي: الاسم متوسط ومرفوع شوية
                              // عشان ما يبانش ساقط بين أيقونة البلكونة والعرض.
                              child: Transform.translate(
                                offset: const Offset(0, -2),
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _openBalconyQuickEdit(item),
                                  child: _gradientName(
                                    item.name.text.isEmpty
                                        ? 'بلكونة خارجية ${_toArabic(index + 1)}'
                                        : item.name.text,
                                    disabled: disabled,
                                    decorationColor: cardDecorColor,
                                    colors: const [
                                      Color(0xFFE6FBFF),
                                      Color(0xFF7DD8FF),
                                      Color(0xFF2B9FD8),
                                      Color(0xFF1667A8),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _openBalconyQuickEdit(item),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                  colors: [
                                    cyan.withValues(alpha: 0.26),
                                    cyanLight.withValues(alpha: 0.14),
                                    cyan.withValues(alpha: 0.05),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: cyan.withValues(alpha: 0.45),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: cyan.withValues(alpha: 0.12),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    _toArabic(wTotal.toStringAsFixed(2)),
                                    style: TextStyle(
                                      color: _text,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      height: 1.05,
                                      decoration: cardDecoration,
                                      decorationColor: cardDecorColor,
                                    ),
                                  ),
                                  Text(
                                    ' متر',
                                    style: TextStyle(
                                      color: cyanLight,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints.tightFor(
                              width: 28,
                              height: 30,
                            ),
                            padding: EdgeInsets.zero,
                            tooltip: 'تكرار البلكونة',
                            icon: _cyanIcon3D(
                              Icons.copy_rounded,
                              size: 17,
                              active: true,
                            ),
                            onPressed: () => _duplicateBalcony(item),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints.tightFor(
                              width: 26,
                              height: 30,
                            ),
                            padding: EdgeInsets.zero,
                            tooltip: 'حذف',
                            icon: _trash3DIcon(),
                            onPressed: () => _deleteBalcony(index),
                          ),
                          _goldFrame(
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints.tightFor(
                                width: 28,
                                height: 30,
                              ),
                              padding: EdgeInsets.zero,
                              tooltip: 'المحرر الدقيق',
                              icon: _cyanIcon3D(
                                Icons.tune_rounded,
                                size: 18,
                                active: true,
                              ),
                              onPressed: () => _openBalconyEditor(item),
                            ),
                            radius: 12,
                            active: true,
                            color: cyan,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 5,
                      runSpacing: 3,
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _openBalconyTemplates(item),
                          child: _topChip(
                            'قوالب سريعة',
                            cyanLight,
                            icon: Icons.bookmarks_rounded,
                          ),
                        ),
                        _topChip(
                          '${_toArabic(sideCount)} أضلاع',
                          cyan,
                          icon: Icons.polyline_rounded,
                        ),
                        _topChip(
                          hasCustomShape ? 'شكل مرسوم' : 'تخطيط ذكي',
                          cyanLight,
                          icon: hasCustomShape
                              ? Icons.draw_rounded
                              : Icons.auto_awesome_rounded,
                        ),
                        _topChip(
                          '${_toArabic(totalAvez)} أفيز',
                          _navyLight,
                          icon: Icons.hardware_rounded,
                        ),
                        if (hasSplit)
                          _topChip(
                            'تقسيم مواسير',
                            cyanLight,
                            icon: Icons.call_split_rounded,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (!disabled) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
                      child: Container(
                        height: 1,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              cyan.withValues(alpha: 0.0),
                              cyan.withValues(alpha: 0.30),
                              cyanLight.withValues(alpha: 0.45),
                              cyan.withValues(alpha: 0.30),
                              cyan.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(20),
                      ),
                      onTap: () => _openBalconyQuickEdit(item),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // الرسم نفسه قابل للضغط: يفتح التعديل مباشرة من غير
                            // ما المستخدم يدور على زر الرسم في القوائم.
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _openBalconyDraw(item),
                              child: _buildLiveBalconySketch(item, height: 144),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildMiniStat(
                                    title: 'إجمالي المقاس',
                                    value:
                                        '${_toArabic(wTotal.toStringAsFixed(2))} م',
                                    color: AppPalette.cyan,
                                    icon: Icons.straighten_rounded,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildMiniStat(
                                    title: 'قماش (× ١.٥)',
                                    value:
                                        '${_toArabic(fMeters.toStringAsFixed(2))} م',
                                    color: AppPalette.cyanLight,
                                    icon: Icons.layers_rounded,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildMiniStat(
                                    title: 'إجمالي الأفيز',
                                    value: '${_toArabic(totalAvez)} أفيز',
                                    color: _navyLight,
                                    icon: Icons.hardware_rounded,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.touch_app_rounded,
                                  size: 13,
                                  color: _muted,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'لمسة = تعديل سريع • أيقونة الضبط = المحرر الدقيق',
                                  style: TextStyle(
                                    color: _textSoft,
                                    fontSize: 11.3,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topChip(String label, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            color.withValues(alpha: 0.18),
            Colors.transparent,
            color.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.36)),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.10), blurRadius: 8),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  /// قوالب سريعة للبلكونات الاستاندرد — بتضبط الأضلاع والأفيز وتتحفظ فورًا.
  Future<void> _openBalconyTemplates(_Balcony item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: AppPalette.isDark
                  ? const [_luxSurface2, _luxSurface]
                  : const [Color(0xFFFFFFFF), Color(0xFFFBF7EF)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppPalette.cyan.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(
                color: AppPalette.cyan.withValues(alpha: 0.16),
                blurRadius: 16,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                child: Row(
                  children: [
                    _cyanIcon3D(
                      Icons.bookmarks_rounded,
                      size: 17,
                      active: true,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'قوالب سريعة للبلكونة',
                      style: TextStyle(
                        color: AppPalette.cyanLight,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'إغلاق',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: _cyanIcon3D(
                        Icons.close_rounded,
                        size: 16,
                        active: true,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      AppPalette.cyan.withValues(alpha: 0.35),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              for (final t in _balconyQuickTemplates)
                ListTile(
                  leading: _goldFrame(
                    _cyanIcon3D(t.icon, size: 17, active: true),
                    radius: 10,
                    active: true,
                    color: AppPalette.cyan,
                    padding: const EdgeInsets.all(6),
                  ),
                  title: Text(
                    t.label,
                    style: TextStyle(
                      color: _text,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  subtitle: Text(
                    t.hint,
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                  onTap: () {
                    final lengths = List<double>.from(t.sides);
                    item.setSideLengths(lengths);
                    item.sidePieceSplits = List<List<double>?>.generate(
                      lengths.length,
                      (_) => null,
                    );
                    item.sidePieceAvezOverrides = List<List<int?>?>.generate(
                      lengths.length,
                      (_) => null,
                    );
                    item.customAvez = null;
                    item.shapePoints = null;
                    _rebuild(() {});
                    _triggerAutoSave();
                    Navigator.of(context).pop();
                    _showMessage('تم تطبيق قالب: ${t.label}');
                  },
                ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // الرسم الهندسي التفاعلي الحي للبلكونة
  // ============================================================================
  Widget _buildLiveBalconySketch(
    _Balcony item, {
    int selectedSide = 0,
    double height = 144,
  }) {
    // الشكل كامل هو اللي يظهر؛ العلامات النصية («مخطط مرسوم حي» وغيرها)
    // اتنقلت لشرائح الكارت اللي فوق واللي تحت، عشان ما تغطيش الرسم.
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _inset,
            _insetAlt.withValues(alpha: 0.95),
            _panel.withValues(alpha: 0.88),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.cyan.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: AppPalette.cyan.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.3, -0.4),
                  radius: 1.1,
                  colors: [
                    AppPalette.cyan.withValues(alpha: 0.06),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: _BalconyCanvasPainter(
                sideLengths: item.sideList,
                layouts: item.sideLayouts,
                selectedSide: selectedSide,
                shapePoints: item.shapePoints,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ودجت إحصائية صغيرة
  Widget _buildMiniStat({
    required String title,
    required String value,
    required Color color,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.10),
            color.withValues(alpha: 0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color.withValues(alpha: 0.9)),
            const SizedBox(height: 3),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted,
              fontSize: 10.8,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 14.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// رسّام المخطط المعماري للبلكونة (عدد أضلاع متغير + تقسيم مواسير + أفيز)
// ============================================================================
class _BalconyCanvasPainter extends CustomPainter {
  final bool dark = AppPalette.isDark;
  final List<double> sideLengths;
  final List<BalconySideLayout>? layouts;

  /// رقم الضلع (1-based) المحدد حاليًا للتعديل، أو 0 لو مفيش.
  final int selectedSide;

  /// نقاط الشكل المرسوم (إن وجدت) لعرض نفس الشكل بدل التخطيط الافتراضي.
  final List<Offset>? shapePoints;

  _BalconyCanvasPainter({
    required this.sideLengths,
    this.layouts,
    this.selectedSide = 0,
    this.shapePoints,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final all = sideLengths;
    final hasAll = all.any((l) => l > 0);
    if (!hasAll) return;

    final w = size.width;
    final h = size.height;
    final useShape =
        shapePoints != null && shapePoints!.length == all.length + 1;
    final fittedShape = useShape ? _fitPoints(shapePoints!, w, h) : null;

    final posLens = all.where((l) => l > 0).toList();
    final fallbackPts = fittedShape == null
        ? _layoutPoints(posLens, w, h)
        : null;

    final wallPaint = Paint()
      ..color = AppPalette.cyan
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final wallGlowPaint = Paint()
      ..color = AppPalette.cyanDeep.withValues(alpha: 0.25)
      ..strokeWidth = 7.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // نقط الأفيز بقت صفرا واضحة بدل الرصاصي اللي كان مش باين على المخطط.
    final dotPaint = Paint()
      ..color = const Color(0xFFFFD54F)
      ..style = PaintingStyle.fill;

    var fallbackIdx = 0;
    for (var i = 0; i < all.length; i++) {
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
      canvas.drawLine(a, b, wallGlowPaint);
      canvas.drawLine(a, b, wallPaint);

      if (selectedSide == i + 1) _highlight(canvas, a, b);

      final lay = (layouts != null && i < layouts!.length)
          ? layouts![i]
          : layoutSide(all[i]);
      for (final j in lay.jointPositions) {
        final jp = Offset(a.dx + (b.dx - a.dx) * j, a.dy + (b.dy - a.dy) * j);
        _drawJoint(canvas, jp);
      }
      for (final t in lay.avezPositions) {
        final pt = Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);
        canvas.drawCircle(
          pt,
          4.0,
          Paint()
            ..color = const Color(0xFFFFD54F).withValues(alpha: 0.42)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawCircle(pt, 3.3, dotPaint);
      }
    }

    // تسميات الأضلاع
    fallbackIdx = 0;
    final allPts = fittedShape ?? fallbackPts ?? const <Offset>[];
    final center = _centerOf(allPts);
    for (var i = 0; i < all.length; i++) {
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
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      final lay = (layouts != null && i < layouts!.length)
          ? layouts![i]
          : layoutSide(all[i]);
      final dx = b.dx - a.dx;
      final dy = b.dy - a.dy;
      final len = math.sqrt(dx * dx + dy * dy);
      Offset n = len == 0 ? const Offset(0, -1) : Offset(-dy / len, dx / len);
      final toMid = mid - center;
      if (n.dx * toMid.dx + n.dy * toMid.dy < 0) n = Offset(-n.dx, -n.dy);
      final labelPos = mid + n * 14;
      final txt =
          '${_arText(all[i])}م • ${_arInt(lay.avezCount)}أ'
          '${lay.isSplit ? ' (${lay.splitLabel})' : ''}';
      _drawText(canvas, txt, labelPos, fontSize: 8.5);
    }
  }

  List<Offset> _fitPoints(List<Offset> src, double w, double h) {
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
    // هامش كافي يخلي تسميات الأضلاع داخل الرسم من غير ما حاجة تتقص.
    const pad = 22.0;
    final sx = bw == 0 ? 1.0 : (w - pad * 2) / bw;
    final sy = bh == 0 ? 1.0 : (h - pad * 2) / bh;
    final s = math.min(sx, sy).clamp(0.0, 1000.0);
    final ox = (w - bw * s) / 2 - minX * s;
    final oy = (h - bh * s) / 2 - minY * s;
    return src.map((p) => Offset(p.dx * s + ox, p.dy * s + oy)).toList();
  }

  /// يولّد نقاط شكل تخطيطي جميل حسب عدد الأضلاع والأطوال.
  List<Offset> _layoutPoints(List<double> lengths, double w, double h) {
    final n = lengths.length;
    List<Offset> dirs;
    if (n == 1) {
      dirs = const [Offset(1, 0)];
    } else if (n == 2) {
      dirs = const [Offset(1, 0), Offset(0, -1)]; // L
    } else if (n == 3) {
      dirs = const [Offset(0, 1), Offset(1, 0), Offset(0, -1)]; // U
    } else if (n == 4) {
      dirs = const [Offset(0, 1), Offset(1, 0), Offset(0, -1), Offset(-1, 0)];
    } else {
      // متعرج مفتوح لأكثر من 4 أضلاع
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
      pts.add(Offset(prev.dx + d.dx * lengths[i], prev.dy + d.dy * lengths[i]));
    }

    // ملاءمة داخل الكانفس مع هوامش
    double minX = pts.first.dx, maxX = pts.first.dx;
    double minY = pts.first.dy, maxY = pts.first.dy;
    for (final p in pts) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    final bw = (maxX - minX).abs();
    final bh = (maxY - minY).abs();
    // هامش كافي يخلي تسميات الأضلاع داخل الرسم من غير ما حاجة تتقص.
    const pad = 22.0;
    final sx = bw == 0 ? 1.0 : (w - pad * 2) / bw;
    final sy = bh == 0 ? 1.0 : (h - pad * 2) / bh;
    final s = math.min(sx, sy).clamp(0.0, 1000.0);
    final ox = (w - bw * s) / 2 - minX * s;
    final oy = (h - bh * s) / 2 - minY * s;
    return pts.map((p) => Offset(p.dx * s + ox, p.dy * s + oy)).toList();
  }

  Offset _centerOf(List<Offset> pts) {
    if (pts.isEmpty) return Offset.zero;
    var x = 0.0, y = 0.0;
    for (final p in pts) {
      x += p.dx;
      y += p.dy;
    }
    return Offset(x / pts.length, y / pts.length);
  }

  // تلوين الضلع المحدد
  void _highlight(Canvas canvas, Offset a, Offset b) {
    final glow = Paint()
      ..color = _navyLight.withValues(alpha: 0.35)
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final line = Paint()
      ..color = _navyLight
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(a, b, glow);
    canvas.drawLine(a, b, line);
  }

  // علامة وصلة/تقسيم بين قطعتين ماسورة
  void _drawJoint(Canvas canvas, Offset p) {
    canvas.drawCircle(
      p,
      5.2,
      Paint()
        ..color = _bg
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      p,
      4.2,
      Paint()
        ..color = _text.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center, {
    double fontSize = 10,
  }) {
    final span = TextSpan(
      text: text,
      style: TextStyle(
        color: _text,
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        shadows: [Shadow(color: _bg.withValues(alpha: 0.8), blurRadius: 3)],
      ),
    );
    final tp = TextPainter(text: span, textDirection: TextDirection.rtl)
      ..layout();
    final pos = Offset(center.dx - (tp.width / 2), center.dy - (tp.height / 2));
    tp.paint(canvas, pos);
  }

  static String _arText(double v) {
    if (v <= 0) return '٠';
    var s = v.toStringAsFixed(2);
    s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    return _arDigits(s);
  }

  static String _arInt(int v) => _arDigits(v.toString());

  static String _arDigits(String s) {
    const e = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9', '.'];
    const a = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩', '٫'];
    var r = s;
    for (var i = 0; i < e.length; i++) {
      r = r.replaceAll(e[i], a[i]);
    }
    return r;
  }

  @override
  bool shouldRepaint(covariant _BalconyCanvasPainter oldDelegate) {
    if (oldDelegate.dark != dark || oldDelegate.selectedSide != selectedSide) {
      return true;
    }
    final spA = shapePoints;
    final spB = oldDelegate.shapePoints;
    if (!identical(spA, spB)) {
      if (spA == null || spB == null) return true;
      if (spA.length != spB.length) return true;
      for (var i = 0; i < spA.length; i++) {
        if (spA[i] != spB[i]) return true;
      }
    }
    if (oldDelegate.sideLengths.length != sideLengths.length) return true;
    if (!_listEq(oldDelegate.sideLengths, sideLengths)) return true;
    final a = layouts ?? const <BalconySideLayout>[];
    final b = oldDelegate.layouts ?? const <BalconySideLayout>[];
    if (a.length != b.length) return a.isNotEmpty || b.isNotEmpty;
    for (var i = 0; i < a.length; i++) {
      if (a[i].avezCount != b[i].avezCount) return true;
      if (a[i].pieces.length != b[i].pieces.length) return true;
      if (a[i].jointPositions.length != b[i].jointPositions.length) return true;
    }
    return false;
  }

  static bool _listEq(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > 1e-9) return false;
    }
    return true;
  }
}
