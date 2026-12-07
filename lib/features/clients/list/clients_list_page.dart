import 'dart:async';
import 'dart:ui' as ui;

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
import '../../../core/utils/responsive.dart';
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
    required this.steps,
    required this.waiting,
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
  final Map<String, bool> steps;
  final bool waiting;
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

class _ClientsListPageState extends State<ClientsListPage> {
  late final PageController _pageController;
  // بنقرأ موضع التاب من ScrollNotification مش من PageController.page،
  // عشان ما نقعش في assert لما PageView يتعمل rebuild وهو متصل بالكنترولر.
  final ValueNotifier<double> _pagePos = ValueNotifier<double>(0);
  int _tab = 0;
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
  List<_ClientItem> _registered = const []; // مقاسات فقط — لسه الشغل ما بدأش
  List<_ClientItem> _current = const []; // شغل — بدأ التحضير/التنفيذ
  List<_ClientItem> _finished = const []; // تم — اتركّب وخلص
  List<_ClientItem> _waiting = const []; // انتظار — الشغل اتلغى/اتأجل
  // نتائج البحث بتعرض في قائمة واحدة لكل الأقسام، مش موزّعة على التابات.
  List<_ClientItem> _searched = const [];

  // ترتيب يدوي (IDs) محفوظ محليًا
  List<String> _manualOrder = const [];
  static const String _manualOrderKey = 'clients_manual_order_v1';

  /// ارتفاع شريط الأدوات المثبّت: التابات (٦٢) + صف البحث (٦٢)
  /// + ١px لخط الفاصل + ١px سماحية عشان مايحصلش Overflow.
  static const double _kClientsToolsHeight = 126;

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
    _tab = _tabIndexForStage(_stageFilter);
    _pageController = PageController(initialPage: _tab);
    _pagePos.value = _tab.toDouble();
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
    _pageController.dispose();
    _pagePos.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  /// الترتيب الجديد: شغل ← مقاسات ← تم ← انتظار.
  int _tabIndexForStage(int stage) {
    switch (stage) {
      case WorkStage.started:
        return 1;
      case WorkStage.preparing:
      case WorkStage.sewn:
      case WorkStage.drilled:
        return 0;
      case WorkStage.done:
        return 2;
      case WorkStage.cancelled:
        return 3;
      default:
        return 0;
    }
  }

  List<_ClientItem> _itemsForTab(int index) {
    if (index == 0) return _current;
    if (index == 1) return _registered;
    if (index == 2) return _finished;
    return _waiting;
  }

  /// مقاسات بس: اتاخدت المقاسات ولسه أي خطوة تانية ما بدأتش.
  bool _isMeasurementsOnly(_ClientItem c) {
    // المرحلة القديمة ١ كانت تعني "بدأنا الشغل" (المقاسات اتاخدت).
    if (c.stage == WorkStage.started) return true;
    return WorkSteps.isMeasured(c.steps) && WorkSteps.doneCount(c.steps) <= 1;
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
    final steps = WorkSteps.fromDataCompat(data);
    final waiting = WorkStage.isCancelled(stage);
    final derivedStage = waiting
        ? WorkStage.cancelled
        : WorkSteps.deriveStage(steps);
    return _ClientItem(
      doc: doc,
      name: name,
      searchKey: _normalizeName(name),
      phone: (data['phone'] ?? '').toString().trim(),
      address: (data['address'] ?? '').toString().trim(),
      installDate: _dateFrom(data['installation_date']),
      registrationDate: _dateFrom(created),
      done: derivedStage == WorkStage.done,
      stage: derivedStage,
      createdMs: created is Timestamp ? created.millisecondsSinceEpoch : 0,
      steps: steps,
      waiting: waiting,
    );
  }

