part of 'paris_client_measurements_page.dart';

extension _MeasurementCardShell on _ParisClientMeasurementsPageState {
  // ============================================================================
  // كارت المقاس (النسخة المدمجة الأصلية) — بيتظبط عشان يبان تقريبًا ٥ كروت
  // على الشاشة الواحدة:
  //   • سطر ١: تفعيل + اسم المقاس + شارة الاستثناء + أدوات.
  //   • سطر ٢: بادج المقاس (العرض) + حبّات القماش (ثقيل/خفيف/بلاك أوت).
  //   • سطر ٣: الارتفاع + تغيير الطراز/السقف بلمسة.
  //   • سطر ٤: الخياطة (ثقيل/خفيف).
  //   • سطر ٥: الأجناب + العجل/الشريط.
  // ============================================================================
  Widget _cardShell(
    _Measurement item,
    int index, {
    required double zoom,
    required double reveal,
    required bool popup,
    bool bare = false,
  }) {
    final k = ((zoom - _compactZoom) / (1 - _compactZoom)).clamp(0.0, 1.0);
    final double gap = 0.25 + 3 * k;
    final double pv = 2.0 + 5 * k;
    final double pb = 2.5 * k;
    final double btnH = 22 + 6 * k;
    // نحترم حجم خط النظام مع حد أدنى مقروء وحد أقصى يمنع تضخّم الكارت.
    final systemScale = MediaQuery.textScalerOf(context).scale(1.0);
    final textScale = (zoom * systemScale).clamp(0.90, 1.20).toDouble();

    final calc = item.calculation;
    final disabled = !item.enabled;
    final accent = _cardAccent(index);
    final wVal = _Measurement.toDouble(item.width.text);
    final hVal = _Measurement.toDouble(item.height.text);
    final widthText = _toArabic(
      item.width.text.trim().isNotEmpty ? item.width.text.trim() : _fmt(wVal),
    );
    final heightText = _toArabic(
      item.height.text.trim().isNotEmpty ? item.height.text.trim() : _fmt(hVal),
    );
    final wheelsCount = _wheelsCountLine(item, calc);

    // ستايل الشطب على كامل نصوص الكارت عند التعطيل
    final cardDecoration = disabled ? TextDecoration.lineThrough : null;
    final cardDecorColor = disabled
        ? AppPalette.redStrong.withValues(alpha: 0.8)
        : null;

    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: DefaultTextStyle.merge(
        style: TextStyle(height: 1.15 + 0.2 * k),
        child: Container(
          decoration: bare
              ? null
              : BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: AppPalette.isDark
                        ? const [Color(0xFF25344A), Color(0xFF1A2434)]
                        : const [Color(0xFFFFFFFF), Color(0xFFFDFAF4)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  // مهم: لازم لون الحدود يكون موحّد لكل الأضلاع مع وجود
                  // borderRadius، وإلا Flutter بيرمي استثناء وقت الرسم
                  // (box_border.dart: "A borderRadius can only be given on
                  // borders with uniform colors") والكارت بيترسم خلفيته بس
                  // من غير أي محتوى. لمعة الحد العلوي بتترسم كطبقة داخلية.
                  border: Border.all(
                    color: disabled
                        ? _line.withValues(alpha: 0.80)
                        : accent.withValues(alpha: 0.34),
                    width: 1.1,
                  ),
                  boxShadow: disabled
                      ? const []
                      : [
                          BoxShadow(
                            color: AppPalette.isDark
                                ? Colors.black.withValues(alpha: 0.20)
                                : accent.withValues(alpha: 0.09),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                ),
          child: InkWell(
            onTap: () => _openQuickEdit(item),
            borderRadius: BorderRadius.circular(16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  // لمعة ذهبية رفيعة على الحافة العلوية — بديل الحد العلوي
                  // الملوّن اللي Flutter بيرفضه مع borderRadius.
                  if (!disabled)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: IgnorePointer(
                        child: Container(
                          height: 1.6,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                accent.withValues(alpha: 0.0),
                                accent.withValues(alpha: 0.60),
                                accent.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                  // علامة مميزة: شريط لون جانبي بيفرّق كل كارت عن التاني
                  if (!disabled)
                    Positioned(
                      top: 10,
                      bottom: 10,
                      right: 0,
                      child: IgnorePointer(
                        child: Container(
                          width: 3,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.75),
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Opacity(
                    opacity: disabled ? 0.5 : 1.0,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: pv,
                      ),
                      child: Directionality(
                        textDirection: TextDirection.rtl,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // ========================================================
                            // السطر ١: [تفعيل] [اسم المقاس] [شارة استثناء] [أدوات]
                            // ========================================================
                            Row(
                              children: [
                                // زر التفعيل / التعطيل السريع
                                InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () {
                                    _rebuild(
                                      () => item.enabled = !item.enabled,
                                    );
                                    _triggerAutoSave();
                                  },
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: item.enabled
                                          ? _gold.withValues(alpha: 0.14)
                                          : Colors.transparent,
                                      border: Border.all(
                                        color: item.enabled
                                            ? _gold.withValues(alpha: 0.40)
                                            : _line,
                                      ),
                                    ),
                                    child: Icon(
                                      item.enabled
                                          ? Icons.check_rounded
                                          : Icons.circle_outlined,
                                      color: item.enabled
                                          ? _gold
                                          : AppPalette.text.withValues(
                                              alpha: 0.30,
                                            ),
                                      size: 15,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),

                                // رقم الكارت — علامة سريعة بتفرّق الكروت
                                Container(
                                  width: 19,
                                  height: 19,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: accent.withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: Text(
                                    _toArabic(index + 1),
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      height: 1,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),

                                // اسم المقاس (لمسة = تعديل سريع)
                                Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _openQuickEdit(item),
                                    child: Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            item.name.text.trim().isEmpty
                                                ? 'مقاس بدون اسم'
                                                : item.name.text.trim(),
                                            style: TextStyle(
                                              color: disabled
                                                  ? AppPalette.text.withValues(
                                                      alpha: 0.54,
                                                    )
                                                  : (AppPalette.isDark
                                                        ? AppPalette.goldLight
                                                        : _gold),
                                              fontSize: 17,
                                              fontWeight: FontWeight.w900,
                                              decoration: cardDecoration,
                                              decorationColor: cardDecorColor,
                                              decorationThickness: 2,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                // العرض — أهم رقم في الكارت
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _openQuickEdit(item),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: pb + 1,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topRight,
                                        end: Alignment.bottomLeft,
                                        colors: [
                                          _gold.withValues(alpha: 0.20),
                                          _gold.withValues(alpha: 0.06),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: _gold.withValues(alpha: 0.38),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Text(
                                          'عرض ',
                                          style: TextStyle(
                                            color: _muted,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          widthText,
                                          style: TextStyle(
                                            color: AppPalette.text,
                                            fontSize: 21,
                                            fontWeight: FontWeight.w900,
                                            height: 1.05,
                                            decoration: cardDecoration,
                                            decorationColor: cardDecorColor,
                                          ),
                                        ),
                                        Text(
                                          ' م',
                                          style: TextStyle(
                                            color: _neon,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 5),

                                // تعديل سريع (اسم/مقاس/عجل/طبقات)
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  constraints: BoxConstraints.tightFor(
                                    width: 30,
                                    height: btnH,
                                  ),
                                  padding: EdgeInsets.zero,
                                  tooltip: 'تعديل سريع',
                                  icon: Icon(
                                    Icons.bolt_rounded,
                                    color: _neon,
                                    size: 21,
                                  ),
                                  onPressed: () => _openQuickEdit(item),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  constraints: BoxConstraints.tightFor(
                                    width: 26,
                                    height: btnH,
                                  ),
                                  padding: EdgeInsets.zero,
                                  tooltip: 'حذف المقاس',
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: AppPalette.redStrong,
                                    size: 18,
                                  ),
                                  onPressed: () => _deleteMeasurement(index),
                                ),
                                popup
                                    ? const SizedBox(width: 22)
                                    : ReorderableDragStartListener(
                                        index: index,
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            right: 2,
                                          ),
                                          child: Icon(
                                            Icons.drag_indicator,
                                            color: AppPalette.text.withValues(
                                              alpha: 0.38,
                                            ),
                                            size: 20,
                                          ),
                                        ),
                                      ),
                              ],
                            ),

                            SizedBox(height: gap),

                            // ========================================================
                            // السطر ٢: [مقاس القماش] + [الطراز] + [السقف]
                            // ========================================================
                            Align(
                              alignment: Alignment.centerRight,
                              child: Wrap(
                                alignment: WrapAlignment.end,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 5,
                                runSpacing: 3,
                                children: [
                                  if (item.hasException)
                                    Tooltip(
                                      message: item.exceptionSummary,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppPalette.violet.withValues(
                                            alpha: 0.15,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
                                          border: Border.all(
                                            color: AppPalette.violet
                                                .withValues(alpha: 0.5),
                                          ),
                                        ),
                                        child: Text(
                                          'استثناء',
                                          style: TextStyle(
                                            color: AppPalette.violet,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ..._fabricPills(
                                    item,
                                    calc,
                                    pb,
                                    cardDecoration,
                                    cardDecorColor,
                                  ),
                                  _quickSelectMenu<_WorkMethod>(
                                    label: item.method.label,
                                    icon: _methodIcon(item.method),
                                    color: _gold,
                                    items: _WorkMethod.values,
                                    itemLabel: (v) => v.label,
                                    onSelected: (val) {
                                      _rebuild(() => item.method = val);
                                      _triggerAutoSave();
                                    },
                                    cardDecoration: cardDecoration,
                                    cardDecorColor: cardDecorColor,
                                  ),
                                  _quickSelectMenu<_CeilingType>(
                                    label: item.ceiling.label,
                                    icon: Icons.home_rounded,
                                    color: _muted,
                                    items: _CeilingType.values,
                                    itemLabel: (v) => v.label,
                                    onSelected: (val) {
                                      _rebuild(() => item.ceiling = val);
                                      _triggerAutoSave();
                                    },
                                    cardDecoration: cardDecoration,
                                    cardDecorColor: cardDecorColor,
                                  ),
                                ],
                              ),
                            ),

                            SizedBox(height: gap + 1),

                            // ========================================================
                            // السطر ٣: [الارتفاع] + [ارتفاع الخياطة] — الأساس في الخياطة
                            // ========================================================
                            Row(
                              children: [
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _openQuickEdit(item),
                                  child: Container(
                                    padding: EdgeInsets.fromLTRB(
                                      9,
                                      pb + 2,
                                      9,
                                      pb + 2,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topRight,
                                        end: Alignment.bottomLeft,
                                        colors: [
                                          _gold.withValues(alpha: 0.20),
                                          _gold.withValues(alpha: 0.05),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: _gold.withValues(alpha: 0.40),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _gold.withValues(alpha: 0.10),
                                          blurRadius: 6,
                                          offset: const Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                    child: _sizeCell(
                                      label: 'الارتفاع',
                                      value: heightText,
                                      decoration: cardDecoration,
                                      decorationColor: cardDecorColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Wrap(
                                    alignment: WrapAlignment.end,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 6,
                                    runSpacing: 2,
                                    children: [
                                      if (item.heavyEnabled &&
                                          calc.heavyHeight > 0)
                                        _sewChip(
                                          'خياطة ثقيل',
                                          calc.heavyHeight,
                                          AppPalette.amber,
                                        ),
                                      if (item.lightLayers > 0 &&
                                          calc.lightHeight > 0)
                                        _sewChip(
                                          'خياطة خفيف',
                                          calc.lightHeight,
                                          AppPalette.mint,
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            SizedBox(height: gap + 1),

                            // ========================================================
                            // السطر ٤: [الأجناب] + [عدد العجل]
                            // ========================================================
                            Align(
                              alignment: Alignment.centerRight,
                              child: Wrap(
                                alignment: WrapAlignment.end,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 6,
                                runSpacing: 2,
                                children: [
                                  _sidesText(
                                    item,
                                    cardDecoration,
                                    cardDecorColor,
                                  ),
                                  if (item.method != _WorkMethod.press &&
                                      wheelsCount.isNotEmpty) ...[
                                    Text(
                                      '•',
                                      style: TextStyle(
                                        color: AppPalette.text.withValues(
                                          alpha: 0.54,
                                        ),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 10,
                                      ),
                                    ),
                                    Text(
                                      wheelsCount,
                                      style: TextStyle(
                                        color: AppPalette.amberSoft,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 11.5,
                                        decoration: cardDecoration,
                                        decorationColor: cardDecorColor,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// لون كارت مميز لكل مقاس — ألوان دافئة منسجمة مع هوية باريس الذهبية.
  Color _cardAccent(int index) {
    const palette = [
      Color(0xFFC9A227), // ذهبي
      Color(0xFFCE932F), // عنبري دافئ
      Color(0xFFB8753A), // نحاسي
      Color(0xFF9C8B4A), // زيتوني ذهبي
      Color(0xFFC0A25E), // شامبانيا
    ];
    return palette[index % palette.length];
  }

  IconData _methodIcon(_WorkMethod method) {
    if (method == _WorkMethod.wave) return Icons.waves_rounded;
    if (method == _WorkMethod.doubleWave) return Icons.layers_rounded;
    return Icons.compress_rounded;
  }

  /// خلية صغيرة للتعديل السريع: عنوان + رقم + "م".
  Widget _sizeCell({
    required String label,
    required String value,
    TextDecoration? decoration,
    Color? decorationColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: _muted,
            fontSize: 9,
            fontWeight: FontWeight.w600,
            height: 1.1,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: TextStyle(
                color: AppPalette.text,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                height: 1.05,
                decoration: decoration,
                decorationColor: decorationColor,
              ),
            ),
            Text(
              ' م',
              style: TextStyle(
                color: _neon,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// بيت الخياطة: رقم ارتفاع الخياطة واضح بلونه — ده اللي بيتخيط عليه.
  Widget _sewChip(String label, double meters, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color.withValues(alpha: 0.85),
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '${_fmtAr(meters)} م',
            style: TextStyle(
              color: color,
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              height: 1.05,
            ),
          ),
        ],
      ),
    );
  }

  /// الأجناب: قطيفة/كتان/بلاك أوت — كل طبقة بلونها وبخط أصغر من الأساسي.
  Widget _sidesText(
    _Measurement item,
    TextDecoration? decoration,
    Color? decorationColor,
  ) {
    final spans = <InlineSpan>[];

    void add(String text, Color color) {
      if (spans.isNotEmpty) {
        spans.add(
          TextSpan(
            text: '  +  ',
            style: TextStyle(
              color: AppPalette.text.withValues(alpha: 0.45),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      }
      spans.add(
        TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            decoration: decoration,
            decorationColor: decorationColor,
          ),
        ),
      );
    }

    if (item.heavyEnabled) {
      add('${_toArabic(item.velvetSides)} قطيفة', AppPalette.amber);
    }
    if (item.lightLayers > 0) {
      add('${_toArabic(item.lightSides)} كتان', AppPalette.mint);
    }
    if (item.blackoutEnabled) {
      add('بلاك أوت', AppPalette.violet);
    }
    if (spans.isEmpty) {
      add('بدون أجناب', AppPalette.text.withValues(alpha: 0.5));
    }

    return Text.rich(TextSpan(children: spans));
  }

  /// عدد العجل المختصر للسطر الأخير (من غير شريط لتوفير المساحة).
  String _wheelsCountLine(_Measurement item, _Calculation calc) {
    final h = item.heavyEnabled;
    final l = item.lightLayers > 0;
    if (!h && !l) return '';
    if (h && l) {
      return 'عجل ${calc.heavyWheelsLabel} + ${_toArabic(calc.lightWheels)}';
    }
    if (h) return 'عجل ${calc.heavyWheelsLabel}';
    return 'عجل ${_toArabic(calc.lightWheels)}';
  }

  /// حبّات القماش الظاهرة على الكارت (ثقيل / خفيف / بلاك أوت)
  List<Widget> _fabricPills(
    _Measurement item,
    _Calculation calc,
    double pb,
    TextDecoration? decoration,
    Color? decorationColor,
  ) {
    final pills = <Widget>[];

    void add(String text, Color color) {
      if (pills.isNotEmpty) {
        pills.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Text(
              '+',
              style: TextStyle(
                color: AppPalette.text.withValues(alpha: 0.54),
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
        );
      }
      pills.add(_meterPill(text, color, pb, decoration, decorationColor));
    }

    if (item.heavyEnabled) {
      add('${_fmtAr(calc.heavyMeters)} م ثقيل', AppPalette.amber);
    }
    if (item.lightLayers > 0) {
      add('${_fmtAr(calc.lightMeters)} م خفيف', AppPalette.mint);
    }
    if (item.blackoutEnabled) {
      add('${_fmtAr(calc.blackoutMeters)} م بلاك أوت', AppPalette.violet);
    }
    return pills;
  }

  /// حبّة ملوّنة لعدد الأمتار (ثقيل / خفيف / بلاك أوت)
  Widget _meterPill(
    String text,
    Color color,
    double pb,
    TextDecoration? decoration,
    Color? decorationColor,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.5, vertical: 1 + pb),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: 0.26)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 12.5,
          decoration: decoration,
          decorationColor: decorationColor,
        ),
      ),
    );
  }
}
