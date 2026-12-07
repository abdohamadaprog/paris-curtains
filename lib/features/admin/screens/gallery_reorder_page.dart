import 'package:cached_network_image/cached_network_image.dart';
import '../theme/admin_lux.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/image_url.dart';
import '../../../core/utils/responsive.dart';
import '../data/gallery_options.dart';
import '../widgets/gallery_ui.dart';

/// ترتيب ظهور صور المعرض: اضغط صورة ثم اضغط مكانها الجديد.
class GalleryReorderPage extends StatefulWidget {
  const GalleryReorderPage({super.key});

  @override
  State<GalleryReorderPage> createState() => _GalleryReorderPageState();
}

class _GalleryReorderPageState extends State<GalleryReorderPage> {
  List<DocumentSnapshot> _allImages = [];
  bool _isLoading = true;
  int? _selectedIndex;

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
      _allImages = query.docs.toList()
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
    } catch (error) {
      if (mounted) {
        GalleryUi.snack(context, 'تعذر تحميل صور المعرض', error: true);
      }
      debugPrint('Failed to load gallery images: $error');
    }
    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  void _onImageTap(DocumentSnapshot doc) {
    final realIndex = _allImages.indexOf(doc);
    if (realIndex < 0) return;
    setState(() {
      if (_selectedIndex == null) {
        _selectedIndex = realIndex;
      } else {
        if (_selectedIndex == realIndex) {
          _selectedIndex = null;
          return;
        }
        final temp = _allImages[_selectedIndex!];
        _allImages[_selectedIndex!] = _allImages[realIndex];
        _allImages[realIndex] = temp;
        _selectedIndex = null;
      }
    });
  }

  Future<void> _saveOrder() async {
    setState(() => _isLoading = true);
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
      if (mounted) setState(() => _isLoading = false);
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
                    'اضغط على صورة عشان تحددها، وبعدين اضغط على مكانها الجديد '
                    '— الترتيب بيتحدّث فورًا بعد الحفظ.',
                icon: Icons.swap_vert_rounded,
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
                  _selectedIndex = null;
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
                  onSelected: (value) => setState(() {
                    _selectedAccessoryType = value;
                    _selectedIndex = null;
                  }),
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
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: Responsive.gridCount(
                          context,
                          phone: 3,
                          tablet: 4,
                          desktop: 5,
                        ),
                        mainAxisExtent: 122,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: displayList.length,
                      itemBuilder: (context, i) {
                        final doc = displayList[i];
                        final data = doc.data() as Map<String, dynamic>;
                        final isSelected =
                            _selectedIndex != null &&
                            _allImages[_selectedIndex!] == doc;

                        return _ReorderTile(
                          imageUrl: data['url']?.toString() ?? '',
                          number: _allImages.indexOf(doc) + 1,
                          accessoryType:
                              GalleryOptions.isAccessory(_selectedCategory)
                              ? data['accessory_type']?.toString()
                              : null,
                          isSelected: isSelected,
                          onTap: () => _onImageTap(doc),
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
    final hasSelection = _selectedIndex != null;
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
                  hasSelection
                      ? Icons.touch_app_rounded
                      : Icons.info_outline_rounded,
                  size: 16,
                  color: hasSelection ? AdminLux.gold : AdminLux.muted,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    hasSelection
                        ? 'دلوقتي اضغط على المكان الجديد للصورة'
                        : 'اضغط على صورة لتبديل مكانها مع صورة تانية',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 10.5,
                      color: hasSelection ? AdminLux.gold : AdminLux.muted,
                    ),
                  ),
                ),
                Text(
                  '$visibleCount صورة',
                  textDirection: TextDirection.ltr,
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
                onPressed: _isLoading ? null : _saveOrder,
                style: FilledButton.styleFrom(
                  backgroundColor: AdminLux.gold,
                  foregroundColor: AppColors.bgDark,
                  disabledBackgroundColor: AdminLux.panel2,
                  disabledForegroundColor: AdminLux.muted,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _isLoading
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

/// صورة واحدة في شبكة الترتيب مع رقمها وحالة التحديد.
class _ReorderTile extends StatelessWidget {
  const _ReorderTile({
    required this.imageUrl,
    required this.number,
    required this.isSelected,
    required this.onTap,
    this.accessoryType,
  });

  final String imageUrl;
  final int number;
  final bool isSelected;
  final VoidCallback onTap;
  final String? accessoryType;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AdminLux.gold : AdminLux.line,
              width: isSelected ? 2.4 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AdminLux.gold.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CachedNetworkImage(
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
                Positioned(
                  top: 5,
                  right: 5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AdminLux.gold
                          : Colors.black.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      '$number',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: isSelected ? AppColors.bgDark : AdminLux.text,
                      ),
                    ),
                  ),
                ),
                if (accessoryType != null && accessoryType!.isNotEmpty)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 3,
                      ),
                      color: Colors.black.withValues(alpha: 0.6),
                      child: Text(
                        accessoryType!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: AdminLux.text,
                        ),
                      ),
                    ),
                  ),
                if (isSelected)
                  Container(
                    color: Colors.black.withValues(alpha: 0.45),
                    alignment: Alignment.center,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AdminLux.gold,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.swap_vert_rounded,
                        color: AppColors.bgDark,
                        size: 22,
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
}
