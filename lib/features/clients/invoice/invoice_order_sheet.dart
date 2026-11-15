part of 'invoice_page.dart';

// ============================================================================
// ترتيب بنود الفاتورة بحرية
//
// كل قسم (إكسسوارات/قماش — شقة/بلكونة) ليه ترتيبه المستقل، والترتيب بيتحفظ
// مع الفاتورة نفسها. ده بيغيّر شكل البنود وبس، الحسابات والأسعار زي ما هي.
// ============================================================================

extension _InvoiceLineOrder on _InvoicePageState {
  List<String> _orderList({
    required bool isBalcony,
    required bool isFabric,
  }) {
    if (isBalcony) return isFabric ? _balcFabOrder : _balcAccOrder;
    return isFabric ? _aptFabOrder : _aptAccOrder;
  }

  Future<void> _openLineOrder({
    required String title,
    required List<InvoiceLine> lines,
    required Set<String> excluded,
    required bool isBalcony,
    required bool isFabric,
  }) async {
    if (lines.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'محتاج بندين على الأقل عشان ترتبهم',
            textAlign: TextAlign.center,
          ),
        ),
      );
      return;
    }

    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => _LineOrderSheet(
        title: title,
        lines: lines,
        excluded: excluded,
        currentOrder: List<String>.of(
          _orderList(isBalcony: isBalcony, isFabric: isFabric),
        ),
      ),
    );

    if (result == null || !mounted) return;
    _rebuild(() {
      final target = _orderList(isBalcony: isBalcony, isFabric: isFabric);
      target
        ..clear()
        ..addAll(result);
    });
    _scheduleAutoSave();
  }
}

class _LineOrderSheet extends StatefulWidget {
  const _LineOrderSheet({
    required this.title,
    required this.lines,
    required this.excluded,
    required this.currentOrder,
  });

  final String title;
  final List<InvoiceLine> lines;
  final Set<String> excluded;
  final List<String> currentOrder;

  @override
  State<_LineOrderSheet> createState() => _LineOrderSheetState();
}

class _LineOrderSheetState extends State<_LineOrderSheet> {
  late final List<InvoiceLine> _lines;

  @override
  void initState() {
    super.initState();
    final order = widget.currentOrder;
    if (order.isEmpty) {
      _lines = List<InvoiceLine>.of(widget.lines);
      return;
    }
    final pos = <String, int>{
      for (var i = 0; i < order.length; i++) order[i]: i,
    };
    // ترتيب ثابت: البنود اللي مش في الترتيب المحفوظ بتفضل بترتيبها الحالي.
    final idx = List<int>.generate(widget.lines.length, (i) => i);
    int rank(int i) => pos[widget.lines[i].key] ?? order.length + i;
    idx.sort((a, b) {
      final byOrder = rank(a).compareTo(rank(b));
      return byOrder != 0 ? byOrder : a.compareTo(b);
    });
    _lines = [for (final i in idx) widget.lines[i]];
  }

  void _move(int oldIndex, int newIndex) {
    if (newIndex < 0 || newIndex >= _lines.length) return;
    setState(() {
      final line = _lines.removeAt(oldIndex);
      _lines.insert(newIndex, line);
    });
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.74;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: _kPanel,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: _kLine)),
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
          child: Column(
            children: [
              // ------------------------------------------------------ العنوان
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _kLine,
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
                            color: _kGold.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.swap_vert_rounded,
                            color: _kGold,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ترتيب ${widget.title}',
                                style: TextStyle(
                                  color: AppPalette.text,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                'اسحب البند من أيقونة السطور ↕ والترتيب هيتحفظ '
                                'مع الفاتورة',
                                style: TextStyle(color: _kMuted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'إغلاق',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(Icons.close_rounded, color: _kMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(color: _kLine, height: 16),

              // ------------------------------------------------------ القائمة
              Expanded(
                child: ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                  itemCount: _lines.length,
                  onReorderItem: _move,
                  proxyDecorator: (child, _, _) => Material(
                    color: Colors.transparent,
                    child: child,
                  ),
                  itemBuilder: (_, i) {
                    final line = _lines[i];
                    final isOut = widget.excluded.contains(line.key);
                    return Container(
                      key: ValueKey('line-order-${line.key}'),
                      margin: const EdgeInsets.only(bottom: 7),
                      padding: const EdgeInsetsDirectional.fromSTEB(6, 8, 8, 8),
                      decoration: BoxDecoration(
                        color: _kBg,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: isOut
                              ? _kLine
                              : _kGold.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          ReorderableDragStartListener(
                            index: i,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: Icon(
                                Icons.drag_indicator_rounded,
                                color: _kMuted,
                                size: 21,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _kGold.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: _kGold.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              _arNum(i + 1),
                              style: TextStyle(
                                color: _kGold,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  line.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isOut
                                        ? _kMuted
                                        : AppPalette.text,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    decoration: isOut
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                Text(
                                  '${_fmtQty(line.qty)} ${line.unit}'
                                  ' × ${_money(line.unitPrice)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _kMuted,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (isOut)
                            Container(
                              margin: const EdgeInsetsDirectional.only(end: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _kMuted.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'مستبعد',
                                style: TextStyle(
                                  color: _kMuted,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          Text(
                            '${_money(line.total)} ج',
                            style: TextStyle(
                              color: isOut ? _kMuted : _kGold,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // ------------------------------------------------------ الأزرار
              Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: _kLine)),
                ),
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).pop(<String>[]),
                      style: TextButton.styleFrom(foregroundColor: _kMuted),
                      icon: const Icon(Icons.restart_alt_rounded, size: 18),
                      label: const Text(
                        'الترتيب الأصلي',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      height: 46,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(context).pop([
                          for (final l in _lines) l.key,
                        ]),
                        style: FilledButton.styleFrom(
                          backgroundColor: _kGold,
                          foregroundColor: _kBg,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 19),
                        label: const Text(
                          'حفظ الترتيب',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
