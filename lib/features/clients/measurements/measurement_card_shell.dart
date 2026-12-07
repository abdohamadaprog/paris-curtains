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
    // مساحات أقل بوضوح من غير ما الكارت يتزنّق: صفوف متلاصقة بشكل مرتّب.
    final double gap = 0.8 + 2.2 * k;
    final double pv = 2.2 + 3.2 * k;
    final double pb = 1.0 * k;
    final double btnH = 21 + 4 * k;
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
    final wheelEntries = _wheelEntries(item, calc);

    // ستايل الشطب على كامل نصوص الكارت عند التعطيل
    final cardDecoration = disabled ? TextDecoration.lineThrough : null;
    final cardDecorColor = disabled
        ? AppPalette.redStrong.withValues(alpha: 0.8)
        : null;

    final fabricPills = _fabricPills(
      item,
      calc,
      pb,
      cardDecoration,
      cardDecorColor,
    );

    final radius = bare ? 14.0 : 16.0;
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
                    colors: disabled
                        ? (AppPalette.isDark
                              ? const [_luxSurface, _luxBg2]
                              : const [Color(0xFFF7F5F0), Color(0xFFF1ECE1)])
                        : (AppPalette.isDark
                              ? const [Color(0xFF2A2A24), _luxSurface2, _luxBg2]
                              : const [
                                  Color(0xFFFFF8E8),
                                  Color(0xFFFFFCF5),
                                  Color(0xFFFAF3E4),
                                ]),
                    stops: disabled ? null : const [0.0, 0.42, 1.0],
                  ),
                  borderRadius: BorderRadius.circular(radius),
                  // مهم: لازم لون الحدود يكون موحّد لكل الأضلاع مع وجود
                  // borderRadius، وإلا Flutter بيرمي استثناء وقت الرسم
                  // (box_border.dart: "A borderRadius can only be given on
                  // borders with uniform colors") والكارت بيترسم خلفيته بس
                  // من غير أي محتوى. لمعة الحد العلوي بتترسم كطبقة داخلية.
                  border: Border.all(
                    color: disabled
                        ? _line.withValues(alpha: 0.65)
                        : Colors.black.withValues(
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
                        ],
                ),
          child: InkWell(
            onTap: () => _openQuickEdit(item),
            borderRadius: BorderRadius.circular(radius),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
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
                          height: 2.0,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                accent.withValues(alpha: 0.0),
                                accent.withValues(alpha: 0.35),
                                Color.lerp(
                                  accent,
                                  _neon,
                                  0.55,
                                )!.withValues(alpha: 0.75),
                                accent.withValues(alpha: 0.35),
                                accent.withValues(alpha: 0.0),
                              ],
                              stops: const [0.0, 0.18, 0.5, 0.82, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ),

                  // الكارت كانه متوضّع تحت ضوء ذهبي ناعم — زخرفة فقط.
                  if (!disabled)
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
                                _gold.withValues(
                                  alpha: AppPalette.isDark ? 0.20 : 0.14,
                                ),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (!disabled)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [
                                _gold.withValues(
                                  alpha: AppPalette.isDark ? 0.13 : 0.10,
                                ),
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
                  Opacity(
                    opacity: disabled ? 0.5 : 1.0,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 9,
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
                                    width: 21,
                                    height: 21,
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
                                          : _text.withValues(alpha: 0.30),
                                      size: 15,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),

                                // أيقونة الشباك الذهبية بتموجاتها بجانب الاسم
                                _windowBadge(),
                                const SizedBox(width: 4),

                                // اسم المقاس (لمسة = تعديل سريع) — متوسط
                                // بين أيقونة الشباك والعرض ومكبّر شوية.
                                Expanded(
                                  child: Center(
                                    // رفع بسيط للاسم عن خط السطر عشان ما يبانش ساقط.
                                    child: Transform.translate(
                                      offset: const Offset(0, -2),
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => _openQuickEdit(item),
                                        child: _gradientName(
                                          item.name.text.trim().isEmpty
                                              ? 'مقاس بدون اسم'
                                              : item.name.text.trim(),
                                          disabled: disabled,
                                          decorationColor: cardDecorColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // العرض — أهم رقم في الكارت
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _openQuickEdit(item),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: pb + 1,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topRight,
                                        end: Alignment.bottomLeft,
                                        colors: [
                                          _gold.withValues(alpha: 0.26),
                                          Color.lerp(
                                            _gold,
                                            accent,
                                            0.25,
                                          )!.withValues(alpha: 0.14),
                                          _gold.withValues(alpha: 0.05),
                                        ],
                                        stops: const [0.0, 0.55, 1.0],
                                      ),
                                      borderRadius: BorderRadius.circular(11),
                                      border: Border.all(
                                        color: _gold.withValues(alpha: 0.45),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _gold.withValues(alpha: 0.12),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Text(
                                          widthText,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 21,
                                            fontWeight: FontWeight.w900,
                                            height: 1.05,
                                            decoration: cardDecoration,
                                            decorationColor: cardDecorColor,
                                          ),
                                        ),
                                        Text(
                                          ' متر',
                                          style: TextStyle(
                                            color: _neon,
                                            fontSize: 10.5,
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
                                    width: 27,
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
                                    width: 23,
                                    height: btnH,
                                  ),
                                  padding: EdgeInsets.zero,
                                  tooltip: 'حذف المقاس',
                                  icon: _trash3DIcon(),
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
                                            color: _text.withValues(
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
                            // السطر ٢: [قماش ثقيل] [قماش خفيف] [الطراز]  ...  [بيت ستارة/كابولي]
                            // حبّات القماش والطراز يمين، ونوع السقف في أقصى الشمال.
                            // ========================================================
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        if (item.hasException) ...[
                                          Tooltip(
                                            message: item.exceptionSummary,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 5,
                                                    vertical: 1,
                                                  ),
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topRight,
                                                  end: Alignment.bottomLeft,
                                                  colors: [
                                                    AppPalette.violet
                                                        .withValues(
                                                          alpha: 0.20,
                                                        ),
                                                    Colors.transparent,
                                                  ],
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                border: Border.all(
                                                  color: AppPalette.violet
                                                      .withValues(alpha: 0.38),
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
                                          const SizedBox(width: 4),
                                        ],
                                        for (
                                          var i = 0;
                                          i < fabricPills.length;
                                          i++
                                        ) ...[
                                          fabricPills[i],
                                          if (i < fabricPills.length - 1) ...[
                                            const SizedBox(width: 2),
                                            Text(
                                              '+',
                                              style: TextStyle(
                                                color: _text.withValues(
                                                  alpha: 0.54,
                                                ),
                                                fontWeight: FontWeight.bold,
                                                fontSize: 11,
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                          ] else
                                            const SizedBox(width: 4),
                                        ],
                                        _quickSelectMenu<_WorkMethod>(
                                          label: item.method.label,
                                          iconWidget: _methodIcon(item.method),
                                          color: _gold,
                                          items: _WorkMethod.values,
                                          itemLabel: (v) => v.label,
                                          itemIconBuilder: (v) =>
                                              _methodIcon(v, size: 14),
                                          onSelected: (val) {
                                            _rebuild(() => item.method = val);
                                            _triggerAutoSave();
                                          },
                                          cardDecoration: cardDecoration,
                                          cardDecorColor: cardDecorColor,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                // بيت ستارة / كابولي في أقصى الشمال.
                                SizedBox(
                                  width: 88,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: _quickSelectMenu<_CeilingType>(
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
                                  ),
                                ),
                              ],
                            ),

                            SizedBox(height: gap + 1),

                            // ========================================================
                            // السطر ٣ (الأخير): [خياطة ثقيل] [خياطة خفيف] [العجل] [الارتفاع]
                            // الخياطة تحت حبّات الأمتار في النص، والعجل قبل الارتفاع،
                            // والارتفاع في أقصى الشمال عشان الكارت يبقي مهندم.
                            // ========================================================
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // صف واحد إجباري: تقيل وخفيف جنب بعض في نفس
                                // السطر، والـ FittedBox يصغّرهم لو المساحة ضيقة
                                // بدل ما يلفّوا لسطر رابع أو خامس.
                                Expanded(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      if (item.heavyEnabled &&
                                          calc.heavyHeight > 0)
                                        Flexible(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerRight,
                                            child: _sewChip(
                                              'تقيل',
                                              calc.heavyHeight,
                                              sideCount: item.velvetSides,
                                              frameColor: AppPalette.cyan,
                                            ),
                                          ),
                                        ),
                                      if (item.heavyEnabled &&
                                          calc.heavyHeight > 0 &&
                                          item.lightLayers > 0 &&
                                          calc.lightHeight > 0)
                                        const SizedBox(width: 4),
                                      if (item.lightLayers > 0 &&
                                          calc.lightHeight > 0)
                                        Flexible(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerRight,
                                            child: _sewChip(
                                              'خفيف',
                                              calc.lightHeight,
                                              sideCount: item.lightSides,
                                              frameColor: AppPalette.redStrong,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                // العجل قبل الارتفاع: بند أزرق للتقيل وبند أحمر
                                // للخفيف، من غير جمعهم في نص واحد بـ +.
                                for (final wheel in wheelEntries) ...[
                                  const SizedBox(width: 5),
                                  _wheelBadge(
                                    wheel.key,
                                    pb: pb,
                                    frameColor: wheel.value,
                                    decoration: cardDecoration,
                                    decorationColor: cardDecorColor,
                                  ),
                                ],
                                const SizedBox(width: 5),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _openQuickEdit(item),
                                  child: Container(
                                    padding: EdgeInsets.fromLTRB(
                                      7,
                                      pb + 1.2,
                                      7,
                                      pb + 1.2,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topRight,
                                        end: Alignment.bottomLeft,
                                        colors: [
                                          _gold.withValues(alpha: 0.24),
                                          Color.lerp(
                                            _gold,
                                            _roseGold,
                                            0.20,
                                          )!.withValues(alpha: 0.10),
                                          _gold.withValues(alpha: 0.05),
                                        ],
                                        stops: const [0.0, 0.5, 1.0],
                                      ),
                                      borderRadius: BorderRadius.circular(11),
                                      border: Border.all(
                                        color: _gold.withValues(alpha: 0.46),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _gold.withValues(alpha: 0.12),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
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
                              ],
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

  /// شارة شباك/بلكونة بتموجات دائرية خفيفة بجانب اسم المقاس.
  Widget _windowBadge({IconData icon = Icons.window_rounded, Color? color}) {
    final c = color ?? _gold;
    return SizedBox(
      width: 24,
      height: 24,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  c.withValues(alpha: AppPalette.isDark ? 0.24 : 0.16),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.withValues(alpha: 0.42)),
            ),
          ),
          Container(
            width: 19,
            height: 19,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.withValues(alpha: 0.26)),
            ),
          ),
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.withValues(alpha: 0.18)),
            ),
          ),
          Icon(icon, size: 13, color: c),
        ],
      ),
    );
  }

  /// اسم المقاس بخط عربي تاني، مكتوب بتدرّج راقي (ذهبي / نيون للبلكونة).
  Widget _gradientName(
    String name, {
    required bool disabled,
    required Color? decorationColor,
    List<Color>? colors,
  }) {
    final style = TextStyle(
      fontFamily: 'Aref Ruqaa',
      fontSize: 25,
      fontWeight: FontWeight.bold,
      height: 1.08,
      decoration: disabled ? TextDecoration.lineThrough : null,
      decorationColor: decorationColor,
      decorationThickness: 2,
    );
    if (disabled) {
      return Text(
        name,
        maxLines: 1,
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
        style: style.copyWith(color: _text.withValues(alpha: 0.52)),
      );
    }
    return ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.centerRight,
        end: Alignment.centerLeft,
        colors: colors ?? [Color(0xFFFCE8BF), _neon, _gold, Color(0xFFB8873F)],
      ).createShader(bounds),
      blendMode: BlendMode.srcIn,
      child: Text(
        name,
        maxLines: 1,
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
        style: style.copyWith(color: Colors.white),
      ),
    );
  }

  /// سلة حمراء بلمسة ثلاثية الأبعاد من غير تغيير في سلوك الحذف.
  Widget _trash3DIcon() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.translate(
          offset: const Offset(1.2, 1.6),
          child: Icon(Icons.delete_rounded, size: 19, color: Color(0xFF731A22)),
        ),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFF9A8B), Color(0xFFE0364A)],
          ).createShader(bounds),
          blendMode: BlendMode.srcIn,
          child: const Icon(
            Icons.delete_rounded,
            size: 19,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  /// لون كارت مميز لكل مقاس — ألوان دافئة منسجمة مع هوية باريس الذهبية.
  Color _cardAccent(int index) {
    const palette = [
      Color(0xFFD8AE65), // ذهبي
      Color(0xFFCE932F), // عنبري دافئ
      Color(0xFFB8753A), // نحاسي
      Color(0xFFD89A82), // وردي ذهبي
      Color(0xFFC0A25E), // شامبانيا
    ];
    return palette[index % palette.length];
  }

  /// أيقونة 3D مرتبطة بنظام الشغل: ويفي / دابل ويفي / حلقات كبس.
  Widget _methodIcon(_WorkMethod method, {double size = 12}) {
    return CurtainCategoryIcon(
      category: method.label,
      size: size,
      color: _gold,
      active: true,
    );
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
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                height: 1.05,
                decoration: decoration,
                decorationColor: decorationColor,
              ),
            ),
            Text(
              ' م',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// بيت الخياطة: الكلام ذهبي والبرواز هو اللون المميّز للطبقة،
  /// والدايرة النيون جوّه البيت بتقول جنب (١) ولا جنبين (٢).
  Widget _sewChip(
    String label,
    double meters, {
    required Color frameColor,
    int? sideCount,
  }) {
    return Container(
      constraints: const BoxConstraints(minWidth: 92, minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            frameColor.withValues(alpha: 0.20),
            Colors.transparent,
            frameColor.withValues(alpha: 0.08),
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: frameColor.withValues(alpha: 0.46)),
        boxShadow: [
          BoxShadow(color: frameColor.withValues(alpha: 0.16), blurRadius: 8),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            label,
            style: TextStyle(
              color: _gold.withValues(alpha: 0.92),
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: _fmtAr(meters),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                TextSpan(
                  text: ' م',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (sideCount != null) ...[
            const SizedBox(width: 5),
            // عكس الدايرة: الدايرة نيون مصبوب ورقمها أبيض بظل خفيف،
            // عشان يبان واضح على التقيل (سماوي) والخفيف (أحمر).
            Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Color.lerp(frameColor, Colors.white, 0.38)!,
                    frameColor,
                    Color.lerp(frameColor, Colors.black, 0.22)!,
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.55),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: frameColor.withValues(alpha: 0.55),
                    blurRadius: 9,
                  ),
                ],
              ),
              child: Text(
                _toArabic(sideCount),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  height: 1,
                  shadows: [
                    Shadow(
                      color: Colors.black.withValues(alpha: 0.62),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// عرض العجل على الكارت: بند مستقل لكل طبقة (أزرق للتقيل وأحمر للخفيف)
  /// بدل ما يتكتبوا في نص واحد بـ +. الدابل ويفي بيعمل بندين حتى لو طبقة واحدة.
  List<MapEntry<String, Color>> _wheelEntries(
    _Measurement item,
    _Calculation calc,
  ) {
    if (item.method == _WorkMethod.press) return const [];

    String sideText(int total, int sides) {
      if (sides == 2) {
        final half = _toArabic(total ~/ 2);
        return '($half+$half)';
      }
      return _toArabic(total);
    }

    final entries = <MapEntry<String, Color>>[];
    final isDouble = item.method == _WorkMethod.doubleWave;

    if (item.heavyEnabled && calc.heavyWheels > 0) {
      entries.add(
        MapEntry(sideText(calc.heavyWheels, calc.heavySides), AppPalette.cyan),
      );
    }
    // الويفي العادي تقيل فقط. نظام العجل قدام/ورا (تقيل + خفيف)
    // خاص بالدابل ويفي لوحده، فما نضيفش بند خفيف هنا في الويفي العادي.
    if (isDouble && item.lightLayers > 0 && calc.lightWheels > 0) {
      // الخفيف في الدابل ويفي قطعة واحدة، فالعدد يتكتب كامل من غير تقسيم
      // لجنبين (لا (٢٦+٢٦)). الحساب نفسه متغيرش، بس العرض بس.
      entries.add(MapEntry(_toArabic(calc.lightWheels), AppPalette.redStrong));
    }

    // دابل ويفي = صفين عجل؛ لو الطبقة واحدة نكرّر نفس البند جنبه.
    if (isDouble && entries.length == 1) {
      entries.add(MapEntry(entries.first.key, entries.first.value));
    }

    return entries;
  }

  /// مربع العجل: البرواز أزرق للتقيل وأحمر للخفيف، والرقم أبيض عشان يبان،
  /// وكلمة «عجلة» رصاصية. وجنبين يتكتبوا (٢٦+٢٦) جوّه برواز واحد.
  Widget _wheelBadge(
    String text, {
    required double pb,
    required Color frameColor,
    required TextDecoration? decoration,
    required Color? decorationColor,
  }) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 96, minHeight: 30),
      padding: EdgeInsets.symmetric(horizontal: 7, vertical: 2.2 + pb * 0.3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            frameColor.withValues(alpha: 0.24),
            Color.lerp(frameColor, Colors.white, 0.18)!.withValues(alpha: 0.10),
            frameColor.withValues(alpha: 0.05),
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: frameColor.withValues(alpha: 0.58)),
        boxShadow: [
          BoxShadow(
            color: frameColor.withValues(alpha: 0.18),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'عجلة',
            style: TextStyle(
              color: _muted,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 14.5,
                height: 1.05,
                decoration: decoration,
                decorationColor: decorationColor,
                shadows: [
                  Shadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 2,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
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

    void add(String text, Color frameColor) {
      // الفاصل «+» بيتم إضافته في السطر نفسه، عشان المسافات تطلع متساوية.
      pills.add(
        _meterPill(text, _gold, frameColor, pb, decoration, decorationColor),
      );
    }

    if (item.heavyEnabled) {
      // تقيل: كلام دهبي + برواز نيون أزرق.
      add('${_fmtAr(calc.heavyMeters)} م ثقيل', AppPalette.cyan);
    }
    if (item.lightLayers > 0) {
      // خفيف: كلام دهبي + برواز أحمر.
      add('${_fmtAr(calc.lightMeters)} م خفيف', AppPalette.redStrong);
    }
    if (item.blackoutEnabled) {
      add('${_fmtAr(calc.blackoutMeters)} م بلاك أوت', AppPalette.violet);
    }
    return pills;
  }

  /// حبّة عدد الأمتار: الكلمة (ثقيل/خفيف/بلاك أوت) قبل الرقم، والرقم و«م» بيض،
  /// والبرواز نفس مقاس بند الخياطة اللي تحتها عشان السطرين يطلعوا مهندمين.
  Widget _meterPill(
    String text,
    Color textColor,
    Color frameColor,
    double pb,
    TextDecoration? decoration,
    Color? decorationColor,
  ) {
    final match = RegExp(r'^([\u0660-\u0669٫.,]+)\s*(.*)$').firstMatch(text);
    final number = match?.group(1) ?? text;
    final rest = match?.group(2) ?? '';
    final pieces = rest.trim().split(RegExp(r'\s+'));
    final hasUnit = pieces.isNotEmpty && pieces.first == 'م';
    final unit = hasUnit ? 'م' : '';
    final words = pieces.skip(hasUnit ? 1 : 0).join(' ');

    // الكلمة زي ما هي (٩٫٥)، والرقم متوسّط وكُبّر شوية بس (١٥٫٥).
    final numberStyle = TextStyle(
      fontWeight: FontWeight.w900,
      fontSize: 15.5,
      height: 1.05,
      decoration: decoration,
      decorationColor: decorationColor,
    );
    final wordStyle = TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 9.5,
      height: 1.05,
      decoration: decoration,
      decorationColor: decorationColor,
    );
    final unitStyle = TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 11,
      height: 1.05,
      decoration: decoration,
      decorationColor: decorationColor,
    );

    return Container(
      constraints: const BoxConstraints(minWidth: 92, minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            frameColor.withValues(alpha: 0.18),
            Colors.transparent,
            frameColor.withValues(alpha: 0.08),
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: frameColor.withValues(alpha: 0.46)),
        boxShadow: [
          BoxShadow(
            color: frameColor.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text.rich(
        TextSpan(
          children: [
            if (words.isNotEmpty)
              TextSpan(
                text: words,
                style: wordStyle.copyWith(color: textColor),
              ),
            TextSpan(
              text: ' $number',
              style: numberStyle.copyWith(color: Colors.white),
            ),
            if (unit.isNotEmpty)
              TextSpan(
                text: ' $unit',
                style: unitStyle.copyWith(color: Colors.white),
              ),
          ],
        ),
        // النص متوسّط جوّه البرواز، مش ملزوق في ناحية على حساب التانية.
        textAlign: TextAlign.center,
      ),
    );
  }
}