  /// بيفلتر بالاسم ويرتّب ويقسّم لـ (شغل / مقاسات / تم / انتظار).
  void _refilter() {
    final query = _normalizeName(_search);
    final registered = <_ClientItem>[]; // مقاسات اتاخدت ولسه الشغل ما بدأش
    final current = <_ClientItem>[]; // بدأ التحضير ولسه التركيب
    final finished = <_ClientItem>[]; // التركيب خلص
    final waiting = <_ClientItem>[]; // انتظار/ملغي
    final searched = <_ClientItem>[]; // كل النتائج في قائمة واحدة

    for (final c in _items) {
      if (query.isNotEmpty && !c.searchKey.contains(query)) continue;
      if (_stageFilter == -1) {
        if (!(c.stage == WorkStage.preparing ||
            c.stage == WorkStage.sewn ||
            c.stage == WorkStage.drilled))
          continue;
      } else if (_stageFilter != 0 && c.stage != _stageFilter) {
        continue;
      }
      // البحث بيجمع كل الأقسام في قائمة واحدة قبل التقسيم.
      searched.add(c);
      if (c.waiting) {
        waiting.add(c);
      } else if (WorkSteps.isDone(c.steps)) {
        finished.add(c);
      } else if (_isMeasurementsOnly(c)) {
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
            return (bd?.millisecondsSinceEpoch ?? 0).compareTo(
              ad?.millisecondsSinceEpoch ?? 0,
            );
          }
          if (ad == null && bd == null)
            return b.createdMs.compareTo(a.createdMs);
          if (ad == null) return 1;
          if (bd == null) return -1;
          final c = ad.compareTo(bd);
          return c != 0 ? c : b.createdMs.compareTo(a.createdMs);
      }
    }

