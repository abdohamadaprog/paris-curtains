import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../../../core/theme/app_palette.dart';
import 'package:flutter/rendering.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/sync_status_service.dart';
import '../../../core/constants/work_stage.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/curtain_category_icon.dart';
import '../../../core/widgets/internal_notes_sheet.dart';
import '../../../core/widgets/sync_status_banner.dart';
import '../../../core/services/telegram_backup_service.dart';
import 'package:paris_curtains/features/clients/invoice/invoice_page.dart';
import '../../auth/admin_auth_service.dart';
import '../data/client_details_repository.dart';
import 'balcony_avez.dart';

part 'balcony_card.dart';
part 'balcony_draw_page.dart';
part 'balcony_quick_edit.dart';
part 'measurement_card_hero.dart';
part 'measurement_card_shell.dart';
part 'measurement_data.dart';
part 'measurement_dates_sheet.dart';
part 'measurement_edit_panel.dart';
part 'measurement_editor.dart';
part 'measurement_editor_fresh.dart';
part 'measurement_header.dart';
part 'measurement_image_page.dart';
part 'measurement_models.dart';
part 'measurement_quick_add.dart';
part 'measurement_quick_edit.dart';
part 'measurement_quick_edit_fresh.dart';
part 'measurement_templates.dart';

/// ============================================================================
/// شاشة مقاسات العميل الفاخرة لتطبيق ستائر باريس — Paris Curtains
/// التصميم المطور النهائي الخالي من أي أخطاء والمتوافق مع جميع إصدارات فلاتر:
/// - متوافق مع كافة إصدارات Flutter (استخدام withOpacity بدلاً من withValues)
/// - كروت مدمجة عالية الكثافة تتسع لـ ٥ مقاسات على شاشة الهاتف
/// - تكبير بانبثاق مرن (Spring Pop Zoom) بلمسة واحدة
/// ============================================================================
class ParisClientMeasurementsPage extends StatefulWidget {
  const ParisClientMeasurementsPage({
    super.key,
    required this.clientId,
    required this.clientName,
    this.phone,
    this.address,
    this.registrationDate,
    this.installationDate,
    this.punchingDate,
  });

  final String clientId;
  final String clientName;
  final String? phone;
  final String? address;
  final DateTime? registrationDate;
  final DateTime? installationDate;
  final DateTime? punchingDate;

  @override
  State<ParisClientMeasurementsPage> createState() =>
      _ParisClientMeasurementsPageState();
}

