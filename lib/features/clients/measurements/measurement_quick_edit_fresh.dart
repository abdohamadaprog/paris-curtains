part of 'paris_client_measurements_page.dart';

// ============================================================================
// التعديل السريع — تصميم جديد مختصر
//
// ده الشيت اللي بيفتح فعلًا لما تضغط على كارت المقاس. التصميم القديم كان طويل
// ومليان عناوين؛ النسخة دولا حطّت كل اللي بتستخدمه غالبًا في شاشة واحدة قصيرة:
// اسم + عرض/ارتفاع + طريقة/سقف + طبقات + عجل + النتيجة + تم.
// استثناءات القماش لسه موجودة لكن ورا «خيارات إضافية» عشان ما تزحمش الشاشة.
//
// المنطق كله مستعار من _QuickEditSheetState: نفس الـ controllers، نفس الحساب،
// نفس الحفظ التلقائي، نفس القالب، نفس الاستثناءات. مفيش أي تغيير في البيانات.
// ============================================================================

extension _FreshQuickEditSheet on _QuickEditSheetState {
  Widget _freshBuild(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final screenH = MediaQuery.of(context).size.height;
    final calc = item.calculation;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        margin: EdgeInsets.only(top: screenH * 0.16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppPalette.isDark
                ? const [Color(0xFF1B2942), _luxSurface, _luxBg]
                : const [Color(0xFFFBF5E8), Color(0xFFF4EDDC), _luxSurface2],
            stops: const [0.0, 0.40, 1.0],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: _gold.withValues(alpha: 0.7), width: 1.5),
          ),
          boxShadow: [
            BoxShadow(
              color: _gold.withValues(alpha: 0.14),
              blurRadius: 18,
              offset: const Offset(0, -3),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.38),
              blurRadius: 22,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: screenH * 0.78),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _freshHandle(),
                  _freshHeader(context),
                  Flexible(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _freshMetrics(),
                          const SizedBox(height: 8),
                          _freshInlineGroup('الطريقة', [
                            for (final m in _WorkMethod.values)
                              _freshChoice(
                                label: m.label,
                                on: item.method == m,
                                onTap: () {
                                  item.method = m;
                                  _touch();
                                },
                              ),
                          ]),
                          const SizedBox(height: 5),
                          _freshInlineGroup('السقف', [
                            for (final c in _CeilingType.values)
                              _freshChoice(
                                label: c.label,
                                on: item.ceiling == c,
                                onTap: () {
                                  item.ceiling = c;
                                  _touch();
                                },
                              ),
                          ]),
                          const SizedBox(height: 5),
                          _freshInlineGroup('الطبقات', [
                            _freshChoice(
                              label: 'ثقيل',
                              on: item.heavyEnabled,
                              color: _navyLight,
                              onTap: () {
                                item.heavyEnabled = !item.heavyEnabled;
                                _touch();
                              },
                            ),
                            _freshChoice(
                              label: 'خفيف',
                              on: item.lightLayers > 0,
                              color: AppPalette.mint,
                              onTap: () {
                                item.lightLayers = item.lightLayers > 0 ? 0 : 1;
                                _touch();
                              },
                            ),
                            _freshChoice(
                              label: 'بلاك أوت',
                              on: item.blackoutEnabled,
                              color: AppPalette.violet,
                              onTap: () {
                                item.blackoutEnabled = !item.blackoutEnabled;
                                _touch();
                              },
                            ),
                          ]),
                          if (item.heavyEnabled || item.lightLayers > 0) ...[
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                if (item.heavyEnabled)
                                  Expanded(
                                    child: _freshInlineGroup('أجناب ثقيل', [
                                      for (final n in const [1, 2])
                                        _freshChoice(
                                          label: _toArabic(n),
                                          on: item.velvetSides == n,
                                          onTap: () {
                                            item.velvetSides = n;
                                            _touch();
                                          },
                                        ),
                                    ]),
                                  ),
                                if (item.lightLayers > 0) ...[
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _freshInlineGroup('أجناب خفيف', [
                                      for (final n in const [1, 2])
                                        _freshChoice(
                                          label: _toArabic(n),
                                          on: item.lightSides == n,
                                          onTap: () {
                                            item.lightSides = n;
                                            _touch();
                                          },
                                        ),
                                    ]),
                                  ),
                                ],
                              ],
                            ),
                          ],
                          const SizedBox(height: 8),
                          _freshWheels(calc),
                          const SizedBox(height: 8),
                          _freshSummary(calc),
                          _freshAdvanced(),
                          const SizedBox(height: 2),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
                    child: _add3DButton(
                      label: 'تم',
                      icon: Icons.check_rounded,
                      height: 46,
                      fontSize: 14,
                      onTap: () => Navigator.of(context).pop(),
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

  Widget _freshHandle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 4),
      child: Center(
        child: Container(
          width: 44,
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
    );
  }

  Widget _freshHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 7),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _gold.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _gold.withValues(alpha: 0.4)),
                ),
                child: Center(
                  child: _goldIcon3D(
                    Icons.bolt_rounded,
                    size: 18,
                    active: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'تعديل سريع',
                  style: TextStyle(
                    color: _text,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'حفظ كقالب',
                visualDensity: VisualDensity.compact,
                onPressed: widget.onSaveAsTemplate,
                icon: Icon(
                  Icons.bookmark_add_outlined,
                  size: 18,
                  color: _muted,
                ),
              ),
              IconButton(
                tooltip: 'إغلاق',
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, size: 19, color: _muted),
              ),
            ],
          ),
          const SizedBox(height: 5),
          TextField(
            controller: item.name,
            onChanged: (_) => widget.onChanged(),
            textInputAction: TextInputAction.done,
            style: TextStyle(
              color: _gold,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
            decoration: _fieldDecoration(hint: 'اسم المقاس'),
          ),
        ],
      ),
    );
  }

  Widget _freshMetrics() {
    return Row(
      children: [
        Expanded(
          child: _freshMetric(
            label: 'العرض',
            controller: _widthCtrl,
            isWidth: true,
            presets: const [2.50, 3.00, 3.50, 4.00],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _freshMetric(
            label: 'الارتفاع',
            controller: _heightCtrl,
            isWidth: false,
            presets: const [2.60, 2.80, 2.95, 3.20],
          ),
        ),
      ],
    );
  }

  Widget _freshMetric({
    required String label,
    required TextEditingController controller,
    required bool isWidth,
    required List<double> presets,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
      decoration: BoxDecoration(
        color: _gold.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _gold.withValues(alpha: 0.32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: _gold,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              _stepBtn(Icons.remove_rounded, () => _bump(isWidth, -0.05)),
              const SizedBox(width: 4),
              _stepBtn(Icons.add_rounded, () => _bump(isWidth, 0.05)),
            ],
          ),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            onChanged: (v) => _onSizeTyped(isWidth, v),
            textInputAction: TextInputAction.next,
            style: TextStyle(
              color: _text,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: '٠٫٠٠',
              hintStyle: TextStyle(
                color: _muted.withValues(alpha: 0.5),
                fontSize: 21,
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
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final p in presets)
                InkWell(
                  borderRadius: BorderRadius.circular(7),
                  onTap: () => _setSize(isWidth, p),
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

  Widget _freshInlineGroup(String label, List<Widget> chips) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 58,
          child: Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Text(
              label,
              style: TextStyle(
                color: _muted,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(child: Wrap(spacing: 5, runSpacing: 5, children: chips)),
      ],
    );
  }

  Widget _freshChoice({
    required String label,
    required bool on,
    required VoidCallback onTap,
    Color? color,
  }) {
    final c = color ?? _gold;
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 130),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: on ? c.withValues(alpha: 0.16) : _insetAlt,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: on ? c : _line),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: on ? c : _textSoft,
            fontSize: 11.5,
            fontWeight: on ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _freshWheels(_Calculation calc) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: item.wheels,
            keyboardType: TextInputType.number,
            onChanged: (_) => _touch(),
            style: TextStyle(
              color: _text,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
            decoration: _fieldDecoration(hint: 'عجل تلقائي — اكتب رقم للتعديل'),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _navyLight.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _navyLight.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Text('العجل', style: TextStyle(color: _muted, fontSize: 9.5)),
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
    );
  }

  Widget _freshSummary(_Calculation calc) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: AppPalette.mint.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.mint.withValues(alpha: 0.35)),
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
          _summaryItem('العجل', '${_fmtAr(calc.wheelsFabricMeters)} م', _cream),
        ],
      ),
    );
  }

  Widget _freshAdvanced() {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: () =>
                _quickFreshSetState(() => _showExceptions = !_showExceptions),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(
                    _showExceptions
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 17,
                    color: _muted,
                  ),
                  Text(
                    'خيارات إضافية',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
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
                        color: AppPalette.violet.withValues(alpha: 0.15),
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
            const SizedBox(height: 2),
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
          ],
        ],
      ),
    );
  }
}
