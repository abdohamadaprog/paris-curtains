import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/image_url.dart';
import '../../auth/admin_auth_service.dart';
import '../widgets/gallery_ui.dart';
import 'upload_image_page.dart';

/// إدارة صور المعرض: فلاتر بعدّادات، كروت واضحة، وتعديل/حذف سريع.
class GalleryManagementPage extends StatefulWidget {
  const GalleryManagementPage({super.key});

  @override
  State<GalleryManagementPage> createState() => _GalleryManagementPageState();
}

class _GalleryManagementPageState extends State<GalleryManagementPage> {
  String _selectedCategory = 'الكل';
  String _selectedAccessoryType = 'الكل';

  final List<String> _categories = [
    'الكل',
    'ويفي',
    'دابل ويفي',
    'حلقات كبس ومواسير',
    'بلتكانة',
    'إكسسوارات',
  ];
  final List<String> _accessoryTypes = [
    'الكل',
    'تراك ويفي',
    'لمامة',
    'شماعات',
    'أربطة',
    'شيالات',
    'قمقم',
    'مواسير',
    'حلقات كبس',
    'أخرى',
  ];
  final List<String> _heavyFabrics = [
    'قطيفة هامر',
    'قطيفة هامر بلس',
    'قطيفة بوليفار',
    'كتان',
    'كتان بلاك اوت',
    'جلد مقلوب',
    'أخرى',
  ];
  final List<String> _lightFabrics = [
    'كتان سادة',
    'كتان مشجر',
    'كتان تركي',
    'أورجانزا',
    'دانتيل',
    'شيفون',
    'أخرى',
  ];

