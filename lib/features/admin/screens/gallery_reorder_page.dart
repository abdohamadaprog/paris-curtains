import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/digits.dart';
import '../../../core/utils/gallery_flags.dart';
import '../../../core/utils/image_url.dart';
import '../../../core/utils/responsive.dart';
import '../data/gallery_admin_ops.dart';
import '../data/gallery_options.dart';
import '../theme/admin_lux.dart';
import '../widgets/gallery_ui.dart';

/// ترتيب ظهور صور المعرض بالسحب: اسحب الصورة من المقبض وحطها في مكانها.
class GalleryReorderPage extends StatefulWidget {
  const GalleryReorderPage({super.key});

  @override
  State<GalleryReorderPage> createState() => _GalleryReorderPageState();
}

class _GalleryReorderPageState extends State<GalleryReorderPage> {
  List<DocumentSnapshot> _allImages = [];
  String? _coverId;
  bool _isLoading = true;
  bool _isSaving = false;

  String _selectedCategory = GalleryOptions.all;
  String _selectedAccessoryType = GalleryOptions.all;

  @override
  void initState() {
    super.initState();
    _fetchImages();
    GalleryOptions.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _fetchImages() async {
    setState(() => _isLoading = true);
    try {
      final query = await FirebaseFirestore.instance
          .collection('gallery_images')
          .get();
      final images =
          query.docs.where((doc) => !galleryIsDeleted(doc.data())).toList()
            ..sort((a, b) {
              final ad = a.data();
              final bd = b.data();
              final ao = ad['sort_order'];
              final bo = bd['sort_order'];
              if (ao is num && bo is num) {
                final byOrder = ao.compareTo(bo);
                if (byOrder != 0) return byOrder;
              } else if ((ao is num) != (bo is num)) {
                return ao is num ? -1 : 1;
              }
              final at = ad['created_at'];
              final bt = bd['created_at'];
              final am = at is Timestamp ? at.millisecondsSinceEpoch : 0;
              final bm = bt is Timestamp ? bt.millisecondsSinceEpoch : 0;
              return bm.compareTo(am);
            });
      _allImages = images;
      _coverId = null;
      for (final doc in images) {
        if (galleryIsCover(doc.data())) {
          _coverId = doc.id;
          break;
        }
      }
    } catch (error) {
      if (mounted) {
        GalleryUi.snack(context, 'تعذر تحميل صور المعرض', error: true);
      }
      debugPrint('Failed to load gallery images: $error');
    }
    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  /// إعادة ترتيب القسم المعروض مع الحفاظ على أماكن باقي الصور في الترتيب
  /// العام — يعني ترتيب قسم الويفي مثلًا مش بيلخبط الإكسسوارات.
  void _onReorder(
    int oldIndex,
    int newIndex,
    List<DocumentSnapshot> displayList,
  ) {
    if (newIndex > oldIndex) newIndex -= 1;
    if (oldIndex == newIndex) return;

    final reordered = List<DocumentSnapshot>.from(displayList);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);

    final displayIds = displayList.map((doc) => doc.id).toSet();
    final positions = <int>[];
    for (var i = 0; i < _allImages.length; i++) {
      if (displayIds.contains(_allImages[i].id)) positions.add(i);
    }
    if (positions.length != reordered.length) return;

    setState(() {
      for (var i = 0; i < positions.length; i++) {
        _allImages[positions[i]] = reordered[i];
      }
    });
  }

  Future<void> _toggleCover(DocumentSnapshot doc, bool isCover) async {
    try {
      await GalleryAdminOps.setCover(doc.id, !isCover);
      if (!mounted) return;
      setState(() => _coverId = isCover ? null : doc.id);
      GalleryUi.snack(
        context,
        isCover ? 'تم إلغاء الغلاف' : 'بقت دي صورة الغلاف',
      );
    } catch (error) {
      debugPrint('Toggle cover failed: $error');
      if (mounted) {
        GalleryUi.snack(context, 'تعذر تغيير الغلاف، جرّب تاني', error: true);
      }
    }
  }

  Future<void> _saveOrder() async {
    setState(() => _isSaving = true);
    try {
      // Firestore batches have a 500-write limit. Keep a safety margin and
      // commit in chunks so a larger gallery can still be reordered.
      for (var start = 0; start < _allImages.length; start += 450) {
        final batch = FirebaseFirestore.instance.batch();
        final end = (start + 450 < _allImages.length)
            ? start + 450
            : _allImages.length;
        for (var i = start; i < end; i++) {
          batch.update(_allImages[i].reference, {'sort_order': i});
        }
        await batch.commit();
      }

      if (!mounted) return;
      GalleryUi.snack(context, 'تم حفظ الترتيب — أول صورة بتظهر الأول');
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) Navigator.pop(context);
    } catch (error) {
      debugPrint('Failed to save gallery order: $error');
      if (mounted) {
        GalleryUi.snack(context, 'تعذر حفظ الترتيب، جرّب تاني', error: true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // يعيد البناء عند تغيير الثيم

    final displayList = _allImages.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      if (_selectedCategory == GalleryOptions.all) {
        return !GalleryOptions.isAccessory(data['category']?.toString());
      }
      if (GalleryOptions.isAccessory(_selectedCategory)) {
        final isAcc = GalleryOptions.isAccessory(data['category']?.toString());
        if (_selectedAccessoryType != GalleryOptions.all) {
          return isAcc && data['accessory_type'] == _selectedAccessoryType;
        }
        return isAcc;
      }
      return data['category'] == _selectedCategory;
    }).toList();

    final curtains = _allImages
        .where(
          (d) => !GalleryOptions.isAccessory(
            (d.data() as Map<String, dynamic>)['category']?.toString(),
          ),
        )
        .length;
    final accessories = _allImages.length - curtains;

    final categoryCounts = <String, int>{};
    for (final category in GalleryOptions.categories) {
      if (category == GalleryOptions.all) {
        categoryCounts[category] = curtains;
      } else if (GalleryOptions.isAccessory(category)) {
        categoryCounts[category] = accessories;
      } else {
        categoryCounts[category] = _allImages
            .where(
              (d) => (d.data() as Map<String, dynamic>)['category'] == category,
            )
            .length;
      }
    }

    final accessoryCounts = <String, int>{};
    for (final type in GalleryOptions.accessoryTypes) {
      accessoryCounts[type] = _allImages.where((d) {
        final data = d.data() as Map<String, dynamic>;
        if (!GalleryOptions.isAccessory(data['category']?.toString())) {
          return false;
        }
        return type == GalleryOptions.all || data['accessory_type'] == type;
      }).length;
    }

    return Scaffold(
      backgroundColor: AdminLux.bg,
      appBar: AppBar(
        backgroundColor: AdminLux.bg,
        foregroundColor: AdminLux.text,
        elevation: 0,
        title: Text(
          'ترتيب المعرض',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w900,
            fontSize: 17,
            color: AdminLux.text,
          ),
        ),
      ),
      body: Responsive.center(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: GalleryHero(
                title: 'ترتيب ظهور الصور',
                subtitle:
                    'اسحب الصورة من المقبض وغيّر مكانها. أول صورة تظهر الأول، '
                    'وصورة الغلاف بتظهر أول كارت كبير في الرئيسية.',
                icon: Icons.reorder_rounded,
                stats: [
                  GalleryStat(
                    label: 'إجمالي',
                    value: '${_allImages.length}',
                    color: AdminLux.gold,
                  ),
                  GalleryStat(
                    label: 'ستائر',
                    value: '$curtains',
                    color: AdminLux.sky,
                  ),
                  GalleryStat(
                    label: 'إكسسوارات',
                    value: '$accessories',
                    color: AdminLux.violet,
                  ),
                  GalleryStat(
                    label: 'معروض',
                    value: '${displayList.length}',
                    color: AdminLux.green,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GalleryFilterBar(
                items: GalleryOptions.categories,
                selected: _selectedCategory,
                counts: categoryCounts,
                onSelected: (value) => setState(() {
                  _selectedCategory = value;
                  _selectedAccessoryType = GalleryOptions.all;
                }),
              ),
            ),
            if (GalleryOptions.isAccessory(_selectedCategory)) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GalleryFilterBar(
                  items: GalleryOptions.accessoryTypes,
                  selected: _selectedAccessoryType,
                  counts: accessoryCounts,
                  onSelected: (value) =>
                      setState(() => _selectedAccessoryType = value),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Expanded(
              child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(color: AdminLux.gold),
                    )
                  : displayList.isEmpty
                  ? const GalleryEmptyState(
                      icon: Icons.photo_library_outlined,
                      title: 'مفيش صور في القسم ده',
                      message:
                          'اختار قسم تاني، أو ارفع صور من صفحة المعرض '
                          'وبعدها ارجع ترتبها.',
                    )
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      buildDefaultDragHandles: false,
                      itemCount: displayList.length,
                      onReorder: (oldIndex, newIndex) =>
                          _onReorder(oldIndex, newIndex, displayList),
                      itemBuilder: (context, i) {
                        final doc = displayList[i];
                        final data = doc.data() as Map<String, dynamic>;
                        final isAccessory = GalleryOptions.isAccessory(
                          data['category']?.toString(),
                        );
                        final detail = isAccessory
                            ? (data['accessory_type']?.toString() ?? '')
                            : [
                                    data['heavy_fabric']?.toString(),
                                    data['light_fabric']?.toString(),
                                  ]
                                  .whereType<String>()
                                  .where((e) => e.isNotEmpty)
                                  .join(' + ');
                        final isCover = _coverId == doc.id;

                        return _ReorderRow(
                          key: ValueKey(doc.id),
                          imageUrl: data['url']?.toString() ?? '',
                          number: _allImages.indexOf(doc) + 1,
                          category: data['category']?.toString() ?? '—',
                          detail: detail,
                          hidden: galleryIsHidden(data),
                          isCover: isCover,
                          onToggleCover: () => _toggleCover(doc, isCover),
                          dragHandle: ReorderableDragStartListener(
                            index: i,
                            child: Container(
                              width: 38,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AdminLux.bg.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(color: AdminLux.line),
                              ),
                              child: Icon(
                                Icons.drag_indicator_rounded,
                                color: AdminLux.gold,
                                size: 21,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            _bottomBar(displayList.length),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar(int visibleCount) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      decoration: BoxDecoration(
        color: AdminLux.panel,
        border: Border(top: BorderSide(color: AdminLux.line)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  Icons.drag_indicator_rounded,
                  size: 16,
                  color: AdminLux.gold,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'اسحب من المقبض ✥ وغيّر الترتيب، وبعدين احفظ',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 10.5,
                      color: AdminLux.muted,
                    ),
                  ),
                ),
                Text(
                  '${toArabicDigits('$visibleCount')} صورة',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AdminLux.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton.icon(
                onPressed: _isSaving || _isLoading ? null : _saveOrder,
                style: FilledButton.styleFrom(
                  backgroundColor: AdminLux.gold,
                  foregroundColor: AppColors.bgDark,
                  disabledBackgroundColor: AdminLux.panel2,
                  disabledForegroundColor: AdminLux.muted,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _isSaving
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : const Icon(Icons.save_rounded, size: 18),
                label: const Text(
                  'حفظ الترتيب',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// صف صورة واحدة في قائمة الترتيب: رقم + صورة + تفاصيل + غلاف + مقبض سحب.
class _ReorderRow extends StatelessWidget {
  const _ReorderRow({
    super.key,
    required this.imageUrl,
    required this.number,
    required this.category,
    required this.detail,
    required this.hidden,
    required this.isCover,
    required this.onToggleCover,
    required this.dragHandle,
  });

  final String imageUrl;
  final int number;
  final String category;
  final String detail;
  final bool hidden;
  final bool isCover;
  final VoidCallback onToggleCover;
  final Widget dragHandle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: BoxDecoration(
        color: AdminLux.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCover
              ? AdminLux.gold.withValues(alpha: 0.65)
              : AdminLux.line,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AdminLux.gold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              toArabicDigits('$number'),
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: AdminLux.gold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 56,
              height: 56,
              child: CachedNetworkImage(
                imageUrl: ImageUrl.thumbnail(imageUrl),
                fit: BoxFit.cover,
                placeholder: (_, _) => Container(color: AdminLux.panel2),
                errorWidget: (_, _, _) => Container(
                  color: AdminLux.panel2,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.broken_image_outlined,
                    size: 18,
                    color: AdminLux.muted,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: AdminLux.text,
                        ),
                      ),
                    ),
                    if (isCover) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AdminLux.gold.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AdminLux.gold.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          'الغلاف',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            color: AdminLux.goldLight,
                          ),
                        ),
                      ),
                    ],
                    if (hidden) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AdminLux.orange.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'مخفي',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            color: AdminLux.orange,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 9.5,
                      color: AdminLux.muted,
                    ),
                  ),
              ],
            ),
          ),
          Tooltip(
            message: isCover ? 'إلغاء الغلاف' : 'خليها الغلاف',
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: onToggleCover,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  isCover ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 20,
                  color: isCover ? AdminLux.gold : AdminLux.muted,
                ),
              ),
            ),
          ),
          dragHandle,
        ],
      ),
    );
  }
}
