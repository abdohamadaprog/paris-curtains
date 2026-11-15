part of 'paris_client_measurements_page.dart';

// ============================================================================
// التعديل السريع للبلكونة
//
// نفس فكرة تعديل المقاس: شيت واحد سريع فيه كل حاجة (الاسم، عدد الأضلاع،
// مقاس كل ضلع، الارتفاع، الأفيز) + المخطط الحي + ملخص الأقمشة، وكل تغيير
// بيتحفظ لوحده على طول. المحرر الكامل فاضل كأداة دقيقة من أيقونة القلم.
// ============================================================================

extension _BalconyQuickEdit on _ParisClientMeasurementsPageState {
  Future<void> _openBalconyQuickEdit(_Balcony item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => _BalconyQuickEditSheet(
        item: item,
        onChanged: () {
          _rebuild(() {});
          _triggerAutoSave();
        },
        sketchBuilder: (side) =>
            _buildLiveBalconySketch(item, selectedSide: side, height: 92),
      ),
    );
  }
}

class _BalconyQuickEditSheet extends StatefulWidget {
  const _BalconyQuickEditSheet({
    required this.item,
    required this.onChanged,
    required this.sketchBuilder,
  });

  final _Balcony item;
  final VoidCallback onChanged;
  final Widget Function(int selectedSide) sketchBuilder;

  @override
  State<_BalconyQuickEditSheet> createState() => _BalconyQuickEditSheetState();
}

class _BalconyQuickEditSheetState extends State<_BalconyQuickEditSheet> {
  _Balcony get item => widget.item;

  late final TextEditingController _avezCtrl;
  int _activeSide = 1;

  @override
  void initState() {
    super.initState();
    _avezCtrl = TextEditingController(
      text: item.customAvez == null ? '' : item.customAvez.toString(),
    );
    _activeSide = item.sidesCount.clamp(1, 4).toInt();
  }

  @override
  void dispose() {
    _avezCtrl.dispose();
    super.dispose();
  }

  void _changed() {
    item.syncPartsFromSides();
    setState(() {});
    widget.onChanged();
  }

  void _setSides(int n) {
    item.sidesCount = n;
    final ctrls = [item.side1, item.side2, item.side3, item.side4];
    for (var k = 0; k < n; k++) {
      if (ctrls[k].text.trim().isEmpty) ctrls[k].text = '0.00';
    }
    _activeSide = n;
    _changed();
  }

  void _bump(TextEditingController c, double delta) {
    final v = (_Measurement.toDouble(c.text) + delta)
        .clamp(0.0, 30.0)
        .toDouble();
    c.text = v.toStringAsFixed(2);
    _changed();
  }

  void _applyAvez(String raw) {
    final v = _Measurement.toDouble(raw);
    item.customAvez = raw.trim().isEmpty || v <= 0 ? null : v.round();
    setState(() {});
    widget.onChanged();
  }