  Future<void> _deleteImage(String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppPalette.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: AppPalette.red.withValues(alpha: 0.45)),
          ),
          title: Text(
            'حذف الصورة؟',
            style: TextStyle(
              fontFamily: 'Cairo',
              color: AppPalette.text,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: Text(
            'الصورة هتتشال من المعرض نهائيًا، ومش هتظهر للعملاء تاني.',
            style: TextStyle(
              fontFamily: 'Cairo',
              color: AppPalette.muted,
              fontSize: 12,
              height: 1.6,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                'إلغاء',
                style: TextStyle(fontFamily: 'Cairo', color: AppPalette.muted),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.red,
                foregroundColor: Colors.white,
              ),
              child: const Text(
                'حذف',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (!mounted || confirm != true) return;

    final ref = FirebaseFirestore.instance
        .collection('gallery_images')
        .doc(docId);
    String? url;
    try {
      url = (await ref.get()).data()?['url']?.toString();
    } catch (_) {}
    await ref.delete();
    if (url != null && url.isNotEmpty) {
      await CloudinaryService.deleteByUrl(url);
    }
    if (mounted) {
      GalleryUi.snack(context, 'تم حذف الصورة من المعرض');
    }
  }

  void _showEditSheet(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    var cat = data['category']?.toString() ?? 'ويفي';
    String? accType = data['accessory_type']?.toString();
    String? heavy = data['heavy_fabric']?.toString();
    String? light = data['light_fabric']?.toString();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheet) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.88,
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
                              gradient: AppColors.goldGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.edit_note_rounded,
                              color: AppColors.bgDark,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'تعديل بيانات الصورة',
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppPalette.text,
                                  ),
                                ),
                                Text(
                                  'التعديل بيظهر في المعرض فورًا',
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
                            onPressed: () => Navigator.pop(ctx),
                            icon: Icon(
                              Icons.close_rounded,
                              color: AppPalette.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _sheetLabel('القسم الرئيسي'),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final key in _categories.where(
                                  (x) => x != 'الكل',
                                ))
                                  _editPill(
                                    label: key,
                                    selected: cat == key,
                                    onTap: () => setSheet(() {
                                      cat = key;
                                      if (cat == 'إكسسوارات') {
                                        heavy = null;
                                        light = null;
                                        accType ??= _accessoryTypes[1];
                                      } else {
                                        accType = null;
                                        heavy ??= _heavyFabrics[0];
                                      }
                                    }),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            if (cat == 'إكسسوارات') ...[
                              _sheetLabel('نوع الإكسسوار'),
                              const SizedBox(height: 6),
                              _dropdown(
                                accType,
                                _accessoryTypes
                                    .where((e) => e != 'الكل')
                                    .toList(),
                                (v) => setSheet(() => accType = v),
                              ),
                            ] else ...[
                              _sheetLabel('القماش الثقيل'),
                              const SizedBox(height: 6),
                              _dropdown(
                                heavy,
                                _heavyFabrics,
                                (v) => setSheet(() => heavy = v),
                              ),
                              const SizedBox(height: 14),
                              _sheetLabel('القماش الخفيف'),
                              const SizedBox(height: 6),
                              _dropdown(
                                light,
                                _lightFabrics,
                                (v) => setSheet(() => light = v),
                              ),
                            ],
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
                      child: SizedBox(
                        height: 48,
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppPalette.gold,
                            foregroundColor: AppColors.bgDark,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () async {
                            await doc.reference.update({
                              'category': cat,
                              'accessory_type': accType,
                              'heavy_fabric': heavy,
                              'light_fabric': light,
                            });
                            if (!mounted) return;
                            Navigator.of(this.context).pop();
                            GalleryUi.snack(
                              this.context,
                              'تم حفظ التعديلات',
                            );
                          },
                          icon: const Icon(Icons.check_rounded, size: 19),
                          label: const Text(
                            'حفظ التغييرات',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _previewImage(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final url = data['url']?.toString();
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                tooltip: 'إغلاق',
                onPressed: () => Navigator.pop(dialogContext),
                icon: Icon(Icons.close_rounded, color: AppPalette.text),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: double.infinity,
                height: MediaQuery.of(context).size.height * 0.7,
                child: url == null || url.isEmpty
                    ? Icon(Icons.broken_image_outlined, color: AppPalette.muted)
                    : InteractiveViewer(
                        maxScale: 4,
                        child: CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.contain,
                          placeholder: (_, _) => const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openUpload() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const UploadImagePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // يعيد البناء عند تغيير الثيم

    return Scaffold(
      backgroundColor: AppPalette.bg,
      appBar: AppBar(
        backgroundColor: AppPalette.bg,
        foregroundColor: AppPalette.text,
        elevation: 0,
        title: Text(
          'إدارة المعرض',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w900,
            fontSize: 17,
            color: AppPalette.text,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: TextButton.icon(
              onPressed: _openUpload,
              style: TextButton.styleFrom(
                foregroundColor: AppPalette.gold,
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.add_photo_alternate_rounded, size: 18),
              label: const Text(
                'رفع',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w900,
                  fontSize: 11.5,
                ),
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('gallery_images')
            .snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return Center(
              child: CircularProgressIndicator(color: AppPalette.gold),
            );
          }

          final allDocs = snap.data!.docs.toList()
            ..sort((a, b) {
              final ad = a.data() as Map<String, dynamic>;
              final bd = b.data() as Map<String, dynamic>;
              final at = ad['created_at'];
              final bt = bd['created_at'];
              final am = at is Timestamp ? at.millisecondsSinceEpoch : 0;
              final bm = bt is Timestamp ? bt.millisecondsSinceEpoch : 0;
              final byDate = bm.compareTo(am);
              return byDate != 0 ? byDate : a.id.compareTo(b.id);
            });

          final curtains = allDocs
              .where(
                (d) =>
                    (d.data() as Map<String, dynamic>)['category'] !=
                    'إكسسوارات',
              )
              .length;
          final accessories = allDocs.length - curtains;

          final categoryCounts = <String, int>{};
          for (final category in _categories) {
            if (category == 'الكل') {
              categoryCounts[category] = curtains;
            } else if (category == 'إكسسوارات') {
              categoryCounts[category] = accessories;
            } else {
              categoryCounts[category] = allDocs
                  .where(
                    (d) =>
                        (d.data() as Map<String, dynamic>)['category'] ==
                        category,
                  )
                  .length;
            }
          }

          final accessoryCounts = <String, int>{};
          for (final type in _accessoryTypes) {
            accessoryCounts[type] = allDocs
                .where((d) {
                  final data = d.data() as Map<String, dynamic>;
                  if (data['category'] != 'إكسسوارات') return false;
                  return type == 'الكل' || data['accessory_type'] == type;
                })
                .length;
          }

          final docs = allDocs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            if (_selectedCategory == 'الكل') {
              return data['category'] != 'إكسسوارات';
            }
            if (_selectedCategory == 'إكسسوارات') {
              final isAcc = data['category'] == 'إكسسوارات';
              if (_selectedAccessoryType != 'الكل') {
                return isAcc &&
                    data['accessory_type'] == _selectedAccessoryType;
              }
              return isAcc;
            }
            return data['category'] == _selectedCategory;
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: GalleryHero(
                  title: 'صور المعرض',
                  subtitle:
                      'راجع الصور اللي اترفعت، عدّل بياناتها، أو احذف اللي مش '
                      'عاجبك — والتغيير بيظهر للعملاء فورًا.',
                  icon: Icons.collections_rounded,
                  stats: [
                    GalleryStat(
                      label: 'إجمالي',
                      value: '${allDocs.length}',
                      color: AppPalette.gold,
                    ),
                    GalleryStat(
                      label: 'ستائر',
                      value: '$curtains',
                      color: AppPalette.sky,
                    ),
                    GalleryStat(
                      label: 'إكسسوارات',
                      value: '$accessories',
                      color: AppPalette.violet,
                    ),
                    GalleryStat(
                      label: 'معروض',
                      value: '${docs.length}',
                      color: AppPalette.green,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GalleryFilterBar(
                  items: _categories,
                  selected: _selectedCategory,
                  counts: categoryCounts,
                  onSelected: (value) => setState(() {
                    _selectedCategory = value;
                    _selectedAccessoryType = 'الكل';
                  }),
                ),
              ),
              if (_selectedCategory == 'إكسسوارات') ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GalleryFilterBar(
                    items: _accessoryTypes,
                    selected: _selectedAccessoryType,
                    counts: accessoryCounts,
                    onSelected: (value) =>
                        setState(() => _selectedAccessoryType = value),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Expanded(
                child: docs.isEmpty
                    ? GalleryEmptyState(
                        icon: _selectedCategory == 'إكسسوارات'
                            ? Icons.category_rounded
                            : Icons.photo_library_outlined,
                        title: 'مفيش صور في القسم ده',
                        message: _selectedCategory == 'الكل'
                            ? 'ارفع أول صور للشغل عشان تظهر في المعرض '
                                  'وتوصل للعملاء.'
                            : 'جرّب قسم تاني، أو ارفع صور جديدة للقسم ده.',
                        actionLabel: 'رفع صور جديدة',
                        onAction: _openUpload,
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisExtent: 208,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                            ),
                        itemCount: docs.length,
                        itemBuilder: (context, i) =>
                            _ImageCard(
                              doc: docs[i],
                              onPreview: () => _previewImage(docs[i]),
                              onEdit: () => _showEditSheet(docs[i]),
                              onDelete:
                                  AdminAuthService.effectiveRole
                                      .canDeleteGallery
                                  ? () => _deleteImage(docs[i].id)
                                  : null,
                            ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sheetLabel(String text) => Text(
    text,
    style: TextStyle(
      fontFamily: 'Cairo',
      fontSize: 11.5,
      fontWeight: FontWeight.w800,
      color: AppPalette.muted,
    ),
  );

  Widget _editPill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppPalette.gold.withValues(alpha: 0.16)
                : AppPalette.panel,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected ? AppPalette.gold : AppPalette.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: selected ? AppPalette.goldLight : AppPalette.text,
            ),
          ),
        ),
      ),
    );
  }

  Widget _dropdown(
    String? value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: AppPalette.panel,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppPalette.line),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: AppPalette.panel,
          borderRadius: BorderRadius.circular(13),
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppPalette.gold,
          ),
          style: TextStyle(
            fontFamily: 'Cairo',
            color: AppPalette.text,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          items: [
            for (final item in items)
              DropdownMenuItem(value: item, child: Text(item)),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

/// كارت صورة واحدة جوه شبكة الإدارة.
class _ImageCard extends StatelessWidget {
  const _ImageCard({
    required this.doc,
    required this.onPreview,
    required this.onEdit,
    this.onDelete,
  });

  final DocumentSnapshot doc;
  final VoidCallback onPreview;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final url = data['url']?.toString() ?? '';
    final category = data['category']?.toString() ?? '—';
    final isAccessory = category == 'إكسسوارات';
    final detail = isAccessory
        ? (data['accessory_type']?.toString() ?? 'بدون نوع')
        : [
            data['heavy_fabric']?.toString(),
            data['light_fabric']?.toString(),
          ].whereType<String>().where((e) => e.isNotEmpty).join(' + ');
    final rating = (data['rating'] as num?)?.toDouble() ?? 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: onPreview,
        child: Ink(
          decoration: BoxDecoration(
            color: AppPalette.panel,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: AppPalette.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(
                        imageUrl: ImageUrl.thumbnail(url),
                        fit: BoxFit.cover,
                        placeholder: (_, _) => Container(
                          color: AppPalette.panel2,
                        ),
                        errorWidget: (_, _, _) => Container(
                          color: AppPalette.panel2,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: AppPalette.muted,
                          ),
                        ),
                      ),
                      if (rating > 0)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  size: 11,
                                  color: AppPalette.gold,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  rating.toStringAsFixed(
                                    rating == rating.roundToDouble() ? 0 : 1,
                                  ),
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: AppPalette.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (isAccessory
                                    ? AppPalette.violet
                                    : AppPalette.sky)
                                .withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isAccessory ? 'إكسسوار' : category,
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(9, 7, 6, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        detail.isEmpty ? 'بدون تفاصيل' : detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 9.5,
                          color: AppPalette.muted,
                        ),
                      ),
                    ),
                    _action(
                      icon: Icons.edit_outlined,
                      color: AppPalette.gold,
                      tooltip: 'تعديل',
                      onTap: onEdit,
                    ),
                    if (onDelete != null)
                      _action(
                        icon: Icons.delete_outline_rounded,
                        color: AppPalette.red,
                        tooltip: 'حذف',
                        onTap: onDelete!,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _action({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Icon(icon, size: 17, color: color),
        ),
      ),
    );
  }
}