    searched.sort((a, b) => cmp(a, b, finishedTab: false));
    registered.sort((a, b) => cmp(a, b, finishedTab: false));
    current.sort((a, b) => cmp(a, b, finishedTab: false));
    finished.sort((a, b) => cmp(a, b, finishedTab: true));
    waiting.sort((a, b) => cmp(a, b, finishedTab: false));
    _searched = searched;
    _registered = registered;
    _current = current;
    _finished = finished;
    _waiting = waiting;
  }

  // ===== الواجهة =====

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final searching = _search.trim().isNotEmpty;
    final bg = dark ? _luxBg : Theme.of(context).scaffoldBackgroundColor;
    return Scaffold(
      backgroundColor: bg,
      body: Responsive.center(
        Container(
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
            child: NestedScrollView(
              physics: const ClampingScrollPhysics(),
              // الهيدر بيسكرول مع القايمة، والتابات + البحث بس هما اللي
              // بيفضلوا مثبتين فوق عشان التنقل يبقى سهل وأنت في نص القايمة.
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                SliverToBoxAdapter(child: _buildHeader(context)),
                SliverToBoxAdapter(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.fromLTRB(20, 0, 20, 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          _gold.withValues(alpha: dark ? 0.25 : 0.15),
                          _luxGoldLight.withValues(alpha: dark ? 0.85 : 0.55),
                          _gold.withValues(alpha: dark ? 0.25 : 0.15),
                          Colors.transparent,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _gold.withValues(alpha: dark ? 0.25 : 0.12),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SyncStatusBanner()),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _ClientsToolsHeader(
                    height: _kClientsToolsHeight,
                    child: _buildPinnedTools(
                      context,
                      dark: dark,
                      searching: searching,
                    ),
                  ),
                ),
              ],
              body: _accessDenied
                  ? CustomScrollView(
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _buildAccessDenied(context),
                        ),
                      ],
                    )
                  : searching
                  ? NotificationListener<ScrollNotification>(
                      onNotification: _handleAutoLoadMore,
                      child: CustomScrollView(
                        key: const ValueKey('clients-search-all'),
                        slivers: _clientSlivers(_searched, tab: 0),
                      ),
                    )
                  : NotificationListener<ScrollNotification>(
                      onNotification: _handleTabScroll,
                      child: PageView.builder(
                        controller: _pageController,
                        // في RTL الـ PageView الافتراضي بيقدّم بسحب اليمين،
                        // وده اللي كان حاسس إنه معكوس. reverse بيخلي السحب
                        // لليسار هو اللي بينقل للتاب اللي على الشمال.
                        reverse: true,
                        itemCount: 4,
                        onPageChanged: (index) {
                          if (_tab != index && mounted) {
                            setState(() => _tab = index);
                          }
                        },
                        itemBuilder: (context, index) {
                          return NotificationListener<ScrollNotification>(
                            onNotification: _handleAutoLoadMore,
                            child: CustomScrollView(
                              key: ValueKey('clients-tab-$index'),
                              slivers: _clientSlivers(
                                _itemsForTab(index),
                                tab: index,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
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
                BoxShadow(
                  color: _gold.withValues(alpha: 0.30),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.28 : 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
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
                    Icon(
                      Icons.person_add_alt_1_rounded,
                      color: Color(0xFF1A1408),
                      size: 22,
                    ),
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

  /// تحديث مؤشر التابات من سحب الـ PageView الأفقي بس.
  bool _handleTabScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.horizontal) return false;
    if (notification is! ScrollUpdateNotification &&
        notification is! ScrollEndNotification) {
      return false;
    }
    final viewport = notification.metrics.viewportDimension;
    if (viewport <= 0) return false;
    final pos = (notification.metrics.pixels / viewport)
        .clamp(0.0, 3.0)
        .toDouble();
    if ((_pagePos.value - pos).abs() > 0.001) {
      _pagePos.value = pos;
    }
    return false;
  }

  /// لما تقرّب من آخر القايمة بنجيب الدفعة اللي بعدها لوحدنا،
  /// عشان العملاء الكتير ما يطلبوش منك تدوس "تحميل المزيد" كل شوية.
  bool _handleAutoLoadMore(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification &&
        notification.metrics.axis == Axis.vertical &&
        notification.metrics.extentAfter < 700 &&
        _loaded &&
        _hasMore &&
        !_loadingMore) {
      _loadMore();
    }
    return false;
  }

  /// شريط التابات + البحث المثبّت أثناء السكرول.
  Widget _buildPinnedTools(
    BuildContext context, {
    required bool dark,
    required bool searching,
  }) {
    return Container(
      color: dark
          ? const Color(0xFF0B1220)
          : Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: _gold.withValues(alpha: dark ? 0.16 : 0.12),
                ),
              ),
            ),
            child: searching
                ? _buildSearchSummary(context)
                : _buildTabs(context),
          ),
          _buildSearchRow(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final dark = _isDark(context);
    return SizedBox(
      height: 138,
      child: Stack(
        children: [
          // ستارة زخرفية منسدلة - الزاوية العلوية اليسرى
          PositionedDirectional(
            start: -10,
            top: -20,
            child: IgnorePointer(
              child: Opacity(
                opacity: dark ? 0.55 : 0.22,
                child: Container(
                  width: 170,
                  height: 150,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFFF1D39A).withValues(alpha: 0.95),
                        const Color(0xFFC79A52).withValues(alpha: 0.65),
                        const Color(0xFF8B6914).withValues(alpha: 0.18),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.35, 0.7, 1.0],
                    ),
                    borderRadius: const BorderRadiusDirectional.only(
                      bottomEnd: Radius.elliptical(120, 140),
                    ),
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 18,
            top: -10,
            child: IgnorePointer(
              child: Opacity(
                opacity: dark ? 0.22 : 0.10,
                child: Container(
                  width: 70,
                  height: 130,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFFF4D28A).withValues(alpha: 0.9),
                        Colors.transparent,
                      ],
                    ),
                    borderRadius: const BorderRadiusDirectional.only(
                      bottomEnd: Radius.elliptical(50, 120),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // زر الثيم الصغير - وظيفة محفوظة
          PositionedDirectional(
            start: 8,
            top: 8,
            child: IconButton(
              tooltip: dark ? 'الوضع الفاتح' : 'الوضع الداكن',
              onPressed: () => themeManager.toggleTheme(),
              icon: Icon(
                dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                size: 18,
                color: _gold.withValues(alpha: 0.75),
              ),
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: const Size(32, 32),
                padding: EdgeInsets.zero,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                'العملاء',
                                style: TextStyle(
                                  color: _gold,
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                  height: 1.0,
                                  shadows: [
                                    Shadow(
                                      color: _gold.withValues(alpha: 0.25),
                                      blurRadius: 12,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Icon(Icons.groups_rounded, color: _gold, size: 24),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'إدارة ومتابعة العملاء',
                          style: TextStyle(
                            color: dark
                                ? _luxText.withValues(alpha: 0.92)
                                : const Color(0xFF475569),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // لوغو باريس - أكبر وأوضح
                Container(
                  width: 74,
                  height: 74,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [_luxGoldLight, _gold, _luxGoldDark],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _gold.withValues(alpha: 0.38),
                        blurRadius: 18,
                        offset: const Offset(0, 4),
                      ),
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
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.curtains, color: _gold, size: 30),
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
    return SizedBox(
      height: 62,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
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
                style: TextStyle(
                  color: dark ? _luxText : _primaryText(context),
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم العميل...',
                  isDense: true,
                  hintStyle: TextStyle(
                    color: dark ? _luxText3 : _mutedText(context),
                    fontWeight: FontWeight.w500,
                  ),
                  filled: true,
                  fillColor: dark
                      ? _luxSurface.withValues(alpha: 0.85)
                      : Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: _gold,
                    size: 22,
                  ),
                  suffixIcon: _search.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'مسح البحث',
                          icon: Icon(
                            Icons.close_rounded,
                            color: dark ? _luxText3 : _mutedText(context),
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _search = '';
                              _refilter();
                            });
                          },
                        ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(
                      color: _gold.withValues(alpha: dark ? 0.20 : 0.16),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(
                      color: _gold.withValues(alpha: 0.60),
                      width: 1.4,
                    ),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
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
                        color: entry.key == _sortMode
                            ? _gold
                            : _primaryText(context),
                        fontWeight: entry.key == _sortMode
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
              ],
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasCustomSort
                      ? _gold.withValues(alpha: dark ? 0.16 : 0.12)
                      : (dark
                            ? _luxSurface.withValues(alpha: 0.85)
                            : Colors.white),
                  border: Border.all(
                    color: hasCustomSort
                        ? _gold.withValues(alpha: 0.50)
                        : _gold.withValues(alpha: dark ? 0.20 : 0.16),
                  ),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  color: _gold.withValues(alpha: hasCustomSort ? 1 : 0.85),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// وقت البحث بنعرض قائمة واحدة لكل الأقسام بدل التابات.
  Widget _buildSearchSummary(BuildContext context) {
    final dark = _isDark(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: dark
                ? [const Color(0xFF1B263A), const Color(0xFF111A2A)]
                : [Colors.white, const Color(0xFFFBF7EF)],
          ),
          border: Border.all(
            color: _gold.withValues(alpha: dark ? 0.35 : 0.22),
          ),
        ),
        child: Row(
          textDirection: ui.TextDirection.rtl,
          children: [
            Icon(Icons.manage_search_rounded, color: _gold, size: 18),
            const SizedBox(width: 8),
            Text(
              'نتائج البحث في كل الأقسام',
              style: TextStyle(
                color: dark ? _luxText : const Color(0xFF1F2937),
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _gold.withValues(alpha: dark ? 0.16 : 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${_ar(_searched.length)} عميل',
                style: TextStyle(
                  color: dark ? _luxGoldLight : _luxGoldMid,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs(BuildContext context) {
    const gap = 8.0;
    return AnimatedBuilder(
      animation: _pagePos,
      builder: (context, _) {
        final dark = _isDark(context);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final seg = (constraints.maxWidth - gap * 3) / 4;
              final page = _pagePos.value.clamp(0.0, 3.0);
              final frac = (page - page.floor()).clamp(0.0, 1.0);
              // ١ على الحرف و٠ في نص الانتقال → حركة تشبه قطرة مية.
              final droplet = (1 - (frac - 0.5).abs() * 2).clamp(0.0, 1.0);
              final left = (constraints.maxWidth - seg - page * (seg + gap))
                  .clamp(0.0, constraints.maxWidth - seg);

              return SizedBox(
                height: 52,
                child: Stack(
                  children: [
                    Positioned(
                      left: left,
                      top: 3,
                      width: seg,
                      height: 46,
                      child: IgnorePointer(
                        child: Transform.scale(
                          scale: 0.965 + 0.035 * droplet,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              14 + 8 * droplet,
                            ),
                            // من غير BackdropFilter: على بعض أجهزة Xiaomi/Impeller
                            // الـ blur كان بيرسم مربع كبير أثناء حركة التابات.
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                  colors: [
                                    const Color(
                                      0xFFFFF3D2,
                                    ).withValues(alpha: dark ? 0.82 : 0.92),
                                    _gold.withValues(alpha: dark ? 0.60 : 0.55),
                                    _luxGoldMid.withValues(
                                      alpha: dark ? 0.48 : 0.42,
                                    ),
                                  ],
                                ),
                                border: Border.all(
                                  color: const Color(
                                    0xFFFFE9B8,
                                  ).withValues(alpha: dark ? 0.85 : 0.95),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _gold.withValues(alpha: 0.28),
                                    blurRadius: 16,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Directionality(
                        textDirection: ui.TextDirection.rtl,
                        child: Row(
                          children: [
                            Expanded(
                              child: _mainStageButton(
                                0,
                                'شغل',
                                Icons.work_outline_rounded,
                                const Color(0xFF31BCEB),
                                page.round() == 0,
                              ),
                            ),
                            const SizedBox(width: gap),
                            Expanded(
                              child: _mainStageButton(
                                1,
                                'مقاسات',
                                Icons.straighten_rounded,
                                const Color(0xFFD8AE65),
                                page.round() == 1,
                              ),
                            ),
                            const SizedBox(width: gap),
                            Expanded(
                              child: _mainStageButton(
                                2,
                                'تم',
                                Icons.check_circle_outline_rounded,
                                const Color(0xFF42D6A0),
                                page.round() == 2,
                              ),
                            ),
                            const SizedBox(width: gap),
                            Expanded(
                              child: _mainStageButton(
                                3,
                                'انتظار',
                                Icons.info_outline_rounded,
                                const Color(0xFF9AA5B5),
                                page.round() == 3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _mainStageButton(
    int index,
    String title,
    IconData icon,
    Color color,
    bool selected,
  ) {
    final dark = _isDark(context);
    final count = _itemsForTab(index).length;
    // العدد المحمّل بس؛ لو فيه عملاء لسه مش محمّلين بنحط + عشان الرقم ما يضلّلش.
    final countLabel = '${_ar(count)}${_hasMore ? '+' : ''}';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _pageController.animateToPage(
          index,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            // المختار شفاف عشان مؤشر الـ liquid glass يظهر من تحته.
            color: selected
                ? Colors.transparent
                : (dark ? _luxSurface.withValues(alpha: 0.85) : Colors.white),
            border: Border.all(
              color: selected
                  ? _luxGoldLight.withValues(alpha: 0.75)
                  : _gold.withValues(alpha: dark ? 0.28 : 0.20),
              width: selected ? 1.2 : 1,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: selected ? const Color(0xFF1A1408) : color,
                ),
                const SizedBox(width: 3),
                Text(
                  title,
                  maxLines: 1,
                  style: TextStyle(
                    color: selected
                        ? const Color(0xFF1A1408)
                        : (dark ? _luxText : const Color(0xFF1F2937)),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.black.withValues(alpha: 0.12)
                        : color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    countLabel,
                    style: TextStyle(
                      color: selected ? const Color(0xFF1A1408) : color,
                      fontSize: 11.5,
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

  /// فلتر المراحل: الكل + كل مراحل الشغل بالألوان والعدد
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

/// الهيدر المثبّت (التابات + البحث) اللي بيفضل فوق وقت السكرول.
class _ClientsToolsHeader extends SliverPersistentHeaderDelegate {
  _ClientsToolsHeader({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox(height: height, child: child);
  }

  @override
  bool shouldRebuild(covariant _ClientsToolsHeader oldDelegate) =>
      oldDelegate.height != height || oldDelegate.child != child;
}
