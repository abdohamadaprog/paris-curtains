part of 'paris_client_measurements_page.dart';

// ============================================================================
// التعديل السريع من الكارت
//
// الفكرة: وانت واقف مع الزبون، مش محتاج تفتح المحرر الكامل عشان تغيّر اسم أو
// عرض/ارتفاع أو العجل — كل حاجة بلمسة واحدة من الكارت، والتغيير بيتحفظ على
// طول. المحرر الكامل باقي موجود للاستثناءات والتفاصيل الدقيقة.
// ============================================================================

extension _MeasurementQuickEdit on _ParisClientMeasurementsPageState {
  Future<void> _openQuickEdit(_Measurement item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => _QuickEditSheet(
        item: item,
        onChanged: () {
          _rebuild(() {});
          _triggerAutoSave();
        },
        onSaveAsTemplate: () {
          Navigator.of(context).pop();
          _saveAsTemplate(item);
        },
      ),
    );
  }
}

class _QuickEditSheet extends StatefulWidget {
  const _QuickEditSheet({
    required this.item,
    required this.onChanged,
    required this.onSaveAsTemplate,
  });

  final _Measurement item;
  final VoidCallback onChanged;
  final VoidCallback onSaveAsTemplate;

  @override
  State<_QuickEditSheet> createState() => _QuickEditSheetState();
}

class _QuickEditSheetState extends State<_QuickEditSheet> {
  _Measurement get item => widget.item;

  late final TextEditingController _widthCtrl;
  late final TextEditingController _heightCtrl;
  late final TextEditingController _heavyWidthCtrl;
  late final TextEditingController _heavyRatioCtrl;
  late final TextEditingController _lightWidthCtrl;
  late final TextEditingController _lightRatioCtrl;
  late final TextEditingController _blackoutWidthCtrl;
  late final TextEditingController _blackoutRatioCtrl;
  bool _showExceptions = false;

  @override
  void initState() {
    super.initState();
    _widthCtrl = TextEditingController(text: item.width.text);
    _heightCtrl = TextEditingController(text: item.height.text);
    _heavyWidthCtrl = _ctrlFor(item.heavyWidthOverride);
    _heavyRatioCtrl = _ctrlFor(item.heavyRatioOverride);
    _lightWidthCtrl = _ctrlFor(item.lightWidthOverride);
    _lightRatioCtrl = _ctrlFor(item.lightRatioOverride);
    _blackoutWidthCtrl = _ctrlFor(item.blackoutWidthOverride);
    _blackoutRatioCtrl = _ctrlFor(item.blackoutRatioOverride);
  }

  TextEditingController _ctrlFor(double? value) =>
      TextEditingController(text: value == null ? '' : _fmt(value));

  @override
  void dispose() {
    _widthCtrl.dispose();
    _heightCtrl.dispose();
    _heavyWidthCtrl.dispose();
    _heavyRatioCtrl.dispose();
    _lightWidthCtrl.dispose();
    _lightRatioCtrl.dispose();
    _blackoutWidthCtrl.dispose();
    _blackoutRatioCtrl.dispose();
    super.dispose();
  }

