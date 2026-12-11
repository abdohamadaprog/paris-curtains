import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/digits.dart';
import '../../../core/utils/gallery_flags.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/curtain_category_icon.dart';
import '../../../core/widgets/paris_footer.dart';
import '../../admin/data/gallery_options.dart';
import '../widgets/app_image_viewer.dart';
import '../widgets/gallery_widgets.dart';
import '../widgets/home_sections.dart';
import '../widgets/home_skeleton.dart';
import 'accessories_gallery_page.dart';

/// المعرض الكامل: كل صور الستائر بنفس شكل كروت الهوم (مش صور تجريبية).
class FullGalleryPage extends StatefulWidget {
  const FullGalleryPage({super.key});

  @override
  State<FullGalleryPage> createState() => _FullGalleryPageState();
}

class _FullGalleryPageState extends State<FullGalleryPage> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _galleryStream =
      _newStream();

  Stream<QuerySnapshot<Map<String, dynamic>>> _newStream() =>
      FirebaseFirestore.instance.collection('gallery_images').snapshots();

  static const String _all = 'ستائر';

  static const List<String> _categories = [
    _all,
    'ويفي',
    'دابل ويفي',
    'حلقات كبس ومواسير',
    'بلتكانة',
  ];

  String _selectedCategory = _all;

  void _reload() => setState(() => _galleryStream = _newStream());

  Future<void> _refresh() async {
    _reload();
    await Future<void>.delayed(const Duration(milliseconds: 700));
  }

  static String _urlOf(Map<String, dynamic> data) =>
      (data['url'] ?? '').toString().trim();

  static bool _isAccessory(Map<String, dynamic> data) {
    final category = (data['category'] ?? '').toString();
    return category == GalleryOptions.accessories || category == 'اكسسوارات';
  }

  static bool _inCategory(Map<String, dynamic> data, String category) {
    final value = (data['category'] ?? '').toString();
    if (category == _all) {
      return !_isAccessory(data) && _urlOf(data).isNotEmpty;
    }
    if (category == 'حلقات كبس ومواسير') {
      return value == 'حلقات كبس ومواسير' ||
          value == 'حلقات كبس' ||
          value == 'مواسير';
    }
    return value == category && _urlOf(data).isNotEmpty;
  }

  String _chipLabel(String category) {
    if (category == _all) return 'كل الستائر';
    if (category == 'حلقات كبس ومواسير') return 'كبس ومواسير';
    return category;
  }

  int _compare(
    QueryDocumentSnapshot<Map<String, dynamic>> a,
    QueryDocumentSnapshot<Map<String, dynamic>> b,
  ) {
    final ad = a.data();
    final bd = b.data();
    // صورة الغلاف بتتقدم على أي ترتيب تاني.
    final aCover = galleryIsCover(ad);
    final bCover = galleryIsCover(bd);
    if (aCover != bCover) return aCover ? -1 : 1;
    final ao = ad['sort_order'];
    final bo = bd['sort_order'];
    final aHas = ao is num;
    final bHas = bo is num;
    if (aHas && bHas) {
      final order = ao.compareTo(bo);
      if (order != 0) return order;
    } else if (aHas != bHas) {
      return aHas ? -1 : 1;
    }
    final at = ad['created_at'];
    final bt = bd['created_at'];
    final am = at is Timestamp ? at.millisecondsSinceEpoch : 0;
    final bm = bt is Timestamp ? bt.millisecondsSinceEpoch : 0;
    final byDate = bm.compareTo(am);
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  }

  void _openImage(List<HomeWorkItem> items, int index) {
    AppImageViewerPage.open(
      context,
      imageUrls: items.map((item) => item.imageUrl).toList(),
      titles: items.map((item) => item.category).toList(),
      heroTags: [
        for (var i = 0; i < items.length; i++)
          workHeroTag(items[i].imageUrl, i),
      ],
      metas: items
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

  void _openAccessories() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AccessoriesGalleryPage()));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.background,
      body: Responsive.center(
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? const [Color(0xFF1C1B25), AppColors.bgDark]
                  : const [AppColors.bgCreamy, AppColors.background],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _galleryStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return GalleryMessageView(
                    icon: Icons.cloud_off_outlined,
                    title: 'تعذر تحميل المعرض',
                    subtitle: 'راجع اتصال الإنترنت وصلاحيات Firebase.',
                    onRetry: _reload,
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const HomeSkeleton();
                }

                // الصور المخفية أو اللي في سلة المحذوفات مش بتظهر للعميل.
                final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
                    <QueryDocumentSnapshot<Map<String, dynamic>>>[
                        ...(snapshot.data?.docs ?? const []),
                      ].where((d) => galleryIsVisible(d.data())).toList()
                      ..sort(_compare);

                final counts = <String, int>{
                  _all: docs
                      .where(
                        (d) =>
                            _isAccessory(d.data()) == false &&
                            _urlOf(d.data()).isNotEmpty,
                      )
                      .length,
                };
                for (final category in _categories.skip(1)) {
                  counts[category] = docs
                      .where((d) => _inCategory(d.data(), category))
                      .length;
                }

                final filtered = docs
                    .where((d) => _inCategory(d.data(), _selectedCategory))
                    .toList(growable: false);

                final items = filtered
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

                return RefreshIndicator(
                  color: AppPalette.gold,
                  backgroundColor: AppPalette.panel,
                  onRefresh: _refresh,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      // شريط أعلى مخصص
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                          child: Row(
                            children: [
                              Material(
                                color: AppPalette.panel,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => Navigator.of(context).maybePop(),
                                  child: SizedBox(
                                    width: 42,
                                    height: 42,
                                    child: Icon(
                                      Icons.arrow_forward_rounded,
                                      color: AppPalette.gold,
                                      size: 21,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'معرض باريس',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Aref Ruqaa',
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        height: 1.2,
                                        color: AppPalette.gold,
                                      ),
                                    ),
                                    Text(
                                      'شغل حقيقي من تنفيذنا — مش صور تجريبية',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 9.5,
                                        color: AppPalette.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              GoldPillButton(
                                label: 'الإكسسوارات',
                                icon: Icons.auto_awesome,
                                compact: true,
                                onTap: _openAccessories,
                              ),
                            ],
                          ),
                        ),
                      ),

                      // تصنيفات بعدد الأعمال
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 56,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            scrollDirection: Axis.horizontal,
                            itemCount: _categories.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 7),
                            itemBuilder: (context, index) {
                              final category = _categories[index];
                              return CategoryChip(
                                label: _chipLabel(category),
                                count: counts[category] ?? 0,
                                icon: GalleryOptions.categoryIcon(category),
                                iconWidget: CurtainCategoryIcon.forCategoryChip(
                                  category,
                                  color: category == _selectedCategory
                                      ? AppPalette.goldLight
                                      : AppPalette.gold,
                                  active: category == _selectedCategory,
                                ),
                                selected: category == _selectedCategory,
                                onTap: () {
                                  setState(() => _selectedCategory = category);
                                },
                              );
                            },
                          ),
                        ),
                      ),

                      // عدد الصور
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                          child: Row(
                            children: [
                              Icon(
                                Icons.collections_rounded,
                                size: 14,
                                color: AppPalette.gold,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${toArabicDigits(items.length)} صورة',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppPalette.text,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '· دوس على أي صورة تكبّرها أو تطلب زيها',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 10,
                                    color: AppPalette.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      if (items.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: GalleryMessageView(
                            icon: Icons.photo_library_outlined,
                            title: 'لا توجد صور في التصنيف ده',
                            subtitle: 'سيتم إضافة صور جديدة قريباً.',
                          ),
                        )
                      else
                        SliverToBoxAdapter(
                          child: HomeWorksMasonry(
                            items: items,
                            onTap: (index) => _openImage(items, index),
                          ),
                        ),

                      const SliverToBoxAdapter(child: ParisFooter()),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
