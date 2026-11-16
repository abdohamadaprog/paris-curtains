import 'package:flutter/material.dart';

/// كارت الفاتورة اللي بيتحوّل لصورة (باللوجو) ويتبعت للعميل.
/// مفيش فيه أي حساب: كل القيم بتوصله جاهزة كنصوص من صفحة الفاتورة.
///
/// التصميم: ورقة فاتورة فاخرة بهوية باريس الذهبية — بيانات العميل والبنود
/// والإجماليات كلها في صفحة واحدة، بأعمدة واضحة (الكمية × السعر = الإجمالي).

const Color _paper = Color(0xFFFFFBF3);
const Color _paperSoft = Color(0xFFF8F0DF);
const Color _ink = Color(0xFF1E293B);
const Color _inkDeep = Color(0xFF111827);
const Color _inkMuted = Color(0xFF6B7280);
const Color _gold = Color(0xFFB8893A);
const Color _goldDeep = Color(0xFF7A5318);
const Color _goldSoft = Color(0xFFF1E3C3);
const Color _line = Color(0xFFE3D3B4);
const Color _green = Color(0xFF15803D);
const Color _red = Color(0xFFB91C1C);

/// رقم التواصل الرسمي — بيظهر في فوتر الفاتورة.
const String kInvoiceBrandPhone = '01027867463';

/// عرض الكارت الثابت (الصورة بتطلع بنفس الشكل على أي موبايل)
const double kInvoiceCardWidth = 600;

class ShareLine {
  const ShareLine({
    required this.label,
    required this.detail,
    required this.total,
    this.qty = '',
    this.price = '',
    this.note,
  });

  /// اسم البند
  final String label;

  /// مثال: ٢١ متر × ٧٥ ج
  final String detail;

  /// إجمالي البند (نص جاهز)
  final String total;

  /// الكمية جاهزة للعرض في عمود مستقل
  final String qty;

  /// سعر الوحدة جاهز للعرض في عمود مستقل
  final String price;

  /// ملاحظة البند (زي الاستثناءات)
  final String? note;
}

class ShareSection {
  const ShareSection({
    required this.title,
    required this.lines,
    required this.total,
  });

  final String title;
  final List<ShareLine> lines;
  final String total;
}

class SharePayment {
  const SharePayment({
    required this.date,
    required this.amount,
    this.note = '',
  });

  final String date;
  final String amount;
  final String note;
}

class InvoiceShareData {
  const InvoiceShareData({
    required this.clientName,
    required this.sections,
    required this.total,
    required this.paid,
    required this.remaining,
    required this.owes,
    this.number,
    this.date,
    this.phone,
    this.address,
    this.statusLabel,
    this.stageLabel,
    this.subtotal,
    this.discount,
    this.discountNote = '',
    this.payments = const [],
  });

  final String clientName;
  final String? phone;
  final String? address;
  final String? number;
  final String? date;

  /// حالة الدفع ومرحلة الشغل — بتظهر للعميل كشارات واضحة
  final String? statusLabel;
  final String? stageLabel;

  final List<ShareSection> sections;

  /// بيظهروا بس لو فيه خصم
  final String? subtotal;
  final String? discount;
  final String discountNote;

  final String total;
  final String paid;
  final String remaining;
  final bool owes;
  final List<SharePayment> payments;
}

class InvoiceShareCard extends StatelessWidget {
  const InvoiceShareCard({super.key, required this.data});

  final InvoiceShareData data;

  static const String _font = 'Cairo';
  static const String _displayFont = 'Aref Ruqaa';

  TextStyle _t(
    double size, {
    Color color = _ink,
    FontWeight weight = FontWeight.w500,
    double? height,
    double? letterSpacing,
    String? family,
  }) => TextStyle(
    fontFamily: family ?? _font,
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
    letterSpacing: letterSpacing,
  );

  bool get _isPaid => !data.owes && data.paid.trim() != '0';
  bool get _isPartial => (data.statusLabel ?? '').contains('جزئي');