  void _resetAvez() {
    _avezCtrl.clear();
    item.customAvez = null;
    setState(() {});
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final b = item;
    final sides = b.sidesCount.clamp(1, 4).toInt();
    final labels = [
      'الواجهة',
      sides == 2 ? 'الجانب' : 'اليمين',
      'الشمال',
      'الخلفي',
    ];
    final ctrls = [b.side1, b.side2, b.side3, b.side4];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        margin: EdgeInsets.only(top: MediaQuery.of(context).size.height * 0.08),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: _line)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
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
                // ------------------------------------------------------ العنوان
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: Column(
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          decoration: BoxDecoration(
                            color: _line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppPalette.cyan.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.balcony_rounded,
                              color: AppPalette.cyan,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'تعديل البلكونة',
                                  style: TextStyle(
                                    color: AppPalette.text,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  'لمسة على أي ضلع عشان يتلوّن في المخطط.',
                                  style: TextStyle(
                                    color: _muted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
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
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ------------------------------------------- المخطط الحي
                        widget.sketchBuilder(_activeSide),
                        const SizedBox(height: 12),

                        // ------------------------------------------------- الاسم
                        _label('اسم البلكونة'),
                        const SizedBox(height: 5),
                        TextField(
                          controller: b.name,
                          onChanged: (_) => widget.onChanged(),
                          textInputAction: TextInputAction.done,
                          style: TextStyle(
                            color: AppPalette.cyan,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                          decoration: _fieldDecoration(
                            hint: 'مثال: بلكونة الصالة',
                          ),
                        ),
                        const SizedBox(height: 12),

                        // -------------------------------------------- عدد الأضلاع
                        _label('عدد الأضلاع'),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            for (var n = 1; n <= 4; n++)
                              Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: _chip(
                                  label: '${_toArabic(n)} ضلع',
                                  on: sides == n,
                                  onTap: () => _setSides(n),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // ------------------------------------------------ المقاسات
                        for (var k = 0; k < sides; k++) ...[
                          _sideRow(
                            label: labels[k],
                            ctrl: ctrls[k],
                            active: _activeSide == k + 1,
                            onTap: () => setState(() => _activeSide = k + 1),
                          ),
                          const SizedBox(height: 6),
                        ],

                        // ----------------------------------------------- الارتفاع
                        _sideRow(
                          label: 'الارتفاع',
                          ctrl: b.height,
                          active: false,
                          onTap: () => setState(() => _activeSide = 0),
                        ),
                        const SizedBox(height: 12),

                        // -------------------------------------------------- الأفيز
                        Row(
                          children: [
                            _label('الأفيز'),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppPalette.amber.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppPalette.amber.withValues(
                                    alpha: 0.26,
                                  ),
                                ),
                              ),
                              child: Text(
                                'تلقائي ${_toArabic(b.calculatedAvez)}',
                                style: TextStyle(
                                  color: AppPalette.amber,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (b.customAvez != null)
                              TextButton(
                                onPressed: _resetAvez,
                                style: TextButton.styleFrom(
                                  foregroundColor: _muted,
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  minimumSize: const Size(0, 28),
                                ),
                                child: const Text(
                                  'رجوع للتلقائي',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        TextField(
                          controller: _avezCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: _applyAvez,
                          textInputAction: TextInputAction.done,
                          style: TextStyle(
                            color: AppPalette.text,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: _fieldDecoration(
                            hint: 'فاضي = الحساب التلقائي',
                          ),
                        ),
                        const SizedBox(height: 12),

                        // --------------------------------------------- الملخص
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppPalette.insetAlt,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _line),
                          ),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: [
                              _summaryItem(
                                'عرض',
                                '${_fmtAr(b.totalWidth)} م',
                                AppPalette.cyan,
                              ),
                              _summaryItem(
                                'قماش',
                                '${_fmtAr(b.fabricMeters)} م',
                                AppPalette.mint,
                              ),
                              _summaryItem(
                                'كبس',
                                '${_fmtAr(b.tapeMeters)} م',
                                AppPalette.amber,
                              ),
                              _summaryItem(
                                'حلقات',
                                _toArabic(b.ringsCount),
                                AppPalette.amberSoft,
                              ),
                              _summaryItem(
                                'أفيز',
                                _toArabic(b.avezCount),
                                AppPalette.cream,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 50,
                          child: FilledButton.icon(
                            onPressed: () => Navigator.of(context).pop(),
                            style: FilledButton.styleFrom(
                              backgroundColor: _gold,
                              foregroundColor: _bg,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            icon: const Icon(Icons.check_rounded, size: 20),
                            label: const Text(
                              'تم',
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
          ),
        ),
      ),
    );
  }

  /// صف ضلع: اسم + خانة رقم + زرارين +/- والضلع النشط بياخد لون مميز.
  Widget _sideRow({
    required String label,
    required TextEditingController ctrl,
    required bool active,
    required VoidCallback onTap,
  }) {
    final accent = active ? AppPalette.cyan : _line;
    return Row(
      children: [
        SizedBox(
          width: 56,
          child: Text(
            label,
            style: TextStyle(
              color: active ? AppPalette.cyan : _muted,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Expanded(
          child: TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onTap: onTap,
            onChanged: (_) => _changed(),
            textAlign: TextAlign.center,
            textInputAction: TextInputAction.next,
            style: TextStyle(
              color: AppPalette.text,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: AppPalette.insetAlt,
              hintText: '٠٫٠٠',
              hintStyle: TextStyle(
                color: _muted.withValues(alpha: 0.6),
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: accent),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: active
                      ? AppPalette.cyan.withValues(alpha: 0.55)
                      : _line,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: AppPalette.cyan.withValues(alpha: 0.8),
                ),
              ),
              suffixText: 'م',
              suffixStyle: TextStyle(
                color: _muted,
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        _stepBtn(Icons.remove_rounded, () => _bump(ctrl, -0.05)),
        _stepBtn(Icons.add_rounded, () => _bump(ctrl, 0.05)),
      ],
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        width: 30,
        height: 34,
        margin: const EdgeInsets.only(right: 4),
        decoration: BoxDecoration(
          color: AppPalette.insetAlt,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: _line),
        ),
        child: Icon(icon, size: 17, color: _gold),
      ),
    );
  }

  InputDecoration _fieldDecoration({required String hint}) {
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: AppPalette.insetAlt,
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
    style: TextStyle(
      color: _muted,
      fontSize: 11,
      fontWeight: FontWeight.w700,
    ),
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
          color: on ? _gold : AppPalette.insetAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: on ? _gold : _line),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: on ? _bg : AppPalette.text,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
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
