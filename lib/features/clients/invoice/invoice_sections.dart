part of 'invoice_page.dart';

// تبويبات الشقة والبلكونة وبنود الفاتورة (الكروت والصفوف)

/// عرض ثابت لكل عمود في جدول البنود — بيتحسب مرة لكل كارت، فكل الصفوف
/// بتتظبط بنفس المقاس (سيمترية) من غير تغيير أي رقم أو عملية حسابية.
double _invoiceColumnWidth(String text, {double min = 46, double max = 70}) =>
    (text.length * 7.2 + 16).clamp(min, max).toDouble();

extension _InvoiceSectionsUi on _InvoicePageState {
  /// هيكل التبويب: عمود واحد على الموبايل، وعمودان متوازنان على التابلت.
  /// كل الحسابات والاستبعادات بتتحسب من نفس الدوال القديمة — التغيير شكلي بس.
  Widget _buildInvoiceTabBody({
    required List<InvoiceLine> accessoryLines,
    required List<InvoiceLine> fabricLines,
    required Set<String> excluded,
    required bool isBalcony,
    required String label,
  }) {
    final acc = _sumIncluded(accessoryLines, excluded);
    final fab = _sumIncluded(fabricLines, excluded);

    Widget accessories() => _buildSectionCard(
      title: 'الإكسسوارات والمصنعية',
      icon: Icons.hardware_rounded,
      lines: accessoryLines,
      totalLabel: 'إجمالي الإكسسوارات',
      totalVal: acc,
      isBalcony: isBalcony,
      isFabric: false,
      showAdd: true,
      dateLabel: _installDateText,
    );

    Widget fabric() => _buildSectionCard(
      title: 'القماش',
      icon: Icons.texture_rounded,
      lines: fabricLines,
      totalLabel: 'إجمالي القماش',
      totalVal: fab,
      isBalcony: isBalcony,
      isFabric: true,
    );

    Widget total() => _buildTabTotalCard(
      label: label,
      accessories: acc,
      fabric: fab,
      hasAccessories: _anyIncluded(accessoryLines, excluded),
      hasFabric: _anyIncluded(fabricLines, excluded),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        return _invoiceFramed(
          ListView(
            padding: EdgeInsets.fromLTRB(
              wide ? 20 : 14,
              wide ? 16 : 12,
              wide ? 20 : 14,
              24,
            ),
            children: [
              // البانر بقى جوّه السكرول — بيمشي مع البنود من غير انكماش.
              _buildClientBanner(),
              const SizedBox(height: 8),
              _invoiceBrandLine(isBalcony ? 'تفاصيل البلكونة' : 'تفاصيل الشقة'),
              SizedBox(height: wide ? 12 : 8),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: accessories()),
                    const SizedBox(width: 16),
                    Expanded(child: fabric()),
                  ],
                )
              else
                accessories(),
              if (!wide) const SizedBox(height: 14),
              if (!wide) fabric(),
              const SizedBox(height: 14),
              total(),
              // تنبيه الأسعار المتجمّدة في آخر الصفحة — ما يزاحم البنود.
              const SizedBox(height: 10),
              _buildFrozenPricesNote(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildApartmentTab() {
    if (!_hasApt) {
      return _buildEmptyState(
        icon: Icons.curtains_rounded,
        title: 'مفيش مقاسات للشقة',
        sub: 'ضيف مقاسات الشبابيك من صفحة المقاسات الأول',
      );
    }
    final invoice = _getApartmentInvoice();
    return _buildInvoiceTabBody(
      accessoryLines: invoice.accessoryLines,
      fabricLines: invoice.fabricLines,
      excluded: _aptExcluded,
      isBalcony: false,
      label: 'إجمالي الشقة',
    );
  }

  // ============================ تبويب البلكونة ============================

  Widget _buildBalconyTab() {
    if (!_hasBalc) {
      return _buildEmptyState(
        icon: Icons.balcony_rounded,
        title: 'مفيش مقاسات للبلكونة',
        sub: 'ضيف أضلاع البلكونة من صفحة المقاسات الأول',
      );
    }
    final invoice = _getBalconyInvoice();
    return _buildInvoiceTabBody(
      accessoryLines: invoice.accessoryLines,
      fabricLines: invoice.fabricLines,
      excluded: _balcExcluded,
      isBalcony: true,
      label: 'إجمالي البلكونة',
    );
  }

  /// اسم القماش في البلكونة: اضغط عليه تختار النوع من قايمة صغيرة
  Widget _buildFabricPicker(InvoiceLine line) {
    return PopupMenuButton<String>(
      tooltip: 'غيّر نوع القماش',
      color: _kPanel,
      onSelected: (key) {
        _rebuild(() => _balconyFabricKey = key);
        _scheduleAutoSave();
      },
      itemBuilder: (_) => [
        for (final e in kBalconyFabrics.entries)
          PopupMenuItem<String>(
            value: e.key,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  e.key == _balconyFabricKey
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked,
                  size: 18,
                  color: e.key == _balconyFabricKey ? _kGold : _kMuted,
                ),
                const SizedBox(width: 8),
                Text(
                  e.value,
                  style: TextStyle(
                    color: e.key == _balconyFabricKey ? _kGold : _kText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  '${_money(_customPrices[e.key] ?? defaultPrices()[e.key] ?? 0)} ج/م',
                  style: TextStyle(color: _kMuted, fontSize: 12),
                ),
              ],
            ),
          ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              line.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _kText,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
          Icon(Icons.arrow_drop_down_rounded, color: _kGold, size: 22),
        ],
      ),
    );
  }

  // ============================ تعديل البنود ============================

  double _sumIncluded(List<InvoiceLine> lines, Set<String> excluded) {
    return roundMoney(
      lines
          .where((l) => !excluded.contains(l.key))
          .fold(0.0, (acc, l) => acc + l.total),
    );
  }

  bool _anyIncluded(List<InvoiceLine> lines, Set<String> excluded) =>
      lines.any((l) => !excluded.contains(l.key));

  void _toggleLine(String key, {required bool isBalcony}) {
    final set = isBalcony ? _balcExcluded : _aptExcluded;
    _rebuild(() {
      if (!set.remove(key)) set.add(key);
    });
    _scheduleAutoSave();
  }

  /// لو في أي بند داخل → استبعد الكل، ولو مفيش → ضمّن الكل
  void _toggleSection(List<InvoiceLine> lines, {required bool isBalcony}) {
    final set = isBalcony ? _balcExcluded : _aptExcluded;
    final anyIn = lines.any((l) => !set.contains(l.key));
    _rebuild(() {
      for (final l in lines) {
        if (anyIn) {
          set.add(l.key);
        } else {
          set.remove(l.key);
        }
      }
    });
    _scheduleAutoSave();
  }

  void _editQty(
    String key,
    double current, {
    required bool isBalcony,
    required bool isFabric,
  }) {
    _openQuickEdit(
      title: isFabric ? 'تعديل أمتار القماش' : 'تعديل الكمية',
      current: current,
      unit: isFabric ? 'متر' : '',
      onSave: (v) {
        _rebuild(() {
          (isBalcony ? _balcQtyOverride : _aptQtyOverride)[key] = v;
        });
        _scheduleAutoSave();
      },
    );
  }

  void _editPrice(
    String key,
    double current, {
    required bool isBalcony,
    required bool isFabric,
  }) {
    _openQuickEdit(
      title: isFabric ? 'تعديل سعر المتر' : 'تعديل سعر الوحدة',
      current: current,
      unit: 'ج.م',
      onSave: (v) {
        _rebuild(() {
          (isBalcony ? _balcPriceOverride : _aptPriceOverride)[key] = v;
        });
        _scheduleAutoSave();
      },
    );
  }

  void _removeCustomLine(String key, {required bool isBalcony}) {
    _rebuild(() {
      if (isBalcony) {
        _balcCustomLines.removeWhere((l) => l.key == key);
        _balcExcluded.remove(key);
        _balcQtyOverride.remove(key);
        _balcPriceOverride.remove(key);
      } else {
        _aptCustomLines.removeWhere((l) => l.key == key);
        _aptExcluded.remove(key);
        _aptQtyOverride.remove(key);
        _aptPriceOverride.remove(key);
      }
    });
    _scheduleAutoSave();
  }

  // ============================ كارت القسم والجدول ============================

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<InvoiceLine> lines,
    required String totalLabel,
    required double totalVal,
    required bool isBalcony,
    required bool isFabric,
    bool showAdd = false,
    String? dateLabel,
  }) {
    final wide = _invoiceWide(context);
    final excluded = isBalcony ? _balcExcluded : _aptExcluded;
    final includedCount = lines.where((l) => !excluded.contains(l.key)).length;
    final visible = _hideExcluded
        ? lines.where((l) => !excluded.contains(l.key)).toList()
        : lines;

    if (visible.isEmpty && !showAdd) return const SizedBox.shrink();

    // مقاسات الأعمدة بتتعمل مرة واحدة للكارت كله → صفوف متناظرة فعلًا.
    // الأعمدة أضيق شوية عشان البند يفضل سطر واحد ويدخل بنود أكتر في الصورة.
    double qtyWidth = 32;
    double priceWidth = 32;
    double totalWidth = 44;
    for (final l in visible) {
      final unit = _shortUnit(l.unit);
      final qty = unit.isEmpty ? _fmtQty(l.qty) : '${_fmtQty(l.qty)} $unit';
      final qw = _invoiceColumnWidth(qty, min: 32, max: 42);
      final pw = _invoiceColumnWidth(_money(l.unitPrice), min: 32, max: 42);
      final tw = _invoiceColumnWidth('${_money(l.total)} ج', min: 44, max: 54);
      if (qw > qtyWidth) qtyWidth = qw;
      if (pw > priceWidth) priceWidth = pw;
      if (tw > totalWidth) totalWidth = tw;
    }
    // أيقونة "تحديد الكل": كله داخل / بعضه / ولا حاجة
    final allIn = lines.isNotEmpty && includedCount == lines.length;
    final noneIn = includedCount == 0;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: AppPalette.isDark
              ? const [_kLuxSurface2, _kLuxSurface, _kLuxBg2]
              : const [Color(0xFFFDFAF2), Color(0xFFF7F0E1), Color(0xFFF1E7D4)],
          stops: const [0.0, 0.55, 1.0],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kGold.withValues(alpha: 0.42)),
        boxShadow: [
          BoxShadow(
            color: _kGold.withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _invoiceGoldRule(height: 1.5),
          // عنوان القسم
          Padding(
            padding: EdgeInsets.fromLTRB(
              wide ? 16 : 12,
              wide ? 13 : 10,
              wide ? 10 : 6,
              wide ? 13 : 10,
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        _kGold.withValues(alpha: 0.22),
                        _kGold.withValues(alpha: 0.06),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: _kGold.withValues(alpha: 0.45)),
                    boxShadow: [
                      BoxShadow(
                        color: _kGold.withValues(alpha: 0.12),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: _kGold, size: 17),
                ),
                const SizedBox(width: 8),
                // العنوان والمعاد في نفس السطر — رأس الكارت كله سطر واحد.
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      title,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        color: _kGold,
                        fontWeight: FontWeight.w900,
                        fontSize: wide ? 16 : 14,
                      ),
                    ),
                  ),
                ),
                if (dateLabel != null) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      color: _kGold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: _kGold.withValues(alpha: 0.42)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.event_rounded, size: 10, color: _kGold),
                        const SizedBox(width: 3),
                        Text(
                          dateLabel,
                          style: TextStyle(
                            color: _kGold,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                if (lines.isNotEmpty)
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _toggleSection(lines, isBalcony: isBalcony),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 5,
                      ),
                      child: Icon(
                        allIn
                            ? Icons.check_circle_rounded
                            : noneIn
                            ? Icons.radio_button_unchecked
                            : Icons.remove_circle_outline_rounded,
                        size: 19,
                        color: noneIn ? _kMuted : _kGold,
                      ),
                    ),
                  ),
                // حرية ترتيب البنود — الترتيب بيتحفظ مع الفاتورة
                if (lines.length > 1)
                  IconButton(
                    tooltip: 'ترتيب البنود',
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 30,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () => _openLineOrder(
                      title: isFabric ? 'القماش' : 'الإكسسوارات',
                      lines: lines,
                      excluded: excluded,
                      isBalcony: isBalcony,
                      isFabric: isFabric,
                    ),
                    icon: Icon(
                      Icons.swap_vert_rounded,
                      size: 20,
                      color: _kGold.withValues(alpha: 0.85),
                    ),
                  ),
              ],
            ),
          ),
          Divider(color: _kLine, height: 1),

          if (visible.isNotEmpty) ...[
            _buildLineHeader(
              qtyWidth: qtyWidth,
              priceWidth: priceWidth,
              totalWidth: totalWidth,
            ),
            Divider(color: _kLine, height: 1, indent: 14, endIndent: 14),
          ],

          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0)
              Divider(color: _kLine, height: 1, indent: 14, endIndent: 14),
            _buildLineRow(
              visible[i],
              included: !excluded.contains(visible[i].key),
              onToggle: () => _toggleLine(visible[i].key, isBalcony: isBalcony),
              onQty: () => _editQty(
                visible[i].key,
                visible[i].qty,
                isBalcony: isBalcony,
                isFabric: isFabric,
              ),
              onPrice: () => _editPrice(
                visible[i].key,
                visible[i].unitPrice,
                isBalcony: isBalcony,
                isFabric: isFabric,
              ),
              // زرار الحذف للزيادات اللي المستخدم ضافها بس — الكوبشة/التركيب
              // بنود محسوبة، ولهم دايرة الاستبعاد بدل الحذف.
              onDelete:
                  (isBalcony ? _balcCustomLines : _aptCustomLines).any(
                    (l) => l.key == visible[i].key,
                  )
                  ? () =>
                        _removeCustomLine(visible[i].key, isBalcony: isBalcony)
                  : null,
              nameWidget: (isBalcony && isFabric)
                  ? _buildFabricPicker(visible[i])
                  : null,
              qtyWidth: qtyWidth,
              priceWidth: priceWidth,
              totalWidth: totalWidth,
            ),
          ],

          if (showAdd) ...[
            if (visible.isNotEmpty) Divider(color: _kLine, height: 1),
            InkWell(
              onTap: () => _openAddCustomLineDialog(isBalcony: isBalcony),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_circle_outline_rounded,
                      size: 18,
                      color: _kGold,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'إضافة بند',
                      style: TextStyle(
                        color: _kGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // إجمالي القسم (المحدد فقط)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: AppPalette.isDark
                    ? const [_kLuxBg2, _kLuxBg]
                    : const [Color(0xFFF7F0E1), Color(0xFFF1E7D4)],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(17)),
              border: Border(
                top: BorderSide(color: _kGold.withValues(alpha: 0.22)),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.summarize_rounded,
                  size: 15,
                  color: noneIn ? _kMuted : _kGold,
                ),
                const SizedBox(width: 6),
                Text(
                  totalLabel,
                  style: TextStyle(
                    color: _kMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  '${_money(totalVal)} ج.م',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    color: noneIn ? _kMuted : _kGold,
                    fontSize: wide ? 18 : 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _shortUnit(String unit) => unit == 'متر' ? 'م' : unit;

  /// رأس الجدول: نفس مقاسات أعمدة الصفوف، عشان البنود تبان سيمترية.
  Widget _buildLineHeader({
    required double qtyWidth,
    required double priceWidth,
    required double totalWidth,
  }) {
    Widget head(String text, double width, {bool end = false}) => SizedBox(
      width: width,
      child: Text(
        text,
        textAlign: end ? TextAlign.end : TextAlign.center,
        style: TextStyle(
          fontFamily: 'Cairo',
          color: _kGold.withValues(alpha: 0.68),
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const SizedBox(width: 34),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'البند',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        color: _kGold.withValues(alpha: 0.68),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  head('كمية', qtyWidth),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Text(
                      '×',
                      style: TextStyle(color: _kMuted, fontSize: 10),
                    ),
                  ),
                  head('سعر', priceWidth),
                  const SizedBox(width: 4),
                  head('الإجمالي', totalWidth, end: true),
                ],
              ),
            ),
          ),
          // مساحة الحذف محجوزة في كل الصفوف والرأس — عشان الأعمدة ما تزاحش
          // لما بنود الزيادات (اللي ليها زرار حذف) تظهر وسط البنود.
          const SizedBox(width: 28),
        ],
      ),
    );
  }

  /// اسم البند دايمًا سطر واحد — ملاحظة الاستثناء تفضل في الـ tooltip،
  /// فالصفوف كلها بنفس الارتفاع والجدول يبقى سيمتري ويدخل بنود أكتر.
  Widget _buildLineName(InvoiceLine line) {
    // FittedBox يخلي النص كله باين جوه المساحة المتاحة (يتصغّر بدل ما يتقصّع).
    final label = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        line.label,
        maxLines: 1,
        style: TextStyle(
          fontFamily: 'Cairo',
          color: _kText,
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
        ),
      ),
    );
    final note = line.note;
    if (note == null || note.isEmpty) return label;
    return Tooltip(message: note, child: label);
  }

  /// سطر واحد للبند:  ✓ الاسم  |  الكمية × السعر  |  الإجمالي
  /// الدايرة على اليمين = داخل في الحساب ولا لأ. اضغط الكمية أو السعر للتعديل.
  Widget _buildLineRow(
    InvoiceLine line, {
    required bool included,
    required VoidCallback onToggle,
    required VoidCallback onQty,
    required VoidCallback onPrice,
    VoidCallback? onDelete,
    Widget? nameWidget,
    required double qtyWidth,
    required double priceWidth,
    required double totalWidth,
  }) {
    // مربع نيون ذهبي للأرقام من غير ظلال (الظلال في كل صف كانت بتعمل لاج).
    Widget chip(String text, VoidCallback onTap, double width) => SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(7),
        onTap: onTap,
        child: Container(
          height: 26,
          padding: const EdgeInsets.symmetric(horizontal: 3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _kGold.withValues(alpha: AppPalette.isDark ? 0.11 : 0.08),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: _kGold.withValues(alpha: 0.75)),
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Cairo',
              color: _kText,
              fontWeight: FontWeight.w800,
              fontSize: 11.5,
            ),
          ),
        ),
      ),
    );

    final unit = _shortUnit(line.unit);
    final qtyText = unit.isEmpty
        ? _fmtQty(line.qty)
        : '${_fmtQty(line.qty)} $unit';

    return Row(
      children: [
        // دايرة التحديد (داخل في الإجمالي ولا لأ)
        InkWell(
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
            child: Icon(
              included
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked,
              size: 18,
              color: included ? _kGold : _kMuted,
            ),
          ),
        ),
        Expanded(
          child: Opacity(
            opacity: included ? 1 : 0.4,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: Row(
                children: [
                  Expanded(child: nameWidget ?? _buildLineName(line)),
                  const SizedBox(width: 4),
                  chip(qtyText, onQty, qtyWidth),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 3),
                    child: Text(
                      '×',
                      style: TextStyle(color: _kMuted, fontSize: 11),
                    ),
                  ),
                  chip(_money(line.unitPrice), onPrice, priceWidth),
                  const SizedBox(width: 4),
                  // إجمالي البند = أهم رقم، فبقى مربع ذهبي نيون أوضح من الباقي.
                  SizedBox(
                    width: totalWidth,
                    child: Container(
                      height: 26,
                      alignment: AlignmentDirectional.centerEnd,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _kGold.withValues(alpha: 0.24),
                            _kGold.withValues(alpha: 0.08),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: _kGold.withValues(alpha: 0.9),
                          width: 1.2,
                        ),
                      ),
                      child: Text(
                        '${_money(line.total)} ج',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          color: _kGold,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          decoration: included
                              ? null
                              : TextDecoration.lineThrough,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // خانة الحذف محجوزة لكل الصفوف (فاضية في البنود التلقائية) فالجدول
        // يفضل سيمتري حتى لو فيه كوبشة/زيادات بزرار حذف.
        SizedBox(
          width: 28,
          child: onDelete != null
              ? IconButton(
                  tooltip: 'حذف البند',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 34,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: _kRed,
                    size: 19,
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  /// ملخص التبويب (آخر القائمة): بيعرض الأقسام اللي فيها بنود محددة بس
  Widget _buildTabTotalCard({
    required String label,
    required double accessories,
    required double fabric,
    required bool hasAccessories,
    required bool hasFabric,
  }) {
    final wide = _invoiceWide(context);
    Widget row(String l, double v, {bool big = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            l,
            style: TextStyle(
              fontFamily: 'Cairo',
              color: big ? _kText : _kMuted,
              fontSize: big ? (wide ? 17 : 15.5) : 13.5,
              fontWeight: big ? FontWeight.w900 : FontWeight.w600,
            ),
          ),
          const Spacer(),
          Text(
            '${_money(v)} ج.م',
            style: TextStyle(
              fontFamily: 'Cairo',
              color: big ? _kGold : _kText,
              fontSize: big ? (wide ? 21 : 18) : 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: AppPalette.isDark
              ? const [_kLuxSurface2, _kLuxSurface, _kLuxBg2]
              : const [Color(0xFFFBF5E8), Color(0xFFF4EDDC), Color(0xFFEFE6D2)],
          stops: const [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kGold.withValues(alpha: 0.7), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _kGold.withValues(alpha: 0.14),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          _invoiceGoldRule(height: 1.6),
          const SizedBox(height: 4),
          if (hasAccessories) row('إجمالي الإكسسوارات', accessories),
          if (hasFabric) row('إجمالي القماش', fabric),
          if (hasAccessories || hasFabric) Divider(color: _kLine, height: 14),
          row(label, roundMoney(accessories + fabric), big: true),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String sub,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: _kNavyLight.withValues(alpha: 0.55)),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                color: _kText,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              sub,
              style: TextStyle(color: _kMuted, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ============================ الشريط المالي السفلي ============================
  // الإجمالي (شقة + بلكونة) | العربون (اضغط للتعديل) | المتبقي
}
