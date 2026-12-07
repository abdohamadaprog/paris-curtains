part of 'paris_client_measurements_page.dart';

// ============================================================================
// محرر المقاس العادي — تصميم جديد بالكامل
//
// ليه نسخة منفصلة؟
//  • عشان البلكونة تفضل على تصميمها وشكل الرسمة والضلوع زي ما هي.
//  • pagination/الحسابات/الحفظ التلقائي كلها مستعارة من _ItemEditorPageState،
//    يعني مفيش أي تغيير في المنطق أو Firebase أو التخزين.
//
// الفكرة: شاشة أسهل — رقم كبير واضح لبعد واحد فقط، زر +/- جنبه، ولوحة أرقام تحتها،
// والنتيجة بتتحدّث فوق. التفصيل بقى ضغطة واحدة من شريط الوضع.
// ============================================================================

extension _FreshNormalEditor on _ItemEditorPageState {
  Widget _freshBuild() {
    if (_count == 0 || _i >= _count) return const Scaffold(body: SizedBox());

    return Directionality(
      textDirection: TextDirection.rtl,
      child: PopScope(
        canPop: true,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) _normalizeAll();
        },
        child: Scaffold(
          backgroundColor: _bg,
          resizeToAvoidBottomInset: true,
          body: SafeArea(
            child: Column(
              children: [
                _freshTopBar(),
                _freshNavStrip(),
                _freshModeBar(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    switchInCurve: Curves.easeOut,
                    child: KeyedSubtree(
                      key: ValueKey('fresh-editor-$_id-$_mode'),
                      child: _mode == 0
                          ? _freshMeasureView()
                          : _optionsLayout(),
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

  // ------------------------------------------------------------- الشريط العلوي

  Widget _freshTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
      child: Row(
        children: [
          _freshCircle(
            icon: Icons.close_rounded,
            tooltip: 'إغلاق',
            onTap: _close,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: _line),
              ),
              child: Row(
                children: [
                  Icon(Icons.edit_rounded, size: 16, color: _gold),
                  const SizedBox(width: 7),
                  Expanded(
                    child: TextField(
                      key: ValueKey('fresh-name-$_id'),
                      controller: _m.name,
                      onChanged: (_) => _changed(),
                      textInputAction: TextInputAction.done,
                      style: TextStyle(
                        color: _gold,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: 'اسم الغرفة',
                        hintStyle: TextStyle(color: _muted),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _gold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _gold.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      _toArabic(_i + 1),
                      style: TextStyle(
                        color: _gold,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 3),
          _freshCircle(
            icon: Icons.add_rounded,
            tooltip: 'مقاس جديد',
            onTap: _addNew,
          ),
          PopupMenuButton<String>(
            tooltip: 'خيارات',
            icon: Icon(Icons.more_vert_rounded, color: _text),
            color: _panel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: _menu,
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'dup', child: Text('تكرار')),
              const PopupMenuItem(value: 'tpl', child: Text('حفظ كقالب')),
              PopupMenuItem(
                value: 'del',
                child: Text(
                  'حذف',
                  style: TextStyle(color: AppPalette.redStrong),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _freshCircle({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: _panel,
        shape: CircleBorder(side: BorderSide(color: _line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, color: _text, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _freshNavStrip() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 5),
      child: Row(
        children: [
          _freshArrow(
            icon: Icons.chevron_right_rounded,
            tooltip: 'السابق',
            enabled: _i > 0,
            onTap: () => _goItem(-1),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 32,
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: _line),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('مقاس', style: TextStyle(color: _muted, fontSize: 11.5)),
                  const SizedBox(width: 5),
                  Text(
                    _toArabic(_i + 1),
                    style: TextStyle(
                      color: _gold,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    ' / ${_toArabic(_count)}',
                    style: TextStyle(
                      color: _textSoft,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          _freshArrow(
            icon: Icons.chevron_left_rounded,
            tooltip: 'التالي',
            enabled: _i < _count - 1,
            onTap: () => _goItem(1),
          ),
        ],
      ),
    );
  }

  Widget _freshArrow({
    required IconData icon,
    required String tooltip,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: 34,
          height: 30,
          child: Icon(
            icon,
            size: 21,
            color: enabled ? _gold : _muted.withValues(alpha: 0.3),
          ),
        ),
      ),
    );
  }

  Widget _freshModeBar() {
    Widget tab(int m, String label, IconData icon) {
      final on = _mode == m;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () {
            _normalizeAll();
            _freshSetState(() => _mode = m);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: on ? _gold : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 15, color: on ? _bg : _muted),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    color: on ? _bg : _muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _line),
        ),
        child: Row(
          children: [
            tab(0, 'المقاسات', Icons.straighten_rounded),
            tab(1, 'التفصيل', Icons.tune_rounded),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------ شاشة المقاسات

  Widget _freshMeasureView() {
    return Column(
      children: [
        Flexible(
          flex: 3,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _freshHeroCard(),
                const SizedBox(height: 8),
                _resultStrip(),
                const SizedBox(height: 8),
                _freshDetailsShortcut(),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Flexible(flex: 2, child: _freshKeypad()),
      ],
    );
  }

  String _freshShownNumber(String raw) {
    final t = raw.trim().isEmpty ? '0' : raw;
    return _toArabic(t).replaceAll('.', '٫');
  }

  Widget _freshHeroCard() {
    final field = _fields()[_fi];
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _gold.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(color: _gold.withValues(alpha: 0.08), blurRadius: 14),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.straighten_rounded, size: 16, color: _gold),
              const SizedBox(width: 6),
              Text(
                'البعد الحالي',
                style: TextStyle(
                  color: _muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: _gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  field.label,
                  style: TextStyle(
                    color: _gold,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _holdBtn(Icons.remove_rounded, -1),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    children: [
                      Text(
                        _freshShownNumber(field.c.text),
                        style: TextStyle(
                          color: _gold,
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'متر',
                        style: TextStyle(color: _muted, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _holdBtn(Icons.add_rounded, 1),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              for (var k = 0; k < _fields().length; k++) ...[
                if (k > 0) const SizedBox(width: 7),
                Expanded(child: _freshFieldChip(_fields()[k], k)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _freshFieldChip(_EditField f, int k) {
    final on = k == _fi;
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: () => _select(k),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: on ? _gold.withValues(alpha: 0.14) : _bg,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: on ? _gold : _line),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              f.label,
              style: TextStyle(
                color: on ? _gold : _muted,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${_arNum(f.c.text)} م',
              style: TextStyle(
                color: on ? _text : _textSoft,
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _freshDetailsShortcut() {
    return InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: () {
        _normalizeAll();
        _freshSetState(() => _mode = 1);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _line),
        ),
        child: Row(
          children: [
            Icon(Icons.tune_rounded, size: 16, color: _gold),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _quickSummary,
                style: TextStyle(
                  color: _textSoft,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              'تفصيل',
              style: TextStyle(
                color: _gold,
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            Icon(Icons.chevron_left_rounded, size: 17, color: _gold),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------- لوحة الأرقام

  Widget _freshKeypad() {
    return LayoutBuilder(
      builder: (context, cons) {
        final h = ((cons.maxHeight - 74) / 4).clamp(24.0, 52.0).toDouble();
        Widget row(List<String> keys) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              for (var j = 0; j < keys.length; j++) ...[
                if (j > 0) const SizedBox(width: 6),
                Expanded(child: _freshDigit(keys[j], h)),
              ],
            ],
          ),
        );

        final fields = _fields();
        final isLastField = _fi >= fields.length - 1;
        final label = !isLastField
            ? 'التالي'
            : (_i < _count - 1 ? 'المقاس\nالتالي' : 'تم');

        return Padding(
          padding: const EdgeInsets.fromLTRB(10, 3, 10, 8),
          child: Column(
            children: [
              _freshStepRow(),
              const SizedBox(height: 6),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        children: [
                          row(['1', '2', '3']),
                          row(['4', '5', '6']),
                          row(['7', '8', '9']),
                          Row(
                            children: [
                              Expanded(child: _freshDigit('.', h)),
                              const SizedBox(width: 6),
                              Expanded(child: _freshDigit('0', h)),
                              const SizedBox(width: 6),
                              Expanded(child: _freshClear(h)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 1,
                      child: Column(
                        children: [
                          SizedBox(
                            height: h,
                            width: double.infinity,
                            child: _padKey(
                              onTap: () => _key('back'),
                              onLongPress: () {
                                _fresh = true;
                                _key('back');
                              },
                              child: Icon(
                                Icons.backspace_outlined,
                                color: AppPalette.redStrong,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Expanded(
                            child: _padKey(
                              accent: true,
                              onTap: _next,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    isLastField && _i >= _count - 1
                                        ? Icons.check_rounded
                                        : Icons.arrow_back_rounded,
                                    color: _bg,
                                    size: 22,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    label,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: _bg,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _freshStepRow() {
    return Row(
      children: [
        Text(
          'خطوة',
          style: TextStyle(
            color: _muted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 6),
        for (var s = 0; s < _ItemEditorPageState._steps.length; s++) ...[
          if (s > 0) const SizedBox(width: 5),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () {
                _lastEditorStep = _ItemEditorPageState._steps[s];
                _freshSetState(() => _step = _ItemEditorPageState._steps[s]);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(vertical: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _step == _ItemEditorPageState._steps[s]
                      ? _gold
                      : _panel,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: _step == _ItemEditorPageState._steps[s]
                        ? _gold
                        : _line,
                  ),
                ),
                child: Text(
                  _arNum(_ItemEditorPageState._steps[s].toStringAsFixed(2)),
                  style: TextStyle(
                    color: _step == _ItemEditorPageState._steps[s]
                        ? _bg
                        : _textSoft,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _freshDigit(String k, double h) {
    final shown = k == '.' ? '٫' : _toArabic(k);
    return SizedBox(
      height: h,
      child: _padKey(
        onTap: () => _key(k),
        child: FittedBox(
          child: Text(
            shown,
            style: TextStyle(
              color: _text,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _freshClear(double h) {
    return SizedBox(
      height: h,
      child: _padKey(
        onTap: _clearField,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.close_rounded, size: 15, color: AppPalette.redStrong),
            Text(
              'مسح',
              style: TextStyle(
                color: _textSoft,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