class _ParisClientMeasurementsPageState
    extends State<ParisClientMeasurementsPage>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _nameController;
  final TextEditingController _notesController = TextEditingController();
  late final TabController _tabs;
  final ScrollController _aptScroll = ScrollController();
  final ScrollController _balcScroll = ScrollController();
  DateTime? _installationDate;
  // null يعني: معاد التخريم هو نفسه معاد التركيب (السلوك الافتراضي).
  DateTime? _punchingDate;

  final List<_Measurement> _measurements = [_Measurement()];
  final List<_Balcony> _balconies = [];
  final List<_DeletedCard> _trash = [];

  bool _saving = false;
  bool _isAutoSaving = false;
  bool _savedSuccess = false;

  /// آخر حفظ اتخزّن على الجهاز بس (مفيش نت) ولسه ماترفعش للسيرفر
  bool _savedLocalOnly = false;
  bool _showTrash = false;
  bool _loaded = false;
  bool _loadFailed = false;

  Map<String, bool> _workSteps = {for (final k in WorkSteps.all) k: false};
  bool _workWaiting = false;

  // لو العميل عدّل حاجة، منبدّلش بياناته ببيانات جاية من السيرفر
  bool _userEdited = false;
  String? _loadedSignature;

  // مؤقت الحفظ التلقائي (Debounce Auto-Save)
  Timer? _autoSaveTimer;

  // منع تداخل/ضياع الحفظ: لو حصل طلب حفظ أثناء تنفيذ حفظ، بنعيد الحفظ بعده.
  bool _saveInFlight = false;
  bool _savePending = false;
  bool _savePendingManual = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.clientName);
    _installationDate = widget.installationDate;
    _punchingDate = widget.punchingDate;
    unawaited(_loadPunchingDate());
    _tabs = TabController(length: 2, vsync: this)
      ..addListener(() {
        if (mounted) setState(() {});
      });
    _loadWorkSteps();
    _loadSavedData();
  }

  @override
  void dispose() {
    // حفظ آخر التعديلات قبل إغلاق الكنترولرز. _performSave تلتقط البيانات
    // بشكل متزامن قبل أول await، وبتتسلسل لو في حفظ جارٍ.
    _autoSaveTimer?.cancel();
    _autoSaveTimer = null;
    if ((_userEdited || _savePending) && _loaded && !_loadFailed) {
      unawaited(_performSave(isAuto: true));
    }
    _tabs.dispose();
    _aptScroll.dispose();
    _balcScroll.dispose();
    _nameController.dispose();
    _notesController.dispose();
    for (final item in _measurements) {
      item.dispose();
    }
    for (final item in _balconies) {
      item.dispose();
    }
    super.dispose();
  }

  String _date(DateTime? value, [String emptyLabel = 'حدد الموعد']) =>
      value == null
      ? emptyLabel
      : _toArabic(
          '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}',
        );

  // ============================================================================
  // فتح الفاتورة (بيفتح على نفس التبويب اللي واقف عليه: شقة / بلكونة)
  // ============================================================================
  // بنضمن حفظ أي تعديلات معلّقة/جارية أولًا عشان الفاتورة تقرأ أحدث البيانات.
  Future<void> _openInvoice() async {
    _autoSaveTimer?.cancel();
    _autoSaveTimer = null;
    try {
      await _flushMeasurementsSave();
    } catch (e) {
      debugPrint('Failed to flush measurements before invoice: $e');
    }
    if (!mounted) return;
    final typed = _nameController.text.trim();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InvoicePage(
          clientId: widget.clientId,
          clientName: typed.isEmpty ? widget.clientName : typed,
          phone: widget.phone,
          address: widget.address,
          startOnBalcony: _tabs.index == 1,
        ),
      ),
    );
  }

  // بتتنادى من ملفات الـ extensions بدل setState مباشرة
  void _rebuild(VoidCallback fn) => setState(fn);

  // ============================================================================
  // صورة المقاسات (مشاركة / حفظ / نسخة على تليجرام)
  // ============================================================================
  void _openMeasurementsImage() {
    final rows = <_MeasurementSheetRow>[];

    for (final m in _measurements) {
      if (!m.enabled) continue;
      final w = _Measurement.toDouble(m.width.text);
      final h = _Measurement.toDouble(m.height.text);
      if (w <= 0 && h <= 0) continue;
      final c = m.calculation;
      final name = m.name.text.trim();
      rows.add(
        _MeasurementSheetRow(
          title: name.isEmpty ? 'شباك' : name,
          lines: [
            'المقاس: ${_fmtAr(w)} × ${_fmtAr(h)} م',
            'الطريقة: ${m.method.label} • السقف: ${m.ceiling.label}',
            if (m.heavyEnabled)
              'قماش ثقيل: ${_fmtAr(c.heavyMeters)} م'
            else
              'قماش ثقيل: بدون',
            if (m.lightLayers > 0) 'قماش خفيف: ${_fmtAr(c.lightMeters)} م',
            if (m.blackoutEnabled) 'بلاك أوت: ${_fmtAr(c.blackoutMeters)} م',
            if (m.heavyEnabled)
              'عجل: ${c.heavyWheelsLabel}'
                  '${m.lightLayers > 0 ? ' • خفيف: ${_toArabic(c.lightWheels)}' : ''}'
                  ' • شريط العجل: ${_fmtAr(c.heavyTapeMeters)} م',
            if (m.heavyEnabled)
              'ارتفاع القص: ${_fmtAr(c.heavyHeight)} م'
                  '${m.lightLayers > 0 ? ' • خفيف: ${_fmtAr(c.lightHeight)} م' : ''}',
            if (m.hasException) m.exceptionSummary,
          ],
        ),
      );
    }

    for (final b in _balconies) {
      if (!b.enabled) continue;
      final name = b.name.text.trim();
      rows.add(
        _MeasurementSheetRow(
          title: name.isEmpty ? 'بلكونة' : name,
          lines: [
            'الأضلاع: ${b.sideList.map(_fmtAr).join(' + ')} م',
            'الارتفاع: ${_fmtAr(_Measurement.toDouble(b.height.text))} م',
            'قماش: ${_fmtAr(b.fabricMeters)} م • كبس: ${_fmtAr(b.tapeMeters)} م',
            'أفيز: ${_toArabic(b.avezCount)} • حلقات: ${_toArabic(b.ringsCount)}',
          ],
        ),
      );
    }

    if (rows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('مفيش مقاسات لسه — ضيف مقاس الأول')),
      );
      return;
    }

    final now = DateTime.now();
    final typed = _nameController.text.trim();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _MeasurementImagePage(
          data: _MeasurementSheetData(
            clientName: typed.isEmpty ? widget.clientName : typed,
            phone: widget.phone,
            date: _toArabic(
              '${now.day.toString().padLeft(2, '0')}/'
              '${now.month.toString().padLeft(2, '0')}/${now.year}',
            ),
            rows: rows,
          ),
        ),
      ),
    );
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// نوتس داخلية للشغل —بتتحفظ مع بيانات العميل ومش بتظهر في أي مشاركة.
  Future<void> _openNotesSheet() async {
    final saved = await showInternalNotesSheet(
      context: context,
      initialNotes: _notesController.text,
    );
    if (saved == null || !mounted) return;
    if (_notesController.text == saved) return;
    setState(() => _notesController.text = saved);
    _triggerAutoSave();
  }

  Future<void> _loadWorkSteps() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('clients')
          .doc(widget.clientId)
          .get(const GetOptions(source: Source.serverAndCache));
      final data = doc.data();
      if (data == null || !mounted) return;
      setState(() {
        _workSteps = WorkSteps.fromDataCompat(data);
        _workWaiting = WorkStage.isCancelled(WorkStage.fromData(data));
        // النوتس داخلية ومخزّنة على مستند العميل نفسه.
        if (data['notes'] is String && !_userEdited) {
          _notesController.text = data['notes'] as String;
        }
      });
    } catch (_) {}
  }

  /// أول مقاس متسجّل = خطوة المقاس مكتملة حتى لو البيانات القديمة ماعندهاهاش.
  Map<String, bool> get _effectiveWorkSteps {
    final steps = Map<String, bool>.from(_workSteps);
    if (_measurements.isNotEmpty) {
      steps[WorkSteps.measured] = true;
    }
    return steps;
  }

  Future<void> _toggleWorkStep(String key) async {
    if (_workWaiting) {
      _showMessage('العميل في الانتظار - رجّعه للتنفيذ الأول');
      return;
    }
    final steps = _effectiveWorkSteps;
    final nextAll = WorkSteps.toggle(key, steps);
    if (!WorkSteps.canToggle(key, steps)) {
      if (key != WorkSteps.measured && !WorkSteps.isMeasured(steps)) {
        _showMessage('لازم تاخد المقاسات الأول');
      } else if (key == WorkSteps.measured && WorkSteps.isMeasured(steps)) {
        _showMessage('شيل الخطوات اللي بعدها الأول قبل إلغاء المقاسات');
      }
      return;
    }
    setState(() => _workSteps = nextAll);
    try {
      await FirebaseFirestore.instance
          .collection('clients')
          .doc(widget.clientId)
          .update(WorkSteps.updateFields(nextAll));
    } catch (_) {
      if (mounted) _showMessage('تعذر حفظ حالة الخطوة');
    }
  }

  Widget _workStepsPanel() {
    final steps = _effectiveWorkSteps;
    final done = WorkSteps.doneCount(steps);
    return Container(
      decoration: BoxDecoration(
        // أسود مع شوية ذهبي بسيط في الأعلى فقط — الجزء السفلي أغمق وأهدى.
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: AppPalette.isDark
              ? const [Color(0xFF191509), Color(0xFF070605), Color(0xFF100D07)]
              : const [Color(0xFF211C10), Color(0xFF0B0A08), Color(0xFF151208)],
          stops: const [0.0, 0.58, 1.0],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(color: _gold.withValues(alpha: 0.10), blurRadius: 12),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _goldIcon3D(
                  Icons.track_changes_rounded,
                  size: 14,
                  active: true,
                ),
                const SizedBox(width: 6),
                Text(
                  'خطوات الشغل',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 7),
                _goldFrame(
                  Text(
                    '${_toArabic(done)}/${_toArabic(WorkSteps.all.length)}',
                    style: TextStyle(
                      color: _cream,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1.5,
                  ),
                  active: true,
                ),
                if (_workWaiting) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.grey.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      'انتظار',
                      style: TextStyle(color: _cream, fontSize: 9),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 7),
            Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  right: 14,
                  left: 14,
                  top: 15,
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          AppPalette.redStrong.withValues(alpha: 0.78),
                          Colors.transparent,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppPalette.redStrong.withValues(alpha: 0.34),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (int i = 0; i < WorkSteps.all.length; i++) ...[
                      if (i > 0)
                        Container(
                          width: 6,
                          height: 2,
                          decoration: BoxDecoration(
                            color: AppPalette.redStrong.withValues(
                              alpha: steps[WorkSteps.all[i - 1]] == true
                                  ? 0.70
                                  : 0.28,
                            ),
                          ),
                        ),
                      Expanded(child: _workStepChip(WorkSteps.all[i])),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _workStepChip(String key) {
    final steps = _effectiveWorkSteps;
    final isDone = steps[key] == true;
    final locked =
        _workWaiting ||
        (key != WorkSteps.measured && !WorkSteps.isMeasured(steps));
    final frameColor = _workStepFrameColor(key, isDone);
    final color = isDone
        ? frameColor
        : locked
        ? _muted
        : _cream;
    final short =
        {
          WorkSteps.measured: 'مقاس',
          WorkSteps.cut: 'قص',
          WorkSteps.sewn: 'خياطة',
          WorkSteps.drilled: 'تخريم',
          WorkSteps.installed: 'تركيب',
        }[key] ??
        WorkSteps.labels[key] ??
        key;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: locked ? null : () => _toggleWorkStep(key),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // البرواز حول الأيقونة فقط — لما الخطوة تتعمل الأيقونة تنور.
            _goldFrame(
              _workStepIcon3D(key, size: 16, active: !locked, done: isDone),
              active: isDone,
              padding: const EdgeInsets.all(4),
              color: frameColor,
            ),
            const SizedBox(height: 3),
            Text(
              short,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight: isDone ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // يعيد البناء عند تغيير الثيم
    return Scaffold(
      backgroundColor: _bg,
      resizeToAvoidBottomInset: true,
      appBar: _buildAppBar(),
      body: Responsive.center(
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: AppPalette.isDark
                  ? const [_luxBg, _luxBg2, _luxBg]
                  : const [Color(0xFFFDFCF8), Color(0xFFF7F1E6)],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const SyncStatusBanner(),
                _measureTabsBar(),
                if (_showTrash)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.35,
                    ),
                    child: SingleChildScrollView(child: _trashPanel()),
                  ),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: _loaded ? 80 : 0),
                          child: _buildBody(),
                        ),
                      ),
                      // شريط الإضافة العايم: فوق الكروت، مش جزء من السكرول.
                      if (_loaded)
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 6,
                          child: _actionDock(),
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

  /// زر هيدر صغير: برواز شفاف مضيء حول الأيقونة فقط بحجم ٢٤ بدل ٤٨.
  Widget _headerIconButton({
    required String tooltip,
    required VoidCallback onPressed,
    required Widget icon,
    bool active = true,
    double size = 34,
    double radius = 10,
  }) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: size,
        height: size,
        child: _goldFrame(
          IconButton(
            tooltip: tooltip,
            onPressed: onPressed,
            icon: icon,
            padding: EdgeInsets.zero,
            constraints: BoxConstraints.tightFor(width: size, height: size),
            visualDensity: VisualDensity.compact,
          ),
          radius: radius,
          active: active,
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      leading: _headerIconButton(
        tooltip: 'رجوع',
        onPressed: () => Navigator.of(context).maybePop(),
        icon: _goldIcon3D(
          Icons.arrow_back_ios_new_rounded,
          size: 11,
          active: true,
        ),
        size: 24,
        radius: 7,
      ),
      leadingWidth: 30,
      backgroundColor: Colors.transparent,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppPalette.isDark
                ? const [_luxSurface2, _luxSurface]
                : const [Color(0xFFFFFFFF), Color(0xFFFBF7EF)],
          ),
        ),
      ),
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      titleSpacing: 10,
      toolbarHeight: 60,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _gold.withValues(alpha: 0.0),
                _gold.withValues(alpha: 0.35),
                _gold.withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'مقاسات العميل',
                  style: TextStyle(
                    color: _gold.withValues(alpha: 0.85),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
                Text(
                  widget.clientName,
                  style: TextStyle(
                    color: _cream,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // مؤشر النتيجة: أيقونة 3D نيون أخضر وبرواز أخضر بدل الذهبي.
          if (_isAutoSaving || _savedSuccess)
            _goldFrame(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isAutoSaving) ...[
                      SizedBox(
                        width: 10,
                        height: 10,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          color: AppPalette.amberStrong,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'جاري الحفظ...',
                        style: TextStyle(
                          color: AppPalette.amberStrong,
                          fontSize: 10,
                        ),
                      ),
                    ] else ...[
                      _savedLocalOnly
                          ? _icon3D(
                              Icons.phone_android_rounded,
                              color: AppPalette.amberStrong,
                              shades: const [
                                Color(0xFFFFE0A3),
                                Color(0xFFF5A623),
                                Color(0xFF8A4B00),
                              ],
                              size: 14,
                              active: true,
                            )
                          : _greenIcon3D(
                              Icons.check_rounded,
                              size: 14,
                              active: true,
                            ),
                      const SizedBox(width: 3),
                      Text(
                        _savedLocalOnly ? 'محفوظ على الجهاز' : 'محفوظ',
                        style: TextStyle(
                          color: _savedLocalOnly
                              ? AppPalette.amberStrong
                              : AppPalette.mint,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              radius: 999,
              active: true,
              color: _savedLocalOnly || _isAutoSaving
                  ? AppPalette.amberStrong
                  : AppPalette.mint,
            ),
        ],
      ),
      actions: [
        _headerIconButton(
          tooltip: 'المواعيد: تخريم / تركيب',
          onPressed: _openDatesSheet,
          icon: _goldIcon3D(Icons.event_rounded, size: 16, active: true),
        ),
        _headerIconButton(
          tooltip: 'نوتس داخلية',
          onPressed: _openNotesSheet,
          icon: _goldIcon3D(
            Icons.sticky_note_2_rounded,
            size: 16,
            active: true,
          ),
        ),
        _headerIconButton(
          tooltip: 'صورة المقاسات',
          onPressed: _openMeasurementsImage,
          icon: _goldIcon3D(Icons.image_rounded, size: 16, active: true),
        ),
        _headerIconButton(
          tooltip: 'المحذوفات',
          onPressed: () => _rebuild(() => _showTrash = !_showTrash),
          icon: Badge(
            isLabelVisible: _trash.isNotEmpty,
            label: Text(_toArabic(_trash.length)),
            child: _showTrash
                ? _goldIcon3D(Icons.close, size: 16, active: true)
                : _trash3DIcon(),
          ),
          active: true,
        ),
        _headerIconButton(
          tooltip: 'حفظ يدوي',
          icon: _saving
              ? SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    color: _gold,
                  ),
                )
              : _goldIcon3D(Icons.save_rounded, size: 16, active: true),
          onPressed: () => _performSave(isAuto: false),
        ),
        const SizedBox(width: 3),
      ],
    );
  }

  Widget _buildBody() {
    if (!_loaded) {
      if (_loadFailed) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: _panel,
                    shape: BoxShape.circle,
                    border: Border.all(color: _line),
                  ),
                  child: Icon(Icons.cloud_off_rounded, color: _muted, size: 34),
                ),
                const SizedBox(height: 14),
                Text(
                  'تعذر تحميل المقاسات',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _text,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'اتأكد من الاتصال بالإنترنت وجرّب تاني',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() => _loadFailed = false);
                    _loadSavedData();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _gold,
                    side: BorderSide(color: _gold.withValues(alpha: 0.45)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text(
                    'إعادة المحاولة',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: _gold, strokeWidth: 2.4),
            const SizedBox(height: 12),
            Text(
              'بنحمّل المقاسات...',
              style: TextStyle(color: _muted, fontSize: 12.5),
            ),
          ],
        ),
      );
    }
    return TabBarView(
      controller: _tabs,
      children: [_apartmentTab(), _balconyTab()],
    );
  }

  // ============================== تبويب الشقة ==============================
  Widget _apartmentTab() {
    return CustomScrollView(
      key: const PageStorageKey<String>('apartment-list'),
      controller: _aptScroll,
      slivers: [
        if (_measurements.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _emptyTab(
              Icons.window_outlined,
              'مفيش مقاسات لسه',
              'ابدأ بإضافة أول مقاس للعميل',
              onAction: _addMeasurement,
              actionLabel: 'إضافة أول مقاس',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            sliver: SliverReorderableList(
              // السحب لإعادة الترتيب متاح من أيقونة السحب بس.
              itemCount: _measurements.length,
              onReorderItem: (oldIndex, newIndex) {
                if (newIndex < 0 || newIndex >= _measurements.length) {
                  return;
                }
                setState(() {
                  final item = _measurements.removeAt(oldIndex);
                  _measurements.insert(newIndex, item);
                });
                _triggerAutoSave();
              },
              itemBuilder: (context, index) =>
                  _measurementCard(_measurements[index], index),
            ),
          ),
        // خطوات الشغل بعد كل المقاسات، وبعدها ملخص المقاسات كسطر أخير.
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: _workStepsPanel(),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 14),
            child: _summaryStrip(),
          ),
        ),
      ],
    );
  }

  // ============================== تبويب البلكونات ==============================
  Widget _balconyTab() {
    return CustomScrollView(
      key: const PageStorageKey<String>('balcony-list'),
      controller: _balcScroll,
      slivers: [
        if (_balconies.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _emptyTab(
              Icons.balcony_rounded,
              'مفيش بلكونات لسه',
              'أضف بلكونة وحدد عدد أضلاعها',
              onAction: () => _addBalcony(),
              actionLabel: 'إضافة بلكونة',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            sliver: SliverList.builder(
              itemCount: _balconies.length,
              itemBuilder: (context, index) => _balconyCard(
                _balconies[index],
                index,
                key: ValueKey('balcony-${_balconies[index].id}'),
              ),
            ),
          ),
        // خطوات الشغل واحدة بس في تبويب الشقة — البلكونة ملهاش لوحة مستقلة.
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 14),
            child: _summaryStrip(),
          ),
        ),
      ],
    );
  }

  Widget _emptyTab(
    IconData icon,
    String text,
    String hint, {
    VoidCallback? onAction,
    String? actionLabel,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: _gold.withValues(alpha: 0.07),
                shape: BoxShape.circle,
                border: Border.all(color: _gold.withValues(alpha: 0.22)),
              ),
              child: Icon(icon, color: _gold, size: 36),
            ),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _text,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 13, height: 1.45),
            ),
            if (onAction != null && actionLabel != null) ...[
              const SizedBox(height: 18),
              _add3DButton(
                label: actionLabel,
                onTap: onAction,
                height: 46,
                fontSize: 14,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
