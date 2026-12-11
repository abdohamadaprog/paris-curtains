import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/digits.dart';
import '../../../core/utils/gallery_flags.dart';
import '../../../core/widgets/curtain_category_icon.dart';
import '../../../core/widgets/paris_footer.dart';
import '../../admin/data/gallery_options.dart';
import '../widgets/app_image_viewer.dart';
import '../widgets/gallery_widgets.dart';
import '../widgets/home_sections.dart';
import '../widgets/home_skeleton.dart';
import 'accessories_gallery_page.dart';
import 'full_gallery_page.dart';

/// صفحة الهوم اللي بيشوفها العميل.
///
/// الأولوية هنا للصور: بانر صغير في الأول، شريط أقسام، وبعدها الأعمال
/// على طول في شبكة متدرّجة. كل كارت مكتوب عليه القماش الثقيل والخفيف
/// عشان العميل يعرف الخامة، والفلتر مقسوم ثقيل/خفيف وبالأكثر استخدامًا.
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  static const String _all = GalleryOptions.all;

  static const String _accessoriesChip = '__accessories__';

  /// أقسام المعرض اللي فوق (تشمل الإكسسوارات بشكل بارز للعميل).
  static const List<String> _curtainCategories = [
    _all,
    'ويفي',
    'دابل ويفي',
    'حلقات كبس ومواسير',
    'بلتكانة',
    _accessoriesChip,
  ];

  String _selectedCategory = _all;
  final Set<String> _fabricFilters = <String>{};

  // --- البانر الإعلاني (بيتظبط من لوحة الإدارة) ---
  List<String> _bannerImages = const [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _promoSub;
  final PageController _bannerController = PageController();
  Timer? _bannerTimer;
  int _bannerIndex = 0;
  bool _galleryTimedOut = false;
  Timer? _galleryLoadTimer;

  /// عدد صور الصفحة الرئيسية — بيتظبط من لوحة الإدارة
  /// (Firestore: public_config/home → featured_count).
  int _homeCount = 25;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _homeConfigSub;

  // اشتراك واحد ثابت (لو اتعمل جوه build، كل setState كان بيعيد الاشتراك).
  late Stream<QuerySnapshot<Map<String, dynamic>>> _galleryStream =
      _newGalleryStream();

  Stream<QuerySnapshot<Map<String, dynamic>>> _newGalleryStream() =>
      FirebaseFirestore.instance.collection('gallery_images').snapshots();

  @override
  void initState() {
    super.initState();
    // أوفلاين/مفيش كاش: ما نعلّقش على سكلتون لا نهائي.
    _galleryLoadTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted || _galleryTimedOut) return;
      setState(() => _galleryTimedOut = true);
    });
    _promoSub = FirebaseFirestore.instance
        .collection('promo_images')
        .snapshots()
        .listen((snapshot) {
          final docs = [...snapshot.docs];
          docs.sort((a, b) {
            final ao = a.data()['sort_order'] ?? 0;
            final bo = b.data()['sort_order'] ?? 0;
            return (ao as num).compareTo(bo as num);
          });
          final urls = docs
              .map((doc) => (doc.data()['url'] ?? '').toString().trim())
              .where((url) => url.isNotEmpty)
              .toList();
          if (!mounted) return;
          setState(() => _bannerImages = urls);
          _restartBannerTimer();
        });

    // عدد الصور المطلوبة في الرئيسية (إعداد عام يقرأه كل الزوار).
    _homeConfigSub = FirebaseFirestore.instance
        .collection('public_config')
        .doc('home')
        .snapshots()
        .listen((snap) {
          final raw = snap.data()?['featured_count'];
          final count = raw is num ? raw.toInt() : 25;
          if (!mounted) return;
          setState(() => _homeCount = count.clamp(4, 60));
        });
  }

  void _restartBannerTimer() {
    _bannerTimer?.cancel();
    if (_bannerImages.length <= 1) return;
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_bannerController.hasClients) return;
      final next = (_bannerIndex + 1) % _bannerImages.length;
      _bannerController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _promoSub?.cancel();
    _homeConfigSub?.cancel();
    _bannerTimer?.cancel();
    _galleryLoadTimer?.cancel();
    _bannerController.dispose();
    super.dispose();
  }

  // --- ترتيب وأدوات البيانات ---

  int _compareGalleryDocs(
    QueryDocumentSnapshot<Map<String, dynamic>> a,
    QueryDocumentSnapshot<Map<String, dynamic>> b,
  ) {
    final ad = a.data();
    final bd = b.data();
    final ao = ad['sort_order'];
    final bo = bd['sort_order'];
    final aHasOrder = ao is num;
    final bHasOrder = bo is num;
    if (aHasOrder && bHasOrder) {
      final order = ao.compareTo(bo);
      if (order != 0) return order;
    } else if (aHasOrder != bHasOrder) {
      return aHasOrder ? -1 : 1;
    }
    final at = ad['created_at'];
    final bt = bd['created_at'];
    final aMillis = at is Timestamp ? at.millisecondsSinceEpoch : 0;
    final bMillis = bt is Timestamp ? bt.millisecondsSinceEpoch : 0;
    final byDate = bMillis.compareTo(aMillis);
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  }

  static bool _isAccessory(Map<String, dynamic> data) {
    final category = (data['category'] ?? '').toString();
    return category == GalleryOptions.accessories || category == 'اكسسوارات';
  }

  static String _urlOf(Map<String, dynamic> data) =>
      (data['url'] ?? '').toString().trim();

  /// الستائر بس والصور اللي ليها رابط فعلي.
  bool _isCurtainImage(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return !_isAccessory(data) && _urlOf(data).isNotEmpty;
  }

  bool _isAccessoryImage(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return _isAccessory(data) && _urlOf(data).isNotEmpty;
  }

  /// مطابقة القسم مع دمج "حلقات كبس" و"مواسير" في قسم واحد.
  static bool _inCategory(Map<String, dynamic> data, String category) {
    final value = (data['category'] ?? '').toString();
    if (category == _all) {
      return value != GalleryOptions.accessories && value != 'اكسسوارات';
    }
    if (category == 'حلقات كبس ومواسير') {
      return value == 'حلقات كبس ومواسير' ||
          value == 'حلقات كبس' ||
          value == 'مواسير';
    }
    return value == category;
  }

  String _chipLabel(String category) {
    if (category == _all) return 'كل الستائر';
    if (category == _accessoriesChip) return 'إكسسوارات';
    if (category == 'حلقات كبس ومواسير') return 'كبس ومواسير';
    return category;
  }

  /// الأقمشة الموجودة فعليًا في خانة معيّنة (ثقيل/خفيف) + عدد الأعمال.
  /// مرتّبة بالأكثر استخدامًا الأول عشان أشهر خامة تبقى في المقدمة.
  List<MapEntry<String, int>> _fabricCounts(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    String field,
  ) {
    final counts = <String, int>{};
    for (final doc in docs) {
      final value = (doc.data()[field] ?? '').toString().trim();
      if (value.isEmpty) continue;
      counts.update(value, (current) => current + 1, ifAbsent: () => 1);
    }

    final entries = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    return entries;
  }

  bool _matchesFabric(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    if (_fabricFilters.isEmpty) return true;
    final data = doc.data();
    final heavy = (data['heavy_fabric'] ?? '').toString().trim();
    final light = (data['light_fabric'] ?? '').toString().trim();
    return _fabricFilters.contains(heavy) || _fabricFilters.contains(light);
  }

  /// تجميع الإكسسوارات حسب النوع (أي نوع جديد بيظهر تلقائيًا).
  List<_AccessoryGroup> _accessoryGroups(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final grouped =
        <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
    for (final doc in docs) {
      final raw = (doc.data()['accessory_type'] ?? '').toString().trim();
      grouped.putIfAbsent(raw, () => []).add(doc);
    }

    final groups = grouped.entries.map((entry) {
      final first = entry.value.first.data();
      return _AccessoryGroup(
        label: entry.key.isEmpty ? GalleryOptions.accessories : entry.key,
        imageUrl: _urlOf(first),
        count: entry.value.length,
        filterType: entry.key.isEmpty ? null : entry.key,
      );
    }).toList()..sort((a, b) => b.count.compareTo(a.count));

    return groups.take(12).toList(growable: false);
  }

  String get _categoryTitle =>
      _selectedCategory == _all ? 'كل الستائر' : _chipLabel(_selectedCategory);

  // --- التنقل ---

  void _openImage(List<HomeWorkItem> images, int index) {
    AppImageViewerPage.open(
      context,
      imageUrls: images.map((item) => item.imageUrl).toList(),
      titles: images.map((item) => item.category).toList(),
      heroTags: [
        for (var i = 0; i < images.length; i++)
          workHeroTag(images[i].imageUrl, i),
      ],
      metas: images
          .map(
            (item) => GalleryPhotoMeta(
              title: item.category,
              heavyFabric: item.heavyFabric,
              lightFabric: item.lightFabric,
            ),
          )
          .toList(),
      initialIndex: index,
    );
  }

  void _openFullGallery() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const FullGalleryPage()));
  }

  void _openAccessories([String? type]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AccessoriesGalleryPage(initialType: type),
      ),
    );
  }

  void _reloadGallery() {
    setState(() => _galleryStream = _newGalleryStream());
  }

  Future<void> _refresh() async {
    _reloadGallery();
    await Future<void>.delayed(const Duration(milliseconds: 700));
  }

  // --- فلتر القماش ---

  Future<void> _openFabricSheet({
    required List<MapEntry<String, int>> heavy,
    required List<MapEntry<String, int>> light,
    required int total,
  }) async {
    final selection = <String>{..._fabricFilters};

    final result = await showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            Widget section(
              String title,
              IconData icon,
              Color color,
              List<MapEntry<String, int>> entries,
            ) {
              if (entries.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(icon, size: 15, color: color),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: AppPalette.text,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '(${toArabicDigits(entries.length)})',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final entry in entries)
                        FabricFilterChip(
                          label: entry.key,
                          count: entry.value,
                          selected: selection.contains(entry.key),
                          onTap: () => setSheet(() {
                            if (selection.contains(entry.key)) {
                              selection.remove(entry.key);
                            } else {
                              selection.add(entry.key);
                            }
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                ],
              );
            }

            return Directionality(
              textDirection: TextDirection.rtl,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.82,
                ),
                decoration: BoxDecoration(
                  color: AppPalette.bg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(26),
                  ),
                  border: Border(
                    top: BorderSide(
                      color: AppPalette.gold.withValues(alpha: 0.35),
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppPalette.line,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppPalette.gold.withValues(alpha: 0.13),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppPalette.gold.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Icon(
                                Icons.tune_rounded,
                                color: AppPalette.gold,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'فلتر القماش',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w900,
                                      color: AppPalette.text,
                                    ),
                                  ),
                                  Text(
                                    'اختار تقيل وخفيف مع بعض — والأكثر استخدامًا الأول',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 10.5,
                                      color: AppPalette.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'إغلاق',
                              onPressed: () => Navigator.pop(sheetContext),
                              icon: Icon(
                                Icons.close_rounded,
                                color: AppPalette.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (selection.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Text(
                                    'محدد ${toArabicDigits(selection.length)} قماش',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppPalette.gold,
                                    ),
                                  ),
                                ),
                              section(
                                'قماش تقيل',
                                Icons.layers_rounded,
                                AppPalette.gold,
                                heavy,
                              ),
                              section(
                                'قماش خفيف',
                                Icons.auto_awesome_rounded,
                                AppPalette.violet,
                                light,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                        decoration: BoxDecoration(
                          color: AppPalette.panel,
                          border: Border(
                            top: BorderSide(color: AppPalette.line),
                          ),
                        ),
                        child: Row(
                          children: [
                            TextButton(
                              onPressed: selection.isEmpty
                                  ? null
                                  : () => setSheet(selection.clear),
                              style: TextButton.styleFrom(
                                foregroundColor: AppPalette.muted,
                              ),
                              child: const Text(
                                'مسح',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                            const Spacer(),
                            SizedBox(
                              height: 44,
                              child: FilledButton.icon(
                                onPressed: () => Navigator.pop(
                                  sheetContext,
                                  selection.isEmpty
                                      ? '__all__'
                                      : Set<String>.from(selection),
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppPalette.gold,
                                  foregroundColor: AppColors.bgDark,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 22,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.check_rounded, size: 18),
                                label: Text(
                                  selection.isEmpty
                                      ? 'عرض الكل'
                                      : 'تطبيق (${toArabicDigits(selection.length)})',
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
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
          },
        );
      },
    );

    if (!mounted || result == null) return;
    setState(() {
      _fabricFilters.clear();
      if (result is Set<String> && result.isNotEmpty) {
        _fabricFilters.addAll(result);
      }
    });
  }

  Widget _fabricButton({
    required List<MapEntry<String, int>> heavy,
    required List<MapEntry<String, int>> light,
    required int total,
  }) {
    final isActive = _fabricFilters.isNotEmpty;
    final label = !isActive
        ? 'القماش'
        : _fabricFilters.length == 1
        ? _fabricFilters.first
        : '${toArabicDigits(_fabricFilters.length)} أقمشة';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openFabricSheet(heavy: heavy, light: light, total: total),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: isActive
                ? AppPalette.gold.withValues(alpha: 0.14)
                : AppPalette.panel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? AppPalette.gold : AppPalette.line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isActive ? Icons.filter_alt_rounded : Icons.tune_rounded,
                size: 15,
                color: isActive ? AppPalette.gold : AppPalette.muted,
              ),
              const SizedBox(width: 5),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 96),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: isActive ? AppPalette.goldLight : AppPalette.text,
                  ),
                ),
              ),
              if (isActive) ...[
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => setState(_fabricFilters.clear),
                  behavior: HitTestBehavior.opaque,
                  child: Icon(
                    Icons.close_rounded,
                    size: 15,
                    color: AppPalette.gold,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // --- الواجهة ---

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _galleryStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return GalleryMessageView(
            icon: Icons.cloud_off_outlined,
            title: 'تعذر تحميل المعرض',
            subtitle:
                'لو مفيش نت، افتح التطبيق تاني لما الاتصال يرجع أو جرّب إعادة المحاولة. الصور المحفوظة هتظهر تلقائيًا.',
            onRetry: _reloadGallery,
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData &&
            !_galleryTimedOut) {
          return const HomeSkeleton();
        }

        // النوع مكتوب صريح عشان الـ spread مع `?? []` ميرجعش List<dynamic>.
        // الصور المخفية أو اللي في سلة المحذوفات مش بتوصل للعميل خالص.
        final List<QueryDocumentSnapshot<Map<String, dynamic>>> allDocs =
            <QueryDocumentSnapshot<Map<String, dynamic>>>[
                ...(snapshot.data?.docs ?? const []),
              ].where((doc) => galleryIsVisible(doc.data())).toList()
              ..sort(_compareGalleryDocs);
        final curtains = allDocs.where(_isCurtainImage).toList(growable: false);
        final accessories = allDocs
            .where(_isAccessoryImage)
            .toList(growable: false);

        // عدّاد كل قسم من الصور نفسها — بيتحدّث لحظة رفع صورة جديدة.
        final categoryCounts = <String, int>{_all: curtains.length};
        for (final category in _curtainCategories.skip(1)) {
          categoryCounts[category] = curtains
              .where((doc) => _inCategory(doc.data(), category))
              .length;
        }

        final categoryDocs = _selectedCategory == _all
            ? curtains
            : curtains
                  .where((doc) => _inCategory(doc.data(), _selectedCategory))
                  .toList(growable: false);

        final heavyCounts = _fabricCounts(categoryDocs, 'heavy_fabric');
        final lightCounts = _fabricCounts(categoryDocs, 'light_fabric');
        final hasFabrics = heavyCounts.isNotEmpty || lightCounts.isNotEmpty;

        final works = categoryDocs
            .where(_matchesFabric)
            .toList(growable: false);

        // الغلاف أولًا، وبعده ترتيب الإدارة (sort_order).
        final orderedWorks = [...works]
          ..sort((a, b) {
            final aCover = galleryIsCover(a.data());
            final bCover = galleryIsCover(b.data());
            if (aCover != bCover) return aCover ? -1 : 1;
            return _compareGalleryDocs(a, b);
          });

        // لو فيه صور مميزة بنعرضها الأول، وإلا الأحدث.
        final featured = orderedWorks
            .where((doc) => doc.data()['is_featured'] == true)
            .toList(growable: false);

        // الغلاف لازم يظهر دايمًا في المقدمة حتى لو مش متحدد «مميز».
        final chosen = featured.isNotEmpty ? [...featured] : [...orderedWorks];
        final coverIndex = chosen.indexWhere(
          (doc) => galleryIsCover(doc.data()),
        );
        if (coverIndex > 0) {
          chosen.insert(0, chosen.removeAt(coverIndex));
        }

        final visible = chosen.take(_homeCount).toList(growable: false);

        final items = visible
            .map((doc) {
              final data = doc.data();
              return HomeWorkItem(
                imageUrl: _urlOf(data),
                category: (data['category'] ?? 'ستائر').toString(),
                heavyFabric: (data['heavy_fabric'] ?? '').toString(),
                lightFabric: (data['light_fabric'] ?? '').toString(),
                isFeatured: data['is_featured'] == true,
              );
            })
            .toList(growable: false);

        final accessoryGroups = _accessoryGroups(accessories);

        final subtitle = _fabricFilters.isNotEmpty
            ? '$_categoryTitle · ${_fabricFilters.length == 1 ? _fabricFilters.first : '${toArabicDigits(_fabricFilters.length)} أقمشة محددة'}'
            : '${toArabicDigits(visible.length)} صورة · دوس على أي صورة تكبّرها';

        return RefreshIndicator(
          color: AppPalette.gold,
          backgroundColor: AppPalette.panel,
          onRefresh: _refresh,
          child: CustomScrollView(
            key: PageStorageKey<String>(
              'home-$_selectedCategory-${_fabricFilters.join(',')}',
            ),
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              // 1. البانر الإعلاني (صغير — الصور هي البطل)
              SliverToBoxAdapter(
                child: PromoBanner(
                  images: _bannerImages,
                  index: _bannerIndex,
                  controller: _bannerController,
                  onPageChanged: (index) {
                    setState(() => _bannerIndex = index);
                  },
                  onBrowse: _openFullGallery,
                ),
              ),

              // 2. شريط الأقسام (مع الإكسسوارات بشكل بارز فوق)
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Text(
                        'اختار نوع الشغل',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: AppPalette.text,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 46,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: _curtainCategories.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final category = _curtainCategories[index];
                          final isAccessories = category == _accessoriesChip;
                          return CategoryChip(
                            label: _chipLabel(category),
                            count:
                                categoryCounts[category] ?? accessories.length,
                            selected:
                                !isAccessories && category == _selectedCategory,
                            highlight: isAccessories,
                            iconWidget: isAccessories
                                ? null
                                : CurtainCategoryIcon.forCategoryChip(
                                    category,
                                    color: category == _selectedCategory
                                        ? AppPalette.goldLight
                                        : AppPalette.gold,
                                    active: category == _selectedCategory,
                                  ),
                            onTap: () {
                              if (isAccessories) {
                                _openAccessories();
                                return;
                              }
                              setState(() {
                                _selectedCategory = category;
                                _fabricFilters.clear();
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 14)),

              // 3. عنوان الأعمال + فلتر القماش
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Row(
                    children: [
                      Container(
                        width: 4,
                        height: 34,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [AppColors.lightGold, AppColors.goldDeep],
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'أحدث الأعمال',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 15.5,
                                fontWeight: FontWeight.w900,
                                color: AppPalette.text,
                              ),
                            ),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 10,
                                color: AppPalette.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (hasFabrics) ...[
                        const SizedBox(width: 8),
                        _fabricButton(
                          heavy: heavyCounts,
                          light: lightCounts,
                          total: categoryDocs.length,
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // 4. الصور — أول صورة كبيرة والباقي عمودين متدرّجين
              if (items.isEmpty)
                SliverToBoxAdapter(
                  child: _EmptyWorks(
                    hasFilter: _fabricFilters.isNotEmpty,
                    onClear: () => setState(_fabricFilters.clear),
                  ),
                )
              else
                SliverToBoxAdapter(
                  child: HomeWorksMasonry(
                    items: items,
                    onTap: (index) => _openImage(items, index),
                  ),
                ),

              if (items.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Center(
                      child: GoldPillButton(
                        label: 'شوف كل الأعمال',
                        icon: Icons.grid_view_rounded,
                        compact: true,
                        onTap: _openFullGallery,
                      ),
                    ),
                  ),
                ),

              // 5. شريط الإكسسوارات
              if (accessoryGroups.isNotEmpty) ...[
                const SliverToBoxAdapter(child: SizedBox(height: 20)),
                SliverToBoxAdapter(
                  child: HomeSectionHeader(
                    title: 'إكسسوارات تكمّل ستارتك',
                    subtitle: 'تشطيب نهائي بيفرق في الشكل',
                    trailing: TextButton(
                      onPressed: () => _openAccessories(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppPalette.gold,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'الكل',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 148,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
                      scrollDirection: Axis.horizontal,
                      itemCount: accessoryGroups.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 9),
                      itemBuilder: (context, index) {
                        final group = accessoryGroups[index];
                        return AccessoryShowcaseCard(
                          label: group.label,
                          imageUrl: group.imageUrl,
                          count: group.count,
                          onTap: () => _openAccessories(group.filterType),
                        );
                      },
                    ),
                  ),
                ),
              ],

              // 6. فوتر باريس للستائر (واتساب + اتصال)
              const SliverToBoxAdapter(child: ParisFooter()),
            ],
          ),
        );
      },
    );
  }
}

/// نوع إكسسوار واحد في الشريط الأفقي.
class _AccessoryGroup {
  final String label;
  final String imageUrl;
  final int count;
  final String? filterType;

  const _AccessoryGroup({
    required this.label,
    required this.imageUrl,
    required this.count,
    this.filterType,
  });
}

/// حالة "مفيش أعمال" بشكل كارت أنيق جوه الصفحة.
class _EmptyWorks extends StatelessWidget {
  final bool hasFilter;
  final VoidCallback onClear;

  const _EmptyWorks({required this.hasFilter, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppPalette.panel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppPalette.line),
        ),
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppPalette.gold.withValues(alpha: 0.10),
                border: Border.all(
                  color: AppPalette.gold.withValues(alpha: 0.35),
                ),
              ),
              child: Icon(
                hasFilter
                    ? Icons.filter_alt_off_rounded
                    : Icons.photo_library_outlined,
                size: 28,
                color: AppPalette.gold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              hasFilter ? 'مفيش أعمال بالقماش ده' : 'قريب هنضيف صور جديدة',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: AppPalette.text,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              hasFilter
                  ? 'جرّب قماش تاني، أو شوف كل الأقمشة المتاحة.'
                  : 'تابعنا — بنرفع أحدث شغلنا أول بأول.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 11,
                height: 1.6,
                color: AppPalette.muted,
              ),
            ),
            if (hasFilter) ...[
              const SizedBox(height: 14),
              GoldPillButton(
                label: 'كل الأقمشة',
                icon: Icons.refresh_rounded,
                compact: true,
                onTap: onClear,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
