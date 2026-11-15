import 'package:flutter/material.dart';

/// كارت الفاتورة اللي بيتحوّل لصورة (باللوجو) ويتبعت للعميل.
/// مفيش فيه أي حساب: كل القيم بتوصله جاهزة كنصوص من صفحة الفاتورة.
///
/// التصميم: ورقة فاتورة فاخرة بهوية باريس الذهبية — بيانات العميل والبنود
/// والإجماليات كلها في صفحة واحدة، بأعمدة واضحة (الكمية × السعر = الإجمالي).

const Color _paper = Color(0xFFFFFBF3);
const Color _paperSoft = Color(0xFFFAF3E4);
const Color _ink = Color(0xFF1F2937);
const Color _inkDeep = Color(0xFF16202F);
const Color _inkMuted = Color(0xFF6B7280);
const Color _gold = Color(0xFFB8893A);
const Color _goldDeep = Color(0xFF8D6524);
const Color _goldSoft = Color(0xFFF3E7CC);
const Color _line = Color(0xFFE5D9BF);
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
        color: _paper,
        padding: const EdgeInsets.all(14),
        child: Container(
          decoration: BoxDecoration(
            color: _paper,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _gold.withValues(alpha: 0.65), width: 1.6),
          ),
          child: Column(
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
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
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
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- الهيدر

  Widget _topBand() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
      child: Container(
        height: 7,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_goldDeep, _gold, Color(0xFFE4C98C), _gold, _goldDeep],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset('assets/images/logo.png', height: 78, fit: BoxFit.contain),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'فاتورة',
                style: _t(
                  31,
                  color: _goldDeep,
                  weight: FontWeight.w700,
                  height: 1.15,
                  family: _displayFont,
                ),
              ),
              Text(
                'باريس للستائر',
                style: _t(16.5, weight: FontWeight.w900, height: 1.2),
              ),
              const SizedBox(height: 1),
              Text(
                'PARIS CURTAINS',
                style: _t(
                  9.5,
                  color: _inkMuted,
                  weight: FontWeight.w700,
                  letterSpacing: 2.6,
                ),
              ),
            ],
          ),
        ),
        if (data.statusLabel != null)
          _statusBadge(data.statusLabel!),
      ],
    );
  }

  Widget _statusBadge(String label) {
    final paid = label.contains('بالكامل');
    final partial = label.contains('جزئي');
    final color = paid
        ? _green
        : partial
        ? const Color(0xFFB45309)
        : _red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            paid
                ? Icons.verified_rounded
                : partial
                ? Icons.payments_rounded
                : Icons.error_outline_rounded,
            size: 17,
            color: color,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: _t(10, color: color, weight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _metaChips() {
    final chips = <Widget>[];
    if (data.number != null && data.number!.isNotEmpty) {
      chips.add(_metaChip(Icons.receipt_long_rounded, 'رقم الفاتورة', data.number!));
    }
    if (data.date != null) {
      chips.add(_metaChip(Icons.event_rounded, 'التاريخ', data.date!));
    }
    if (data.stageLabel != null && data.stageLabel!.isNotEmpty) {
      chips.add(
        _metaChip(Icons.handyman_rounded, 'مرحلة الشغل', data.stageLabel!),
      );
    }
    if (chips.isEmpty) return const SizedBox.shrink();

    return Wrap(spacing: 8, runSpacing: 8, children: chips);
  }

  Widget _metaChip(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(9, 6, 10, 6),
      decoration: BoxDecoration(
        color: _goldSoft.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: _line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: _goldDeep),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: _t(10.5, color: _inkMuted, weight: FontWeight.w600),
          ),
          Text(
            value,
            style: _t(11.5, weight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- العميل

  Widget _clientBlock() {
    final phone = (data.phone ?? '').trim();
    final address = (data.address ?? '').trim();

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [_inkDeep, Color(0xFF2A3648)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _gold.withValues(alpha: 0.55), width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: _gold.withValues(alpha: 0.5)),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Color(0xFFE9D5A7),
              size: 23,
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
                    color: const Color(0xFFC9AE7C),
                    weight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  data.clientName.isEmpty ? 'عميل' : data.clientName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(
                    19,
                    color: const Color(0xFFFFF6E4),
                    weight: FontWeight.w900,
                  ),
                ),
                if (phone.isNotEmpty || address.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (phone.isNotEmpty) '📞 $phone',
                      if (address.isNotEmpty) address,
                    ].join('   •   '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(11.5, color: const Color(0xFFC3CBD8)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- البنود

  Widget _columnsHeader(int itemCount) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
      decoration: BoxDecoration(
        color: _goldSoft.withValues(alpha: 0.55),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          Text(
            'تفاصيل البنود',
            style: _t(12, color: _goldDeep, weight: FontWeight.w900),
          ),
          const SizedBox(width: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              '$itemCount بند',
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
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: _line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // شريط عنوان القسم
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 7, 10, 7),
              decoration: BoxDecoration(
                color: _paperSoft,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                border: Border(
                  bottom: BorderSide(color: _line.withValues(alpha: 0.9)),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 3.5,
                    height: 15,
                    decoration: BoxDecoration(
                      color: _gold,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      s.title,
                      style: _t(12.5, color: _goldDeep, weight: FontWeight.w900),
                    ),
                  ),
                  Text(
                    '${s.total} ج',
                    style: _t(12, color: _goldDeep, weight: FontWeight.w900),
                  ),
                ],
              ),
            ),

            // سطور البنود
            for (var i = 0; i < s.lines.length; i++)
              _lineRow(s.lines[i], startIndex + i + 1, last: i == s.lines.length - 1),
          ],
        ),
      ),
    );
  }

  Widget _lineRow(ShareLine line, int index, {required bool last}) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(9, 7, 9, 7),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: _line.withValues(alpha: 0.6))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _goldSoft.withValues(alpha: 0.8),
              shape: BoxShape.circle,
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
              style: _t(12, weight: FontWeight.w900),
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

    Widget lightRow(String label, String value, {bool green = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.5),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: _t(11.5, color: const Color(0xFFC3CBD8)),
              ),
            ),
            Text(
              '$value ج',
              style: _t(
                12,
                color: green ? const Color(0xFF74E3A8) : const Color(0xFFE9D5A7),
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
            color: color.withValues(alpha: strong ? 0.16 : 0.08),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: _t(9.5, color: const Color(0xFFC3CBD8), weight: FontWeight.w700),
              ),
              const SizedBox(height: 1),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  '$value ج',
                  style: _t(
                    strong ? 17 : 14.5,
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
        ? const Color(0xFFFF8A80)
        : const Color(0xFF74E3A8);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [_inkDeep, Color(0xFF26313F)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _gold.withValues(alpha: 0.55), width: 1.2),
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
            const Divider(height: 12, color: Color(0x33C9AE7C)),
          ],
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'الحساب الإجمالي',
                      style: _t(
                        11.5,
                        color: const Color(0xFFC9AE7C),
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'شامل كل البنود المحددة',
                      style: _t(
                        9,
                        color: const Color(0xFF8C9AAC),
                        weight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${data.total} ج',
                style: _t(
                  25,
                  color: const Color(0xFFF2D79B),
                  weight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const Divider(height: 14, color: Color(0x33C9AE7C)),
          Row(
            children: [
              stat(
                label: 'المدفوع',
                value: data.paid,
                color: const Color(0xFF74E3A8),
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
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.history_rounded, size: 13, color: _goldDeep),
              const SizedBox(width: 5),
              Text(
                'سجل الدفعات',
                style: _t(11, color: _goldDeep, weight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 5),
          for (var i = 0; i < data.payments.length; i++) ...[
            if (i > 0)
              Divider(
                height: 8,
                color: _line.withValues(alpha: 0.7),
              ),
            Row(
              children: [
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
                  style: _t(11, weight: FontWeight.w800),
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
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 11),
      decoration: BoxDecoration(
        color: _goldSoft.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          Text(
            'شكرًا لثقتكم في باريس للستائر ✨',
            style: _t(12.5, color: _goldDeep, weight: FontWeight.w900),
          ),
          const SizedBox(height: 3),
          Text(
            'للتواصل والاستفسار: ${_arNum(kInvoiceBrandPhone)}',
            style: _t(10.5, color: _inkMuted, weight: FontWeight.w600),
          ),
          const SizedBox(height: 3),
          Text(
            'PARIS CURTAINS • الأسعار بالجنيه المصري',
            style: _t(
              9,
              color: _inkMuted,
              weight: FontWeight.w600,
              letterSpacing: 0.8,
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
