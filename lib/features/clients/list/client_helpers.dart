part of 'clients_list_page.dart';

extension _ClientHelpers on _ClientsListPageState {
  bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  Color _dialogColor(BuildContext context) =>
      _isDark(context) ? _luxSurface2 : AppColors.background;

  Color _primaryText(BuildContext context) =>
      _isDark(context) ? _luxText : Theme.of(context).colorScheme.onSurface;

  Color _mutedText(BuildContext context) =>
      _isDark(context) ? _luxText2 : Theme.of(context).colorScheme.onSurface.withValues(alpha: .68);

  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: _isDark(context) ? _luxText3 : _mutedText(context)),
    filled: true,
    fillColor: _isDark(context) ? _luxSurface : AppColors.bgCreamy,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: _luxGold.withValues(alpha: 0.18)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: _luxGold.withValues(alpha: 0.18)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: _luxGold.withValues(alpha: 0.55), width: 1.4),
    ),
  );

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  DateTime? _dateFrom(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  String _ar(Object? n) => toArabicDigits(n);

  // آخر 10 أرقام من التليفون للمقارنة (بيتجاهل 0 / +20 / المسافات)
  String _phoneKey(String phone) {
    final d = phone.replaceAll(RegExp(r'[^0-9]'), '');
    return d.length > 10 ? d.substring(d.length - 10) : d;
  }

  // لو الرقم مسجّل لعميل تاني بيرجع اسمه
  String? _duplicatePhoneOwner(String phone, {String? excludeId}) {
    final key = _phoneKey(phone);
    if (key.length < 8) return null;
    for (final d in _allDocs) {
      if (d.id == excludeId) continue;
      final other = (d.data()['phone'] ?? '').toString();
      if (other.isNotEmpty && _phoneKey(other) == key) {
        return (d.data()['name'] ?? 'بدون اسم').toString();
      }
    }
    return null;
  }

  // ===== إجراءات سريعة من الكارت =====
  String _intlPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('20')) return digits;
    return '20${digits.startsWith('0') ? digits.substring(1) : digits}';
  }

  Future<void> _launch(Uri uri) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) _message('تعذر فتح الرابط');
    } catch (_) {
      if (mounted) _message('تعذر فتح الرابط');
    }
  }

  void _call(String phone) => _launch(Uri(scheme: 'tel', path: phone));

  void _whatsapp(String phone, String name) {
    final text = Uri.encodeComponent('السلام عليكم أ/ $name، معاك باريس للستائر');
    _launch(Uri.parse('https://wa.me/${_intlPhone(phone)}?text=$text'));
  }

  void _openMap(String address) {
    _launch(
      Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}',
      ),
    );
  }

  /// اختيار المرحلة من بره الكارت (١..٦).
  /// بنحوّل المرحلة لخطوات مكافئة عشان السطر اللي جوه صفحة المقاسات
  /// يفضل متزامن معاها، وبنكتب work_stage/installation_done للتقارير.
  Future<void> _setStage(_ClientItem c, int stage) async {
    final waiting = WorkStage.isCancelled(stage);
    if (waiting && !c.waiting) {
      final ok = await confirmCancelWork(
        context,
        clientName: c.name,
      );
      if (!ok || !mounted) return;
    }
    final nextSteps = WorkSteps.fromStage(stage, current: c.steps);
    try {
      await c.doc.reference.update(
        WorkSteps.updateFields(nextSteps, waiting: waiting),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      _message(e.code == 'permission-denied'
          ? 'مفيش صلاحية للتعديل'
          : 'تعذر تحديث المرحلة (${e.code})');
    } catch (e) {
      if (mounted) _message('تعذر تحديث المرحلة: $e');
    }
  }
}

const Color _gold = Color(0xFFD8AE65); // spec luxury gold
const Color _luxGold = _gold;
const Color _luxBg = Color(0xFF080D18);
const Color _luxBg2 = Color(0xFF111827);
const Color _luxSurface = Color(0xFF121B2E);
const Color _luxSurface2 = Color(0xFF18233A);
const Color _luxGoldLight = Color(0xFFF4D28A);
const Color _luxGoldMid = Color(0xFFB98B45);
const Color _luxGoldDark = Color(0xFF76552D);
const Color _luxText = Color(0xFFF7F4EE);
const Color _luxText2 = Color(0xFFB9BAC3);
const Color _luxText3 = Color(0xFF858A98);

// مراحل الشغل: المصدر الوحيد في core/constants/work_stage.dart
const Map<int, Color> _stageColors = WorkStage.colors;

int _stageOf(Map<String, dynamic> data) => WorkStage.fromData(data);
