import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/image_url.dart';
import '../../../core/widgets/paris_footer.dart';
import '../../admin/data/gallery_options.dart';
import '../widgets/app_image_viewer.dart';
import '../widgets/gallery_widgets.dart';
import '../widgets/home_sections.dart';
import 'accessories_gallery_page.dart';
import 'full_gallery_page.dart';

/// صفحة الهوم اللي بيشوفها العميل: بانر إعلاني، اختيار نوع الستارة
/// بعدّادات حقيقية، فلتر قماش من الشغل المرفوع نفسه، أحدث الأعمال،
/// وشريط إكسسوارات — من غير أي أسعار (السعر بيتحدد بعد المعاينة).
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  static const String _all = GalleryOptions.all;

  /// أقسام الستائر بس (الإكسسوارات ليها شريط لوحدها).
  static const List<String> _curtainCategories = [
    _all,
    'ويفي',
    'دابل ويفي',
    'حلقات كبس ومواسير',
    'بلتكانة',
  ];

  /// صور بديلة تظهر بس لو القسم لسه من غير صور مرفوعة.
  static const Map<String, String> _categoryImages = {
    _all:
        'https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?auto=format&fit=crop&w=400&q=65',
    'ويفي':
        'https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?auto=format&fit=crop&w=400&q=65',
    'دابل ويفي':
        'https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?auto=format&fit=crop&w=400&q=65',
    'حلقات كبس ومواسير':
        'https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?auto=format&fit=crop&w=400&q=65',
    'بلتكانة':
        'https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?auto=format&fit=crop&w=400&q=65',
  };

  String _selectedCategory = _all;
  String? _fabricFilter;

  // --- البانر الإعلاني (بيتظبط من لوحة الإدارة) ---
  List<String> _bannerImages = const [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _promoSub;
  final PageController _bannerController = PageController();
  Timer? _bannerTimer;
  int _bannerIndex = 0;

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

  /// أنواع الأقمشة اللي ظاهرة فعليًا في القسم + عدد الأعمال لكل نوع.
  List<MapEntry<String, int>> _fabricCounts(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final counts = <String, int>{};
    for (final doc in docs) {
      final data = doc.data();
      for (final key in const ['heavy_fabric', 'light_fabric']) {
        final value = (data[key] ?? '').toString().trim();
        if (value.isEmpty) continue;
        counts.update(value, (current) => current + 1, ifAbsent: () => 1);
      }
    }

    final entries = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    return entries;
  }

  bool _matchesFabric(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final filter = _fabricFilter;
    if (filter == null) return true;
    final data = doc.data();
    return data['heavy_fabric'] == filter || data['light_fabric'] == filter;
  }

  /// تجميع الإكسسوارات حسب النوع (النوع المخصص اللي اتضاف من الإدارة
  /// بيظهر هنا تلقائيًا لأننا بنقراه من الشغل المرفوع نفسه).
  List<_AccessoryGroup> _accessoryGroups(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final grouped = <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
    for (final doc in docs) {
      final raw = (doc.data()['accessory_type'] ?? '').toString().trim();
      final type = raw.isEmpty ? '' : raw;
      grouped.putIfAbsent(type, () => []).add(doc);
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

  String _categoryCover(
    String category,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> curtains,
  ) {
    for (final doc in curtains) {
      if (_inCategory(doc.data(), category)) {
        final url = _urlOf(doc.data());
        if (url.isNotEmpty) return url;
      }
    }
    return _categoryImages[category] ?? _categoryImages[_all]!;
  }

  String get _categoryTitle => _selectedCategory == _all
      ? 'كل الستائر'
      : GalleryOptions.categoryLabel(_selectedCategory);

  // --- التنقل ---

  void _openImage(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> images,
    int index,
  ) {
    AppImageViewerPage.open(
      context,
      imageUrls: images.map((doc) => _urlOf(doc.data())).toList(),
      titles: images
          .map((doc) => (doc.data()['category'] ?? 'باريس للستائر').toString())
          .toList(),
      initialIndex: index,
    );
  }

  void _openFullGallery() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const FullGalleryPage()),
    );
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

  // --- الواجهة ---

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _galleryStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return GalleryMessageView(
            icon: Icons.cloud_off_outlined,
            title: 'تعذر تحميل المعرض',
            subtitle: 'راجع اتصال الإنترنت وصلاحيات Firebase.',
            onRetry: _reloadGallery,
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primaryGold),
          );
        }

        // النوع مكتوب صريح عشان الـ spread مع `?? []` ميرجعش List<dynamic>.
        final List<QueryDocumentSnapshot<Map<String, dynamic>>> allDocs = [
          ...(snapshot.data?.docs ?? []),
        ]..sort(_compareGalleryDocs);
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
        final fabricCounts = _fabricCounts(categoryDocs);
        final works = categoryDocs
            .where(_matchesFabric)
            .toList(growable: false);

        // لو فيه صور مميزة بنعرضها الأول، وإلا الأحدث.
        final featured = works
            .where((doc) => doc.data()['is_featured'] == true)
            .toList(growable: false);
        final visible = (featured.isNotEmpty ? featured : works)
            .take(_homeCount)
            .toList(growable: false);

        final accessoryGroups = _accessoryGroups(accessories);

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 1000
                ? 4
                : width >= 650
                ? 3
                : 2;

            return CustomScrollView(
              key: PageStorageKey<String>(
                'home-$_selectedCategory-${_fabricFilter ?? ''}',
              ),
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                // 1. البانر الإعلاني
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

                // 2. شريط المزايا (مقاس / معاينة / سعر عند الطلب)
                const SliverToBoxAdapter(child: HomeTrustStrip()),

                // 3. اختيار نوع الستارة
                SliverToBoxAdapter(
                  child: HomeSectionHeader(
                    title: 'تصفّح مجموعتنا',
                    subtitle: 'اختار نوع الستارة اللي يناسب بيتك',
                    trailing: GoldPillButton(
                      label: 'الإكسسوارات',
                      icon: Icons.auto_awesome,
                      compact: true,
                      onTap: () => _openAccessories(),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 128,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      scrollDirection: Axis.horizontal,
                      itemCount: _curtainCategories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final category = _curtainCategories[index];
                        return CategoryShowcaseCard(
                          label: category == _all
                              ? 'كل الستائر'
                              : GalleryOptions.categoryLabel(category),
                          imageUrl: _categoryCover(category, curtains),
                          count: categoryCounts[category] ?? 0,
                          icon: GalleryOptions.categoryIcon(category),
                          selected: category == _selectedCategory,
                          onTap: () {
                            setState(() {
                              _selectedCategory = category;
                              _fabricFilter = null;
                            });
                          },
                        );
                      },
                    ),
                  ),
                ),

                // 4. فلتر القماش — أنواع حقيقية من الشغل المرفوع
                if (fabricCounts.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 14),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.tune_rounded,
                                size: 15,
                                color: AppPalette.gold,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'فلتر بالقماش',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppPalette.muted,
                                ),
                              ),
                              const Spacer(),
                              if (_fabricFilter != null)
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _fabricFilter = null),
                                  child: Text(
                                    'مسح الفلتر',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppPalette.gold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 34,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            scrollDirection: Axis.horizontal,
                            itemCount: fabricCounts.length + 1,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 7),
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return FabricFilterChip(
                                  label: 'كل الأقمشة',
                                  count: categoryDocs.length,
                                  selected: _fabricFilter == null,
                                  onTap: () =>
                                      setState(() => _fabricFilter = null),
                                );
                              }
                              final entry = fabricCounts[index - 1];
                              return FabricFilterChip(
                                label: entry.key,
                                count: entry.value,
                                selected: _fabricFilter == entry.key,
                                onTap: () => setState(
                                  () => _fabricFilter = entry.key,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 20)),

                // 5. أحدث الأعمال
                SliverToBoxAdapter(
                  child: HomeSectionHeader(
                    title: 'أحدث الأعمال',
                    subtitle: _fabricFilter == null
                        ? 'صور حقيقية من شغل باريس'
                        : '$_categoryTitle · قماش $_fabricFilter',
                    trailing: CountPill(count: visible.length),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 8)),

                if (visible.isEmpty)
                  SliverToBoxAdapter(
                    child: _EmptyWorks(
                      hasFilter: _fabricFilter != null,
                      onClear: () => setState(() => _fabricFilter = null),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final data = visible[index].data();
                        final category = (data['category'] ?? 'ستائر')
                            .toString();
                        return GalleryImageCard(
                          imageUrl: ImageUrl.thumbnail(_urlOf(data)),
                          category: category,
                          isDark: isDark,
                          onTap: () => _openImage(visible, index),
                        );
                      }, childCount: visible.length),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: width < 380 ? 0.76 : 0.78,
                      ),
                    ),
                  ),

                if (visible.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                      child: Center(
                        child: GoldPillButton(
                          label: 'شوف كل الأعمال',
                          icon: Icons.grid_view_rounded,
                          onTap: _openFullGallery,
                        ),
                      ),
                    ),
                  ),

                // 6. شريط الإكسسوارات
                if (accessoryGroups.isNotEmpty) ...[
                  const SliverToBoxAdapter(child: SizedBox(height: 18)),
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
                      height: 150,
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

                // 7. فوتر باريس للستائر (واتساب + اتصال)
                const SliverToBoxAdapter(child: ParisFooter()),
              ],
            );
          },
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
