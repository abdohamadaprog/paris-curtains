part of 'invoice_page.dart';

// الشريط المالي السفلي (الإجمالي والمدفوع والمتبقي والخصم)
extension _InvoiceSummaryBar on _InvoicePageState {
  Widget _buildBottomSummaryBar() {
    final apt = _aptTotal;
    final balc = _balcTotal;
    final combined = _combinedTotal;
    final discountAmount = _discountAmount;
    final remaining = roundMoney(combined - _depositPaid);
    final owes = remaining > 0;
    final remainColor = owes ? const Color(0xFFEF4444) : _kGreen;
    final progress =
        combined <= 0 ? 0.0 : (_depositPaid / combined).clamp(0.0, 1.0);

    Widget statTile({
      required String label,
      required String value,
      required Color color,
      required IconData icon,
      bool highlight = false,
      VoidCallback? onTap,
    }) {
      return Expanded(
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
              decoration: BoxDecoration(
                gradient: highlight
                    ? LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          color.withValues(alpha: 0.26),
                          color.withValues(alpha: 0.08),
                        ],
                      )
                    : LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          _kBg,
                          _kBg.withValues(alpha: 0.7),
                        ],
                      ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: highlight
                      ? color.withValues(alpha: 0.6)
                      : _kLine,
                  width: highlight ? 1.3 : 1,
                ),
                boxShadow: highlight
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: 0.16),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: highlight ? 0.22 : 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(icon, size: 11, color: color),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: highlight ? color : _kMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (onTap != null)
                        Icon(Icons.edit_rounded,
                            size: 11, color: color.withValues(alpha: 0.7)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      '$value ج',
                      style: TextStyle(
                        color: color,
                        fontSize: highlight ? 20 : 17,
                        fontWeight: FontWeight.w900,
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

    final discountNote = _discount.note.trim();
    final discountLabel = discountAmount > 0
        ? 'خصم ${_money(discountAmount)} ج'
              '${discountNote.isEmpty ? '' : ' · $discountNote'}'
        : 'إضافة خصم';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_kPanel, _kPanel.withValues(alpha: 0.98)],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: _kGold.withValues(alpha: 0.45), width: 1.4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.38),
            offset: const Offset(0, -6),
            blurRadius: 18,
          ),
          BoxShadow(
            color: _kGold.withValues(alpha: 0.08),
            offset: const Offset(0, -2),
            blurRadius: 10,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 7, 12, 9),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // مقبض صغير
              Container(
                width: 36,
                height: 3.5,
                margin: const EdgeInsets.only(bottom: 7),
                decoration: BoxDecoration(
                  color: _kGold.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              // شريط تقدم السداد
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        height: 6,
                        color: _kLine,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: FractionallySizedBox(
                            widthFactor: progress,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: owes
                                      ? [_kGold, AppPalette.goldLight]
                                      : [_kGreen, const Color(0xFF86EFAC)],
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'سداد ${(progress * 100).round()}%',
                    style: TextStyle(
                      color: owes ? _kGold : _kGreen,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              // سطر الخصم + تفصيل الشقة/البلكونة
              Row(
                children: [
                  Flexible(
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: _openDiscountDialog,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: discountAmount > 0
                                ? _kGold.withValues(alpha: 0.14)
                                : _kBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: discountAmount > 0
                                  ? _kGold.withValues(alpha: 0.45)
                                  : _kLine,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.local_offer_rounded,
                                size: 13,
                                color: discountAmount > 0
                                    ? _kGold
                                    : _kMuted,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  discountLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: discountAmount > 0
                                        ? _kGold
                                        : _kMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.chevron_left_rounded,
                                size: 14,
                                color: discountAmount > 0
                                    ? _kGold
                                    : _kMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_hasApt && _hasBalc) ...[
                    const SizedBox(width: 8),
                    Text(
                      'شقة ${_money(apt)} · بلكونة ${_money(balc)}',
                      style: TextStyle(color: _kMuted, fontSize: 10.5),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  statTile(
                    label: 'الإجمالي',
                    value: _money(combined),
                    color: _kGold,
                    icon: Icons.receipt_long_rounded,
                  ),
                  const SizedBox(width: 8),
                  statTile(
                    label: 'المدفوع',
                    value: _money(_depositPaid),
                    color: _kGreen,
                    icon: Icons.payments_rounded,
                    onTap: _openDepositDialog,
                  ),
                  const SizedBox(width: 8),
                  statTile(
                    label: owes ? 'المتبقي' : 'خالص ✓',
                    value: _money(remaining.abs()),
                    color: remainColor,
                    icon: owes
                        ? Icons.hourglass_bottom_rounded
                        : Icons.verified_rounded,
                    highlight: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