  /// قراءة استثناء: فاضي = القيمة الافتراضية.
  void _applyOverride(
    String raw,
    TextEditingController own,
    void Function(double?) apply,
  ) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      apply(null);
      _touch();
      return;
    }
    final value = _Measurement.toDouble(trimmed);
    apply(value > 0 ? value : null);
    _touch();
    if (value > 0) {
      final fixed = _fmt(value);
      if (own.text != fixed) {
        own.text = fixed;
        own.selection = TextSelection.collapsed(offset: fixed.length);
      }
    }
  }

  void _bump(bool isWidth, double delta) {
    final current = isWidth
        ? _Measurement.toDouble(item.width.text)
        : _Measurement.toDouble(item.height.text);
    final next = (current + delta).clamp(0.30, 20.0);
    _setSize(isWidth, next);
  }

  void _setSize(bool isWidth, double value) {
    final text = value.toStringAsFixed(2);
    final ctrl = isWidth ? _widthCtrl : _heightCtrl;
    if (isWidth) {
      item.width.text = text;
    } else {
      item.height.text = text;
    }
    if (ctrl.text != text) {
      ctrl.text = text;
      ctrl.selection = TextSelection.collapsed(offset: text.length);
    }
    setState(() {});
    widget.onChanged();
  }

  /// كتابة المقاس بالكيبورد مباشرة (أسرع من الزراير).
  void _onSizeTyped(bool isWidth, String raw) {
    if (isWidth) {
      item.width.text = raw;
    } else {
      item.height.text = raw;
    }
    setState(() {});
    widget.onChanged();
  }

  void _touch() {
    setState(() {});
    widget.onChanged();
  }

  /// Extension التصميم الجديد محتاج rebuild من غير setState المحمي.
  void _quickFreshSetState(VoidCallback fn) => setState(fn);

  @override
  Widget build(BuildContext context) => _freshBuild(context);

  /// التصميم القديم احتفظنا بيه كرجوع بس، الشاشة دلوقتي بتستخدم _freshBuild.
  // ignore: unused_element
  Widget _legacyBuild(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final calc = item.calculation;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        margin: EdgeInsets.only(top: MediaQuery.of(context).size.height * 0.10),
        decoration: BoxDecoration(
          // نفس جو الكروت: كحلي داكن + لمسة ذهبية رقيقة من فوق.
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppPalette.isDark
                ? const [Color(0xFF1B2942), _luxSurface, _luxBg]
                : const [Color(0xFFFBF5E8), Color(0xFFF4EDDC), _luxSurface2],
            stops: const [0.0, 0.40, 1.0],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(
            top: BorderSide(color: _gold.withValues(alpha: 0.72), width: 1.5),
          ),
          boxShadow: [
            BoxShadow(
              color: _gold.withValues(alpha: 0.16),
              blurRadius: 20,
              offset: const Offset(0, -3),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.42),
              blurRadius: 24,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // مقبض + عنوان
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: Column(
                    children: [
                      Center(
                        child: Container(
                          width: 46,
                          height: 4,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                _gold.withValues(alpha: 0.85),
                                Colors.transparent,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                                colors: [
                                  _gold.withValues(alpha: 0.28),
                                  Colors.transparent,
                                  _gold.withValues(alpha: 0.10),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: _gold.withValues(alpha: 0.48),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _gold.withValues(alpha: 0.16),
                                  blurRadius: 9,
                                ),
                              ],
                            ),
                            child: Center(
                              child: _goldIcon3D(
                                Icons.bolt_rounded,
                                size: 19,
                                active: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'تعديل سريع',
                                  style: TextStyle(
                                    color: _text,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  'أي تغيير هنا بيتحفظ لوحده على طول.',
                                  style: TextStyle(color: _muted, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: widget.onSaveAsTemplate,
                            style: TextButton.styleFrom(
                              foregroundColor: _muted,
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                            ),
                            icon: const Icon(
                              Icons.bookmark_add_outlined,
                              size: 15,
                            ),
                            label: const Text(
                              'حفظ كقالب',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'إغلاق',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => Navigator.of(context).pop(),
                            icon: Icon(Icons.close_rounded, color: _muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ------------------------------------------------ الاسم
                        _label('اسم المقاس'),
                        const SizedBox(height: 5),
                        TextField(
                          controller: item.name,
                          onChanged: (_) => widget.onChanged(),
                          textInputAction: TextInputAction.done,
                          style: TextStyle(
                            color: _gold,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                          decoration: _fieldDecoration(
                            hint: 'مثال: شباك صالة ١',
                          ),
                        ),
                        const SizedBox(height: 12),

                        // --------------------------------------- العرض والارتفاع
                        Row(
                          children: [
                            Expanded(
                              child: _sizeBox(
                                label: 'العرض',
                                controller: _widthCtrl,
                                onTyped: (v) => _onSizeTyped(true, v),
                                onBump: (d) => _bump(true, d),
                                presets: const [2.00, 2.50, 3.00, 3.50, 4.00],
                                onPreset: (v) => _setSize(true, v),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _sizeBox(
                                label: 'الارتفاع',
                                controller: _heightCtrl,
                                onTyped: (v) => _onSizeTyped(false, v),
                                onBump: (d) => _bump(false, d),
                                presets: const [2.40, 2.60, 2.80, 2.95, 3.20],
                                onPreset: (v) => _setSize(false, v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // -------------------------------------- العجل (يدوي/تلقائي)
                        _label('العجل'),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: item.wheels,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => _touch(),
                                style: TextStyle(
                                  color: _text,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                                decoration: _fieldDecoration(
                                  hint: 'تلقائي — سيبها فاضية',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: _navyLight.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: _navyLight.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    'عجل',
                                    style: TextStyle(
                                      color: _navyLight,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    _autoWheelsLabel(calc),
                                    style: TextStyle(
                                      color: _navyLight,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (item.wheels.text.trim().isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'الفاضي = الحساب التلقائي. اكتب رقم لو محتاج تظبطه.',
                              style: TextStyle(color: _muted, fontSize: 10.5),
                            ),
                          ),
                        const SizedBox(height: 12),

                        // --------------------------------------------- الطريقة والسقف
                        _label('طريقة التعليق'),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final m in _WorkMethod.values)
                              _chip(
                                label: m.label,
                                on: item.method == m,
                                onTap: () {
                                  item.method = m;
                                  _touch();
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _label('السقف'),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final c in _CeilingType.values)
                              _chip(
                                label: c.label,
                                on: item.ceiling == c,
                                onTap: () {
                                  item.ceiling = c;
                                  _touch();
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // --------------------------------------------------- الطبقات
                        _label('الطبقات'),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Expanded(
                              child: _toggle(
                                title: 'ثقيل',
                                subtitle: 'قطيفة',
                                value: item.heavyEnabled,
                                onChanged: (v) {
                                  item.heavyEnabled = v;
                                  _touch();
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _toggle(
                                title: 'خفيف',
                                subtitle: 'كسرات',
                                value: item.lightLayers > 0,
                                onChanged: (v) {
                                  item.lightLayers = v ? 1 : 0;
                                  _touch();
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _toggle(
                                title: 'بلاك أوت',
                                subtitle: 'طبقة',
                                value: item.blackoutEnabled,
                                onChanged: (v) {
                                  item.blackoutEnabled = v;
                                  _touch();
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _label('أجناب القطيفة'),
                            const SizedBox(width: 8),
                            for (final n in const [1, 2])
                              Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: _chip(
                                  label: '${_toArabic(n)} جنب',
                                  on: item.velvetSides == n,
                                  onTap: () {
                                    item.velvetSides = n;
                                    _touch();
                                  },
                                ),
                              ),
                          ],
                        ),
                        if (item.lightLayers > 0) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _label('أجناب الخفيف'),
                              const SizedBox(width: 8),
                              for (final n in const [1, 2])
                                Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: _chip(
                                    label: '${_toArabic(n)} جنب',
                                    on: item.lightSides == n,
                                    onTap: () {
                                      item.lightSides = n;
                                      _touch();
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),

                        // ------------------------------------ استثناءات القماش
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => setState(
                            () => _showExceptions = !_showExceptions,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Icon(
                                  _showExceptions
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                  color: _muted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'استثناءات القماش (اختياري)',
                                  style: TextStyle(
                                    color: _muted,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (item.hasException) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppPalette.violet.withValues(
                                        alpha: 0.15,
                                      ),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      'مفعّل',
                                      style: TextStyle(
                                        color: AppPalette.violet,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (_showExceptions) ...[
                          const SizedBox(height: 4),
                          if (item.heavyEnabled)
                            _exceptionRow(
                              title: 'ثقيل',
                              color: _navyLight,
                              widthCtrl: _heavyWidthCtrl,
                              ratioCtrl: _heavyRatioCtrl,
                              widthHint: 'عرض ${_fmtAr(item.baseWidth)}',
                              ratioHint: '× ${_fmtAr(item.defaultHeavyRatio)}',
                              onWidth: (v) => _applyOverride(
                                v,
                                _heavyWidthCtrl,
                                (x) => item.heavyWidthOverride = x,
                              ),
                              onRatio: (v) => _applyOverride(
                                v,
                                _heavyRatioCtrl,
                                (x) => item.heavyRatioOverride = x,
                              ),
                            ),
                          if (item.lightLayers > 0)
                            _exceptionRow(
                              title: 'خفيف',
                              color: AppPalette.mint,
                              widthCtrl: _lightWidthCtrl,
                              ratioCtrl: _lightRatioCtrl,
                              widthHint: 'عرض ${_fmtAr(item.baseWidth)}',
                              ratioHint: '× ${_fmtAr(item.defaultLightRatio)}',
                              onWidth: (v) => _applyOverride(
                                v,
                                _lightWidthCtrl,
                                (x) => item.lightWidthOverride = x,
                              ),
                              onRatio: (v) => _applyOverride(
                                v,
                                _lightRatioCtrl,
                                (x) => item.lightRatioOverride = x,
                              ),
                            ),
                          if (item.blackoutEnabled)
                            _exceptionRow(
                              title: 'بلاك أوت',
                              color: AppPalette.violet,
                              widthCtrl: _blackoutWidthCtrl,
                              ratioCtrl: _blackoutRatioCtrl,
                              widthHint: 'عرض ${_fmtAr(item.baseWidth)}',
                              ratioHint: '× ${_fmtAr(item.blackoutRatio)}',
                              onWidth: (v) => _applyOverride(
                                v,
                                _blackoutWidthCtrl,
                                (x) => item.blackoutWidthOverride = x,
                              ),
                              onRatio: (v) => _applyOverride(
                                v,
                                _blackoutRatioCtrl,
                                (x) => item.blackoutRatioOverride = x,
                              ),
                            ),
                          const SizedBox(height: 2),
                        ],
                        const SizedBox(height: 14),

                        // ------------------------------------------- ملخص القماش
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [
                                _gold.withValues(alpha: 0.12),
                                _insetAlt,
                                Color(0xFF05080F).withValues(alpha: 0.30),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _gold.withValues(alpha: 0.34),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _gold.withValues(alpha: 0.10),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: [
                              if (item.heavyEnabled)
                                _summaryItem(
                                  'قماش ثقيل',
                                  '${_fmtAr(calc.heavyMeters)} م',
                                  _navyLight,
                                ),
                              if (item.lightLayers > 0)
                                _summaryItem(
                                  'قماش خفيف',
                                  '${_fmtAr(calc.lightMeters)} م',
                                  AppPalette.mint,
                                ),
                              if (item.blackoutEnabled)
                                _summaryItem(
                                  'بلاك أوت',
                                  '${_fmtAr(calc.blackoutMeters)} م',
                                  AppPalette.violet,
                                ),
                              _summaryItem(
                                'قماش العجل',
                                '${_fmtAr(calc.wheelsFabricMeters)} م',
                                _cream,
                              ),
                              _summaryItem(
                                'شريط العجل',
                                '${_fmtAr(calc.heavyTapeMeters + calc.lightTapeMeters)} م',
                                _navySoft,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        _add3DButton(
                          label: 'تم',
                          icon: Icons.check_rounded,
                          height: 50,
                          fontSize: 15,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _exceptionRow({
    required String title,
    required Color color,
    required TextEditingController widthCtrl,
    required TextEditingController ratioCtrl,
    required String widthHint,
    required String ratioHint,
    required ValueChanged<String> onWidth,
    required ValueChanged<String> onRatio,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(
              title,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(child: _miniField(widthCtrl, widthHint, onWidth)),
          const SizedBox(width: 6),
          Expanded(child: _miniField(ratioCtrl, ratioHint, onRatio)),
        ],
      ),
    );
  }

  Widget _miniField(
    TextEditingController controller,
    String hint,
    ValueChanged<String> onChanged,
  ) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: onChanged,
      textInputAction: TextInputAction.done,
      style: TextStyle(
        color: _text,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: _insetAlt,
        hintText: hint,
        hintStyle: TextStyle(color: _muted, fontSize: 11),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: BorderSide(color: _line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: BorderSide(color: _line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: BorderSide(color: _gold),
        ),
      ),
    );
  }

  String _autoWheelsLabel(_Calculation calc) {
    final h = item.heavyEnabled ? calc.heavyWheels : 0;
    final l = item.lightLayers > 0 ? calc.lightWheels : 0;
    if (h > 0 && l > 0 && h != l) {
      return '${_toArabic(h)} / ${_toArabic(l)}';
    }
    return _toArabic(h > 0 ? h : l);
  }

  InputDecoration _fieldDecoration({required String hint}) {
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: _insetAlt,
      hintText: hint,
      hintStyle: TextStyle(color: _muted, fontSize: 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _gold),
      ),
    );
  }

  Widget _label(String text) => Text(
    text,
    style: TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w700),
  );

  Widget _chip({
    required String label,
    required bool on,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: on ? _gold : _insetAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: on ? _gold : _line),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: on ? _bg : _text,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _toggle({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(
          color: value ? _gold.withValues(alpha: 0.10) : _insetAlt,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: value ? _gold.withValues(alpha: 0.40) : _line,
          ),
        ),
        child: Row(
          children: [
            Icon(
              value ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 16,
              color: value ? _gold : _muted,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: _text,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(subtitle, style: TextStyle(color: _muted, fontSize: 9)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sizeBox({
    required String label,
    required TextEditingController controller,
    required ValueChanged<String> onTyped,
    required ValueChanged<double> onBump,
    required List<double> presets,
    required ValueChanged<double> onPreset,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            _gold.withValues(alpha: 0.16),
            _gold.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _gold.withValues(alpha: 0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          Row(
            children: [
              _stepBtn(Icons.remove_rounded, () => onBump(-0.05)),
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.center,
                  onChanged: onTyped,
                  textInputAction: TextInputAction.next,
                  style: TextStyle(
                    color: _text,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: '٠٫٠٠',
                    hintStyle: TextStyle(
                      color: _muted.withValues(alpha: 0.6),
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                    suffixText: 'م',
                    suffixStyle: TextStyle(
                      color: _neon,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              _stepBtn(Icons.add_rounded, () => onBump(0.05)),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final p in presets)
                InkWell(
                  borderRadius: BorderRadius.circular(7),
                  onTap: () => onPreset(p),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _panel.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: _line),
                    ),
                    child: Text(
                      _fmtAr(p),
                      style: TextStyle(
                        color: _textSoft,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: _panel.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: _line),
        ),
        child: Icon(icon, size: 18, color: _gold),
      ),
    );
  }

  Widget _summaryItem(String label, String value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label ', style: TextStyle(color: _muted, fontSize: 10.5)),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