  double _parseMoney(String v) {
    final clean = v.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(clean) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final itemCount = data.sections.fold<int>(0, (a, s) => a + s.lines.length);
    final sectionWidgets = <Widget>[];
    var cursor = 0;
    for (final s in data.sections) {
      sectionWidgets.add(_section(s, startIndex: cursor));
      cursor += s.lines.length;
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        width: kInvoiceCardWidth,
        color: const Color(0xFFEFE4CF),
        padding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            Positioned(
              top: -26,
              left: -18,
              child: _halo(120, _gold.withValues(alpha: 0.18)),
            ),
            Positioned(
              bottom: -30,
              right: -20,
              child: _halo(140, _goldDeep.withValues(alpha: 0.12)),
            ),
            Container(
              decoration: BoxDecoration(
                color: _paper,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _gold.withValues(alpha: 0.75), width: 1.8),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    // زخرفة خفيفة في الخلفية
                    Positioned(
                      top: 92,
                      left: 22,
                      child: Icon(
                        Icons.curtains_closed_rounded,
                        size: 170,
                        color: _gold.withValues(alpha: 0.05),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _topBand(),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
                          child: _header(),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
                          child: _metaChips(),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
                          child: _clientBlock(),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
                          child: _columnsHeader(itemCount),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 0, 22, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: sectionWidgets,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
                          child: _totals(),
                        ),
                        if (data.payments.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
                            child: _payments(),
                          ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 16, 22, 18),
                          child: _footer(),
                        ),
                      ],
                    ),
                    // ختم الحالة
                    if (data.statusLabel != null)
                      Positioned(
                        top: 148,
                        left: 26,
                        child: _statusSeal(data.statusLabel!),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _halo(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }

  // ---------------------------------------------------------------- الهيدر

  Widget _topBand() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 9,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_goldDeep, _gold, Color(0xFFE9C978), _gold, _goldDeep],
            ),
          ),
        ),
        Container(
          height: 2,
          color: const Color(0xFFF5E7C5),
        ),
      ],
    );
  }

  Widget _header() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 82,
          height: 82,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFFE8C977), _gold, _goldDeep],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            boxShadow: [
              BoxShadow(
                color: _gold.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: _paper,
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/logo.png',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(
                  Icons.curtains_rounded,
                  color: _goldDeep,
                  size: 34,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _ornament(),
                  const SizedBox(width: 8),
                  Text(
                    'فاتورة رسمية',
                    style: _t(
                      11.5,
                      color: _goldDeep,
                      weight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'باريس للستائر',
                style: _t(
                  30,
                  color: _goldDeep,
                  weight: FontWeight.w700,
                  height: 1.1,
                  family: _displayFont,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'فخامة التصميم • دقة التنفيذ',
                style: _t(10.5, color: _inkMuted, weight: FontWeight.w600),
              ),
              const SizedBox(height: 3),
              Text(
                'PARIS CURTAINS',
                style: _t(
                  9.5,
                  color: _inkMuted,
                  weight: FontWeight.w700,
                  letterSpacing: 3.0,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ornament() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 22, height: 1.4, color: _gold.withValues(alpha: 0.8)),
        const SizedBox(width: 4),
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: _gold,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: _gold.withValues(alpha: 0.5), blurRadius: 4),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statusSeal(String label) {
    final paid = _isPaid;
    final partial = _isPartial;
    final color = paid
        ? _green
        : partial
        ? const Color(0xFFB45309)
        : _red;
    final text = paid ? 'خالص' : (partial ? 'جزئي' : 'متبقي');
    return Transform.rotate(
      angle: -0.18,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.7), width: 2.2),
          color: color.withValues(alpha: 0.07),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              style: _t(
                18,
                color: color.withValues(alpha: 0.85),
                weight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            Text(
              label,
              style: _t(8.5, color: color.withValues(alpha: 0.8), weight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaChips() {
    final chips = <Widget>[];
    if (data.number != null && data.number!.isNotEmpty) {
      chips.add(_metaChip(Icons.tag_rounded, 'رقم', data.number!));
    }
    if (data.date != null) {
      chips.add(_metaChip(Icons.event_rounded, 'التاريخ', data.date!));
    }
    if (data.stageLabel != null && data.stageLabel!.isNotEmpty) {
      chips.add(
        _metaChip(Icons.handyman_rounded, 'المرحلة', data.stageLabel!),
      );
    }
    if (chips.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _paperSoft.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _line.withValues(alpha: 0.8)),
      ),
      child: Wrap(spacing: 8, runSpacing: 6, children: chips),
    );
  }

  Widget _metaChip(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 5, 9, 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: _goldDeep),
          const SizedBox(width: 5),
          Text(
            '$label: ',
            style: _t(10, color: _inkMuted, weight: FontWeight.w600),
          ),
          Text(
            value,
            style: _t(11, weight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- العميل

  Widget _clientBlock() {
    final phone = (data.phone ?? '').trim();
    final address = (data.address ?? '').trim();
    final name = data.clientName.isEmpty ? 'عميل' : data.clientName;
    final initial = name.trim().isEmpty ? 'ب' : name.trim().characters.first;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF141B27), Color(0xFF243246)],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _gold.withValues(alpha: 0.6), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: _gold.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_gold, _goldDeep],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              initial,
              style: _t(20, color: Colors.white, weight: FontWeight.w900),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'فاتورة إلى',
                  style: _t(
                    9.5,
                    color: const Color(0xFFD4B676),
                    weight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(
                    19.5,
                    color: const Color(0xFFFFF8EA),
                    weight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    if (phone.isNotEmpty)
                      _contactPill(Icons.phone_rounded, phone),
                    if (address.isNotEmpty)
                      _contactPill(Icons.place_rounded, address),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _contactPill(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11.5, color: const Color(0xFFD4B676)),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _t(10.8, color: const Color(0xFFD1D8E3)),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------- البنود

  Widget _columnsHeader(int itemCount) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_goldSoft.withValues(alpha: 0.75), _paperSoft],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          Icon(Icons.list_alt_rounded, size: 14, color: _goldDeep),
          const SizedBox(width: 6),
          Text(
            'تفاصيل البنود',
            style: _t(12, color: _goldDeep, weight: FontWeight.w900),
          ),
          const SizedBox(width: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${_arNum(itemCount)} بند',
              style: _t(9.5, color: _goldDeep, weight: FontWeight.w800),
            ),
          ),
          const Spacer(),
          _colLabel('الكمية', 62),
          _colLabel('السعر', 62),
          _colLabel('الإجمالي', 78),
        ],
      ),
    );
  }

  Widget _colLabel(String text, double width) {
    return SizedBox(
      width: width,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: _t(10, color: _inkMuted, weight: FontWeight.w800),
      ),
    );
  }

  Widget _section(ShareSection s, {required int startIndex}) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 7, 10, 7),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _paperSoft,
                    _goldSoft.withValues(alpha: 0.35),
                  ],
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
                border: Border(
                  bottom: BorderSide(color: _line.withValues(alpha: 0.9)),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 16,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_gold, _goldDeep],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      s.title,
                      style: _t(13, color: _goldDeep, weight: FontWeight.w900),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _gold.withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      '${s.total} ج',
                      style: _t(11.5, color: _goldDeep, weight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < s.lines.length; i++)
              _lineRow(s.lines[i], startIndex + i + 1, last: i == s.lines.length - 1),
          ],
        ),
      ),
    );
  }

  Widget _lineRow(ShareLine line, int index, {required bool last}) {
    final even = index.isEven;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(9, 7, 9, 7),
      decoration: BoxDecoration(
        color: even ? _paper.withValues(alpha: 0.45) : Colors.white,
        border: last
            ? null
            : Border(bottom: BorderSide(color: _line.withValues(alpha: 0.55))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 21,
            height: 21,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_goldSoft, const Color(0xFFE8D4A6)],
              ),
              shape: BoxShape.circle,
              border: Border.all(color: _gold.withValues(alpha: 0.35)),
            ),
            child: Text(
              _arNum(index),
              style: _t(9.5, color: _goldDeep, weight: FontWeight.w900),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  line.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _t(12.5, weight: FontWeight.w800, height: 1.25),
                ),
                if ((line.note ?? '').isNotEmpty)
                  Text(
                    line.note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(9.5, color: _inkMuted),
                  )
                else if (line.qty.isEmpty && line.detail.isNotEmpty)
                  Text(
                    line.detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(9.5, color: _inkMuted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 62,
            child: Text(
              line.qty.isEmpty ? line.detail : line.qty,
              textAlign: TextAlign.center,
              style: _t(10.5, color: _inkMuted, weight: FontWeight.w700),
            ),
          ),
          SizedBox(
            width: 62,
            child: Text(
              line.price.isEmpty ? '—' : line.price,
              textAlign: TextAlign.center,
              style: _t(10.5, color: _inkMuted, weight: FontWeight.w700),
            ),
          ),
          SizedBox(
            width: 78,
            child: Text(
              '${line.total} ج',
              textAlign: TextAlign.center,
              style: _t(12.5, color: _inkDeep, weight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- الإجماليات

  Widget _totals() {
    final hasDiscount = data.discount != null && data.subtotal != null;
    final note = data.discountNote.trim();
    final totalVal = _parseMoney(data.total);
    final paidVal = _parseMoney(data.paid);
    final progress = totalVal <= 0 ? 0.0 : (paidVal / totalVal).clamp(0.0, 1.0);

    Widget lightRow(String label, String value, {bool green = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.5),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: _t(11.5, color: const Color(0xFFD7DCE5)),
              ),
            ),
            Text(
              '$value ج',
              style: _t(
                12.5,
                color: green ? const Color(0xFF86EFAC) : const Color(0xFFF0DCA8),
                weight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }

    Widget stat({
      required String label,
      required String value,
      required Color color,
      bool strong = false,
    }) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: strong ? 0.18 : 0.10),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: _t(9.5, color: const Color(0xFFD7DCE5), weight: FontWeight.w700),
              ),
              const SizedBox(height: 1),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  '$value ج',
                  style: _t(
                    strong ? 17.5 : 14.5,
                    color: color,
                    weight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final remainingColor = data.owes
        ? const Color(0xFFFF9A8F)
        : const Color(0xFF86EFAC);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF101722), Color(0xFF253141), Color(0xFF1A2432)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _gold.withValues(alpha: 0.65), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: _gold.withValues(alpha: 0.14),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasDiscount) ...[
            lightRow('الإجمالي قبل الخصم', data.subtotal!),
            lightRow(
              note.isEmpty ? 'خصم' : 'خصم ($note)',
              '-${data.discount!}',
              green: true,
            ),
            const Divider(height: 14, color: Color(0x33D4B676)),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'الإجمالي النهائي',
                      style: _t(
                        11.5,
                        color: const Color(0xFFD4B676),
                        weight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'شامل كل البنود المحددة',
                      style: _t(
                        9,
                        color: const Color(0xFF9AA8BA),
                        weight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _gold.withValues(alpha: 0.22),
                      _gold.withValues(alpha: 0.06),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _gold.withValues(alpha: 0.5)),
                ),
                child: Text(
                  '${data.total} ج',
                  style: _t(
                    26,
                    color: const Color(0xFFF6E2A8),
                    weight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // شريط تقدم الدفع
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Container(
              height: 7,
              color: const Color(0xFF334155),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: progress,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _isPaid
                            ? const [Color(0xFF22C55E), Color(0xFF86EFAC)]
                            : const [Color(0xFFD4B676), Color(0xFFF0DCA8)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                'نسبة السداد ${(progress * 100).round()}%',
                style: _t(9, color: const Color(0xFF9AA8BA), weight: FontWeight.w600),
              ),
              const Spacer(),
              Text(
                _isPaid ? 'الحساب خالص ✓' : 'متبقي ${data.remaining} ج',
                style: _t(
                  9.2,
                  color: remainingColor,
                  weight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const Divider(height: 14, color: Color(0x33D4B676)),
          Row(
            children: [
              stat(
                label: 'المدفوع',
                value: data.paid,
                color: const Color(0xFF86EFAC),
              ),
              const SizedBox(width: 8),
              stat(
                label: data.owes ? 'المتبقي' : 'خالص',
                value: data.remaining,
                color: remainingColor,
                strong: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- الدفعات

  Widget _payments() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: _goldSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(Icons.history_rounded, size: 13, color: _goldDeep),
              ),
              const SizedBox(width: 6),
              Text(
                'سجل الدفعات',
                style: _t(11.5, color: _goldDeep, weight: FontWeight.w900),
              ),
              const Spacer(),
              Text(
                '${_arNum(data.payments.length)} دفعات',
                style: _t(9.5, color: _inkMuted, weight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < data.payments.length; i++) ...[
            if (i > 0)
              Divider(height: 8, color: _line.withValues(alpha: 0.7)),
            Row(
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: _green,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    data.payments[i].note.isEmpty
                        ? data.payments[i].date
                        : '${data.payments[i].date} • ${data.payments[i].note}',
                    style: _t(10.5, color: _inkMuted, weight: FontWeight.w600),
                  ),
                ),
                Text(
                  '${data.payments[i].amount} ج',
                  style: _t(11.5, color: _inkDeep, weight: FontWeight.w800),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // -------------------------------------------------------------- الفوتر

  Widget _footer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_goldSoft.withValues(alpha: 0.65), _paperSoft],
        ),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          Text(
            'شكرًا لثقتكم في باريس للستائر ✨',
            style: _t(13.5, color: _goldDeep, weight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.phone_in_talk_rounded, size: 12, color: _inkMuted),
              const SizedBox(width: 4),
              Text(
                'للتواصل: ${_arNum(kInvoiceBrandPhone)}',
                style: _t(10.5, color: _inkMuted, weight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'PARIS CURTAINS • الأسعار بالجنيه المصري',
            style: _t(
              8.8,
              color: _inkMuted,
              weight: FontWeight.w600,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }

  /// أرقام عربية مشرقية للمسلسل والموبايل (الأرقام المالية بتفضل لاتينية).
  static String _arNum(Object? value) {
    final s = (value ?? '').toString();
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    final b = StringBuffer();
    for (final ch in s.split('')) {
      final i = int.tryParse(ch);
      b.write(i == null ? ch : arabic[i]);
    }
    return b.toString();
  }
}
