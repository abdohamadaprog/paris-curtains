import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/work_stage.dart';
import '../../../core/services/sync_status_service.dart';
import '../../../core/utils/digits.dart';
import '../../../core/widgets/stage_widgets.dart';
import '../../../core/widgets/sync_status_banner.dart';
import '../../../core/theme/theme_manager.dart';
import '../../auth/login_page.dart';
import '../measurements/paris_client_measurements_page.dart';

part 'client_card.dart';
part 'client_dialog.dart';
part 'client_helpers.dart';

/// بيانات خفيفة لكل عميل (بتتحسب مرة واحدة عند وصول البيانات، مش في كل build)
class _ClientItem {
  _ClientItem({
    required this.doc,
    required this.name,
    required this.searchKey,
    required this.phone,
    required this.address,
    required this.installDate,
    required this.registrationDate,
    required this.done,
    required this.stage,
    required this.createdMs,
  });

  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final String name;
  final String searchKey;
  final String phone;
  final String address;
  final DateTime? installDate;
  final DateTime? registrationDate;
  final bool done;
  final int stage;
  final int createdMs;
}

/// توحيد الاسم للبحث: يتجاهل الهمزات والتشكيل والتاء المربوطة وحالة الحروف
String _normalizeName(String input) {
  return input
      .toLowerCase()
      .replaceAll(RegExp(r'[\u064B-\u0652\u0640]'), '')
      .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// صفحة إدارة العملاء الخاصة بلوحة تحكم باريس للستائر.
/// تستخدم مجموعة Firestore الحالية: clients
class ClientsListPage extends StatefulWidget {
  const ClientsListPage({
    super.key,
    this.initialStage = 0,
    this.autoAdd = false,
    this.initialQuery = '',
  });

  /// يفتح نافذة "إضافة عميل" أول ما الصفحة تفتح (من الزرار العايم في الداشبورد)
  final bool autoAdd;

  /// فلتر مرحلة مبدئي (١-٤) — ٠ يعني كل المراحل
  final int initialStage;

  /// كلمة بحث مبدئية (من بحث الداشبورد) — بتتحط في خانة البحث على طول
  final String initialQuery;

  @override
  State<ClientsListPage> createState() => _ClientsListPageState();
}

class _ClientsListPageState extends State<ClientsListPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  String _search = '';
  int _sortMode = 0; // 0 يدوي • 1 موعد التركيب • 2 الأحدث تسجيلاً • 3 الاسم
  int _stageFilter = 0; // 0 = كل المراحل
  bool _loaded = false;
  bool _accessDenied = false; // Firestore رفض القراءة (مفيش جلسة أدمن)

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _allDocs = const [];
  List<_ClientItem> _items = const [];
  List<_ClientItem> _registered = const []; // مرحلة 1 - مسجل جديد
  List<_ClientItem> _current = const [];    // مراحل 2-4 - قيد التنفيذ/الإعداد
  List<_ClientItem> _finished = const [];   // مرحلة 5
  List<_ClientItem> _waiting = const [];    // مرحلة 6

  // ترتيب يدوي (IDs) محفوظ محليًا
  List<String> _manualOrder = const [];
  static const String _manualOrderKey = 'clients_manual_order_v1';

  /// عدد العملاء في كل دفعة تحميل. الصفحة بتفتح بأول دفعة بس،
  /// وزر "تحميل المزيد" بيجيب اللي بعدها.
  static const int kClientsPageSize = 200;
  int _limit = kClientsPageSize;
  bool _loadingMore = false;
  bool get _hasMore => _allDocs.length >= _limit;

  @override
  void initState() {
    super.initState();
    _stageFilter = widget.initialStage.clamp(0, WorkStage.cancelled);
    _search = widget.initialQuery.trim();
    _searchController.text = _search;
    _tabs = TabController(length: 4, vsync: this);
    _loadManualOrder();
    _loadFromCache();
    _listen();
    // أوفلاين/مفيش كاش: ما نعلّقش على لودر لا نهائي.
    Future.delayed(const Duration(seconds: 4), () {
      if (!mounted || _loaded) return;
      setState(() {
        _loaded = true;
        _loadingMore = false;
      });
    });
    if (widget.autoAdd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _addClient();
      });
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _tabs.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  // ===== الترتيب اليدوي =====
  Future<void> _loadManualOrder() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_manualOrderKey);
      if (!mounted || raw == null) return;
      setState(() {
        _manualOrder = raw;
        if (_loaded) _refilter();
      });
    } catch (_) {}
  }

  Future<void> _saveManualOrder() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_manualOrderKey, _manualOrder);
    } catch (_) {}
  }

  bool get _canManualReorder => _sortMode == 0 && _search.trim().isEmpty;

  void _onReorder(List<_ClientItem> list, int oldIndex, int newIndex) {
    if (!_canManualReorder) return;
    setState(() {
      final ids = list.map((e) => e.doc.id).toList();
      if (newIndex > oldIndex) newIndex -= 1;
      final moved = ids.removeAt(oldIndex);
      ids.insert(newIndex, moved);

      // ادمج الترتيب الجديد داخل الترتيب العام مع الحفاظ على باقي العملاء.
      final merged = <String>[];
      final seen = <String>{};
      for (final id in ids) {
        if (seen.add(id)) merged.add(id);
      }
      for (final id in _manualOrder) {
        if (seen.add(id)) merged.add(id);
      }
      for (final c in _items) {
        if (seen.add(c.doc.id)) merged.add(c.doc.id);
      }
      _manualOrder = merged;
      _refilter();
    });
    _saveManualOrder();
  }

  // ===== تحميل البيانات =====

  /// أول ما الصفحة تفتح: اعرض آخر نسخة محفوظة على الجهاز فورًا،
  /// وبعدها الـ stream بيحدّث من السيرفر.
  Future<void> _loadFromCache() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('clients')
          .limit(_limit)
          .get(const GetOptions(source: Source.cache));
      if (!mounted || _loaded || snap.docs.isEmpty) return;
      _applyDocs(snap.docs);
    } catch (_) {
      // مفيش نسخة محفوظة، عادي — الـ stream هيجيب البيانات.
    }
  }

  /// تحميل دفعة إضافية: بنزوّد الحد ونعيد الاشتراك.
  void _loadMore() {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    _limit += kClientsPageSize;
    _sub?.cancel();
    _listen();
  }

  /// تحميل كل العملاء للبحث فيهم (الصفحة بتحمّل 200 بس في البداية).
  /// بنستخدمها لما بحث المستخدم ميرجّعش نتيجة، عشان ميفضلش فيه عميل
  /// مش ظاهر لمجرد إنه في صفحة تانية.
  Future<void> _searchAllClients() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('clients')
          .limit(3000)
          .get();
      if (!mounted) return;
      _limit = 3000;
      _applyDocs(snap.docs);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      _message('تعذّر تحميل كل العملاء: $e');
    }
  }

  void _listen() {
    _sub = FirebaseFirestore.instance
        .collection('clients')
        .orderBy(FieldPath.documentId)
        .limit(_limit)
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snap) {
            if (!mounted) return;
            // لو فيه كاش السيرفر لسه بيحمّل، نفضّل نحدّث من اللقطات الجاهزة
            // لكن دايمًا نطبّق اللقطة عشان التغييرات المحلية/الأوفلاين تظهر فورًا.
            _applyDocs(snap.docs);
          },
          onError: (Object error) async {
            if (!mounted) return;
            final denied =
                error is FirebaseException && error.code == 'permission-denied';
            var trustedOfflineAdmin = false;
            if (denied) {
              try {
                final prefs = await SharedPreferences.getInstance();
                final be = prefs.getBool('biometric_enabled') ?? false;
                final bu = prefs.getString('biometric_uid');
                final vu = prefs.getString('verified_admin_uid');
                trustedOfflineAdmin =
                    be && bu != null && bu.isNotEmpty && bu == vu;
              } catch (_) {}
            }
            if (!mounted) return;
            setState(() {
              _loaded = true;
              _loadingMore = false;
              // لو أدمن موثّق محليًا وأوفلاين/مفيش جلسة، ما نقفلش الصفحة.
              _accessDenied = denied && !trustedOfflineAdmin;
            });
          },
        );
  }

  void _applyDocs(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    _allDocs = docs;
    _items = docs.map(_toItem).toList();
    setState(() {
      _loaded = true;
      _loadingMore = false;
      _accessDenied = false;
      _refilter();
    });
  }

  _ClientItem _toItem(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final created = data['created_at'];
    final name = (data['name'] ?? 'بدون اسم').toString().trim();
    final stage = _stageOf(data);
    return _ClientItem(
      doc: doc,
      name: name,
      searchKey: _normalizeName(name),
      phone: (data['phone'] ?? '').toString().trim(),
      address: (data['address'] ?? '').toString().trim(),
      installDate: _dateFrom(data['installation_date']),
      registrationDate: _dateFrom(created),
      done: stage == WorkStage.done,
      stage: stage,
      createdMs: created is Timestamp ? created.millisecondsSinceEpoch : 0,
    );
  }

  /// بيفلتر بالاسم ويرتّب ويقسّم لـ (جديد / قيد التنفيذ / تم / انتظار).
  void _refilter() {
    final query = _normalizeName(_search);
    final registered = <_ClientItem>[]; // مرحلة 1: اتسجل ولسه
    final current = <_ClientItem>[];    // مراحل 2-4: قيد التنفيذ
    final finished = <_ClientItem>[];   // مرحلة 5: تم
    final waiting = <_ClientItem>[];    // مرحلة 6: انتظار

    for (final c in _items) {
      if (query.isNotEmpty && !c.searchKey.contains(query)) continue;
      if (_stageFilter != 0 && c.stage != _stageFilter) continue;
      if (WorkStage.isCancelled(c.stage)) {
        waiting.add(c);
      } else if (c.stage == WorkStage.done) {
        finished.add(c);
      } else if (c.stage == WorkStage.started) {
        registered.add(c);
      } else {
        current.add(c);
      }
    }

    int manualIndex(String id) {
      final i = _manualOrder.indexOf(id);
      return i == -1 ? 1 << 30 : i;
    }

    int cmp(_ClientItem a, _ClientItem b, {required bool finishedTab}) {
      if (_sortMode == 0) {
        final mi = manualIndex(a.doc.id).compareTo(manualIndex(b.doc.id));
        if (mi != 0) return mi;
      }
      switch (_sortMode) {
        case 2:
          return b.createdMs.compareTo(a.createdMs);
        case 3:
          return a.name.compareTo(b.name);
        case 1:
        default:
          final ad = a.installDate;
          final bd = b.installDate;
          if (finishedTab) {
            return (bd?.millisecondsSinceEpoch ?? 0)
                .compareTo(ad?.millisecondsSinceEpoch ?? 0);
          }
          if (ad == null && bd == null) return b.createdMs.compareTo(a.createdMs);
          if (ad == null) return 1;
          if (bd == null) return -1;
          final c = ad.compareTo(bd);
          return c != 0 ? c : b.createdMs.compareTo(a.createdMs);
      }
    }

    registered.sort((a, b) => cmp(a, b, finishedTab: false));
    current.sort((a, b) => cmp(a, b, finishedTab: false));
    finished.sort((a, b) => cmp(a, b, finishedTab: true));
    waiting.sort((a, b) => cmp(a, b, finishedTab: false));
    _registered = registered;
    _current = current;
    _finished = finished;
    _waiting = waiting;
  }

  // ===== الواجهة =====

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final bg = dark ? _luxBg : Theme.of(context).scaffoldBackgroundColor;
    return Scaffold(
      backgroundColor: bg,
      body: Container(
        decoration: dark
            ? const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_luxBg, _luxBg2, _luxBg],
                  stops: [0.0, 0.45, 1.0],
                ),
              )
            : null,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildHeader(context),
              Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      _gold.withValues(alpha: dark ? 0.55 : 0.30),
                      _luxGoldLight.withValues(alpha: dark ? 0.35 : 0.20),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              const SyncStatusBanner(),
              _buildTabs(context),
              _buildSearchRow(context),
              _buildStageFilter(context),
              const SizedBox(height: 4),
              Expanded(
                child: !_loaded
                    ? Center(child: CircularProgressIndicator(color: _gold))
                    : _accessDenied
                        ? _buildAccessDenied(context)
                        : TabBarView(
                            controller: _tabs,
                            children: [
                              _clientList(_registered, tab: 0),
                              _clientList(_current, tab: 1),
                              _clientList(_finished, tab: 2),
                              _clientList(_waiting, tab: 3),
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Container(
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [_luxGoldLight, _gold, _luxGoldMid],
              ),
              border: Border.all(color: _luxGoldLight.withValues(alpha: 0.55)),
              boxShadow: [
                BoxShadow(color: _gold.withValues(alpha: 0.30), blurRadius: 20, offset: const Offset(0, 8)),
                BoxShadow(color: Colors.black.withValues(alpha: dark ? 0.28 : 0.12), blurRadius: 12, offset: const Offset(0, 4)),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: _addClient,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.person_add_alt_1_rounded, color: Color(0xFF1A1408), size: 22),
                    SizedBox(width: 10),
                    Text(
                      'إضافة عميل',
                      style: TextStyle(
                        color: Color(0xFF1A1408),
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final dark = _isDark(context);
    return SizedBox(
      height: 132,
      child: Stack(
        children: [
          // ستارة زخرفية فاخرة في الخلفية (أعلى اليمين واليسار)
          PositionedDirectional(
            end: -20,
            top: -12,
            child: IgnorePointer(
              child: Opacity(
                opacity: dark ? 0.35 : 0.15,
                child: Container(
                  width: 180,
                  height: 110,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFE8C977), Color(0xFFB98B45), Colors.transparent],
                    ),
                    borderRadius: BorderRadiusDirectional.only(bottomStart: Radius.circular(90)),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Text(
                            'العملاء',
                            style: TextStyle(
                              color: dark ? _luxText : _luxGoldDark,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.groups_rounded, color: _gold, size: 24),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'إدارة ومتابعة العملاء',
                        style: TextStyle(
                          color: dark ? _luxText2 : _mutedText(context),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                // لوغو باريس الفاخر يمين (RTL)
                Container(
                  width: 62,
                  height: 62,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [_luxGoldLight, _gold, _luxGoldDark],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    boxShadow: [
                      BoxShadow(color: _gold.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dark ? _luxBg : Colors.white,
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.curtains, color: _gold, size: 26),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchRow(BuildContext context) {
    final dark = _isDark(context);
    final hasCustomSort = _sortMode != 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              focusNode: _searchFocusNode,
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (value) => setState(() {
                _search = value;
                _refilter();
              }),
              style: TextStyle(color: dark ? _luxText : _primaryText(context), fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: 'ابحث باسم العميل...',
                hintStyle: TextStyle(color: dark ? _luxText3 : _mutedText(context), fontWeight: FontWeight.w500),
                filled: true,
                fillColor: dark ? _luxSurface.withValues(alpha: 0.85) : Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
                prefixIcon: const Icon(Icons.search_rounded, color: _gold, size: 22),
                suffixIcon: _search.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'مسح البحث',
                        icon: Icon(Icons.close_rounded, color: dark ? _luxText3 : _mutedText(context)),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _search = '';
                            _refilter();
                          });
                        },
                      ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: _gold.withValues(alpha: dark ? 0.20 : 0.16)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: _gold.withValues(alpha: 0.60), width: 1.4),
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          PopupMenuButton<int>(
            tooltip: 'ترتيب العملاء',
            color: _dialogColor(context),
            initialValue: _sortMode,
            onSelected: (v) => setState(() {
              _sortMode = v;
              _refilter();
            }),
            itemBuilder: (_) => [
              for (final entry in const {
                0: 'ترتيبي اليدوي',
                1: 'حسب موعد التركيب',
                2: 'الأحدث تسجيلاً',
                3: 'الاسم (أ - ي)',
              }.entries)
                PopupMenuItem<int>(
                  value: entry.key,
                  child: Text(
                    entry.value,
                    style: TextStyle(
                      color: entry.key == _sortMode ? _gold : _primaryText(context),
                      fontWeight: entry.key == _sortMode ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
            ],
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasCustomSort ? _gold.withValues(alpha: dark ? 0.16 : 0.12) : (dark ? _luxSurface.withValues(alpha: 0.85) : Colors.white),
                border: Border.all(color: hasCustomSort ? _gold.withValues(alpha: 0.50) : _gold.withValues(alpha: dark ? 0.20 : 0.16)),
              ),
              child: Icon(Icons.tune_rounded, color: _gold.withValues(alpha: hasCustomSort ? 1 : 0.85)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs(BuildContext context) {
    final dark = _isDark(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: AnimatedBuilder(
        animation: _tabs.animation!,
        builder: (context, _) {
          final currentTab = _tabs.index;
          return Row(
            children: [
              Expanded(child: _mainStageButton(0, 'جديد', Icons.calendar_month_rounded, const Color(0xFF31BCEB), currentTab == 0)),
              const SizedBox(width: 8),
              Expanded(child: _mainStageButton(1, 'تنفيذ', Icons.check_rounded, const Color(0xFF42D6A0), currentTab == 1)),
              const SizedBox(width: 8),
              Expanded(child: _mainStageButton(2, 'تم', Icons.access_time_rounded, const Color(0xFFD2AAA6), currentTab == 2)),
              const SizedBox(width: 8),
              Expanded(child: _mainStageButton(3, 'انتظار', Icons.info_outline_rounded, const Color(0xFF9AA5B5), currentTab == 3)),
            ],
          );
        },
      ),
    );
  }

  Widget _mainStageButton(int index, String title, IconData icon, Color color, bool selected) {
    final dark = _isDark(context);
    final count = index == 0
        ? _registered.length
        : index == 1
            ? _current.length
            : index == 2
                ? _finished.length
                : _waiting.length;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _tabs.animateTo(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: selected
                ? const LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [_luxGoldLight, _gold, _luxGoldMid],
                  )
                : null,
            color: selected
                ? null
                : (dark ? _luxSurface.withValues(alpha: 0.85) : Colors.white),
            border: Border.all(
              color: selected ? _luxGoldLight : _gold.withValues(alpha: dark ? 0.28 : 0.20),
              width: selected ? 1.5 : 1,
            ),
            boxShadow: selected
                ? [BoxShadow(color: _gold.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? const Color(0xFF1A1408) : color,
              ),
              const SizedBox(width: 4),
              Text(
                title,
                style: TextStyle(
                  color: selected ? const Color(0xFF1A1408) : (dark ? _luxText : const Color(0xFF1F2937)),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: selected ? Colors.black.withValues(alpha: 0.12) : color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _ar(count),
                  style: TextStyle(
                    color: selected ? const Color(0xFF1A1408) : color,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// فلتر المراحل: الكل + كل مراحل الشغل بالألوان والعدد
  Widget _buildStageFilter(BuildContext context) {
    final dark = _isDark(context);
    final counts = {for (final s in WorkStage.all) s: 0};
    final query = _normalizeName(_search);
    var total = 0;
    for (final c in _items) {
      if (query.isNotEmpty && !c.searchKey.contains(query)) continue;
      counts[c.stage] = (counts[c.stage] ?? 0) + 1;
      total++;
    }

    Widget chip({
      required bool selected,
      required Color color,
      required String label,
      required VoidCallback onTap,
      bool showDot = true,
    }) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? _gold.withValues(alpha: dark ? 0.16 : 0.12)
                  : (dark ? _luxSurface.withValues(alpha: 0.65) : Colors.white.withValues(alpha: 0.8)),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? _gold.withValues(alpha: 0.55) : color.withValues(alpha: dark ? 0.22 : 0.18),
                width: selected ? 1.3 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showDot) ...[
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle, boxShadow: [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 6)]),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? _luxGoldLight : (dark ? _luxText2 : const Color(0xFF475569)),
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
        children: [
          chip(
            selected: _stageFilter == 0,
            color: _gold,
            showDot: false,
            label: 'الكل (${_ar(total)})',
            onTap: () => setState(() {
              _stageFilter = 0;
              _refilter();
            }),
          ),
          for (final stage in WorkStage.all)
            chip(
              selected: _stageFilter == stage,
              color: _stageColors[stage]!,
              label: '${WorkStage.shortLabels[stage] ?? ''} ${_ar(counts[stage])}',
              onTap: () {
                setState(() {
                  _stageFilter = _stageFilter == stage ? 0 : stage;
                  _refilter();
                });
                final sf = _stageFilter;
                if (sf == WorkStage.started) _tabs.animateTo(0);
                if (sf == WorkStage.preparing || sf == WorkStage.sewn || sf == WorkStage.drilled) _tabs.animateTo(1);
                if (sf == WorkStage.done) _tabs.animateTo(2);
                if (sf == WorkStage.cancelled) _tabs.animateTo(3);
              },
            ),
        ],
      ),
    );
  }

  /// الجلسة انتهت أو الحساب مش أدمن: رسالة واضحة وزرار للدخول
  Widget _buildAccessDenied(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 52,
              color: _mutedText(context),
            ),
            const SizedBox(height: 12),
            Text(
              'مفيش صلاحية لعرض العملاء',
              style: TextStyle(
                color: _primaryText(context),
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'الجلسة انتهت أو الحساب مش أدمن. سجّل دخول بحساب الأدمن.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _mutedText(context), fontSize: 13),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(builder: (_) => const LoginPage()),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: Colors.black,
              ),
              icon: const Icon(Icons.login_rounded),
              label: const Text(
                'تسجيل الدخول',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
