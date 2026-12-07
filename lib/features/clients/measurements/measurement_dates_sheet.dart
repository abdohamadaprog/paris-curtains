part of 'paris_client_measurements_page.dart';

// ============================================================================
// المواعيد (تخريم / تركيب)
//
// معاد التخريم يتبع معاد التركيب افتراضيًا (مفيش حقل منفصل = نفس اليوم)،
// ولو العميل محتاج يومين مختلفين المستخدم يفتح الخيار ويحدد كل واحد لوحده.
// ============================================================================
extension _MeasurementDatesSheet on _ParisClientMeasurementsPageState {
  Future<void> _openDatesSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.58),
      builder: (_) => _DatesSheet(
        installDate: _installationDate,
        punchingDate: _punchingDate,
        formatDate: (value, empty) => _date(value, empty),
        onPickInstall: _pickInstallationDateValue,
        onPickPunch: _pickPunchingDateValue,
        onSameChanged: _setPunchSameAsInstall,
      ),
    );
  }
}

class _DatesSheet extends StatefulWidget {
  const _DatesSheet({
    required this.installDate,
    required this.punchingDate,
    required this.formatDate,
    required this.onPickInstall,
    required this.onPickPunch,
    required this.onSameChanged,
  });

  final DateTime? installDate;
  final DateTime? punchingDate;
  final String Function(DateTime? value, String emptyLabel) formatDate;
  final Future<DateTime?> Function() onPickInstall;
  final Future<DateTime?> Function() onPickPunch;
  final Future<void> Function(bool same) onSameChanged;

  @override
  State<_DatesSheet> createState() => _DatesSheetState();
}

class _DatesSheetState extends State<_DatesSheet> {
  late DateTime? _install;
  late DateTime? _punch;
  late bool _same;

  @override
  void initState() {
    super.initState();
    _install = widget.installDate;
    _punch = widget.punchingDate;
    _same = _punch == null;
  }

  Future<void> _pickInstall() async {
    final picked = await widget.onPickInstall();
    if (picked != null && mounted) setState(() => _install = picked);
  }

  Future<void> _pickPunch() async {
    final picked = await widget.onPickPunch();
    if (picked != null && mounted) {
      setState(() {
        _punch = picked;
        _same = false;
      });
    }
  }

  Future<void> _changeSame(bool value) async {
    setState(() {
      _same = value;
      if (!value) _punch ??= _install;
    });
    await widget.onSameChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final punchLabel = _same
        ? (_install == null
              ? 'نفس معاد التركيب (لم يُحدد بعد)'
              : widget.formatDate(_install, 'نفس معاد التركيب'))
        : widget.formatDate(_punch, 'حدد معاد التخريم');

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        margin: EdgeInsets.only(top: MediaQuery.of(context).size.height * 0.22),
        decoration: BoxDecoration(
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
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
                                Icons.event_rounded,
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
                                  'مواعيد الشغل',
                                  style: TextStyle(
                                    color: _gold,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  'التخريم والتركيب في يوم واحد أو يومين مختلفين.',
                                  style: TextStyle(color: _muted, fontSize: 11),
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _dateRow(
                        icon: Icons.event_rounded,
                        label: 'موعد التركيب',
                        value: widget.formatDate(_install, 'حدد موعد التركيب'),
                        onTap: _pickInstall,
                      ),
                      const SizedBox(height: 8),
                      _dateRow(
                        icon: Icons.calendar_today_rounded,
                        label: 'موعد التخريم',
                        value: punchLabel,
                        onTap: _pickPunch,
                      ),
                      const SizedBox(height: 10),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _changeSame(!_same),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: _same
                                ? _gold.withValues(alpha: 0.11)
                                : _insetAlt,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _same
                                  ? _gold.withValues(alpha: 0.48)
                                  : _line,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _same
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 17,
                                color: _same ? _gold : _muted,
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  'معاد التخريم هو نفسه معاد التركيب',
                                  style: TextStyle(
                                    color: _text,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                _same ? 'مفعّل' : 'مختلف',
                                style: TextStyle(
                                  color: _same ? _gold : _muted,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'لو التخريم والتركيب مش في نفس اليوم، افتح الخيار ده واختار كل معاد على حدة.',
                        style: TextStyle(color: _muted, fontSize: 10),
                      ),
                      const SizedBox(height: 12),
                      _add3DButton(
                        label: 'تم',
                        icon: Icons.check_rounded,
                        height: 48,
                        fontSize: 14,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateRow({
    required IconData icon,
    required String label,
    required String value,
    required Future<void> Function() onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                _gold.withValues(alpha: 0.12),
                Colors.transparent,
                Color(0xFF05080F).withValues(alpha: 0.22),
              ],
            ),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: _gold.withValues(alpha: 0.26)),
          ),
          child: Row(
            children: [
              _goldFrame(
                _goldIcon3D(icon, size: 16, active: true),
                active: true,
                padding: const EdgeInsets.all(5),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      value,
                      style: TextStyle(
                        color: _gold,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                value == 'حدد موعد التركيب' || value == 'حدد معاد التخريم'
                    ? 'تحديد'
                    : 'تغيير',
                style: TextStyle(
                  color: _gold.withValues(alpha: 0.85),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 3),
              Icon(Icons.chevron_left_rounded, size: 15, color: _muted),
            ],
          ),
        ),
      ),
    );
  }
}
