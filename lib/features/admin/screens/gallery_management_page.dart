import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/image_url.dart';
import '../../auth/admin_auth_service.dart';
import '../data/gallery_options.dart';
import '../widgets/gallery_ui.dart';
import 'upload_image_page.dart';

/// إدارة صور المعرض: بحث، فلاتر بعدّادات، تحديد متعدد، وتعديل/حذف سريع.
class GalleryManagementPage extends StatefulWidget {
  const GalleryManagementPage({super.key});

  @override
  State<GalleryManagementPage> createState() => _GalleryManagementPageState();
}

class _GalleryManagementPageState extends State<GalleryManagementPage> {
  String _selectedCategory = GalleryOptions.all;
  String _selectedAccessoryType = GalleryOptions.all;

  final TextEditingController _searchController = TextEditingController();
  String _search = '';

  bool _selectionMode = false;
  final Set<String> _selectedIds = {};
  bool _isBulkDeleting = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _canDelete => AdminAuthService.effectiveRole.canDeleteGallery;

  bool _matchesSearch(DocumentSnapshot doc) {
    if (_search.trim().isEmpty) return true;
    final data = doc.data() as Map<String, dynamic>;
    final query = _search.trim().toLowerCase();
    final fields = [
      data['category'],
      data['accessory_type'],
      data['heavy_fabric'],
      data['light_fabric'],
    ];
    return fields.any(
      (value) => value != null && value.toString().toLowerCase().contains(query),
    );
  }

  bool _matchesCategory(DocumentSnapshot doc) {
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
  }

  void _exitSelection() {
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelection(DocumentSnapshot doc) {
    setState(() {
      _selectionMode = true;
      if (!_selectedIds.remove(doc.id)) {
        _selectedIds.add(doc.id);
      }
      if (_selectedIds.isEmpty) _selectionMode = false;
    });
  }

  Future<void> _deleteSelected() async {
    if (_selectedIds.isEmpty || _isBulkDeleting) return;

    final count = _selectedIds.length;
    final confirm = await _confirm(
      title: 'حذف $count صورة؟',
      message: 'الصور المحددة هتتشال من المعرض نهائيًا، ومش هتظهر للعملاء تاني.',
      confirmLabel: 'حذف الكل',
    );
    if (confirm != true || !mounted) return;

    setState(() => _isBulkDeleting = true);
    var deleted = 0;
    for (final id in _selectedIds.toList()) {
      try {
        final ref = FirebaseFirestore.instance
            .collection('gallery_images')
            .doc(id);
        String? url;
        try {
          url = (await ref.get()).data()?['url']?.toString();
        } catch (_) {}
        await ref.delete();
        if (url != null && url.isNotEmpty) {
          await CloudinaryService.deleteByUrl(url);
        }
        deleted++;
      } catch (error) {
        debugPrint('Bulk delete failed for $id: $error');
      }
    }

    if (!mounted) return;
    setState(() {
      _isBulkDeleting = false;
      _selectionMode = false;
      _selectedIds.clear();
    });
    GalleryUi.snack(
      context,
      deleted == count
          ? 'تم حذف $deleted صورة'
          : 'تم حذف $deleted من $count صورة',
      error: deleted != count,
    );
  }

  Future<void> _deleteImage(String docId) async {
    final confirm = await _confirm(
      title: 'حذف الصورة؟',
      message: 'الصورة هتتشال من المعرض نهائيًا، ومش هتظهر للعملاء تاني.',
      confirmLabel: 'حذف',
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

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppPalette.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: AppPalette.red.withValues(alpha: 0.4)),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontFamily: 'Cairo',
              color: AppPalette.text,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: Text(
            message,
            style: TextStyle(
              fontFamily: 'Cairo',
              color: AppPalette.muted,
              fontSize: 12,
              height: 1.6,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                'إلغاء',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: AppPalette.muted,
                ),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.red,
                foregroundColor: Colors.white,
              ),
              child: Text(
                confirmLabel,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return result == true;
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
          final isAccessory = GalleryOptions.isAccessory(cat);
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
                                for (final key in GalleryOptions.categories
                                    .where(
                                      (x) => x != GalleryOptions.all,
                                    ))
                                  _editPill(
                                    label: key,
                                    selected: cat == key,
                                    onTap: () => setSheet(() {
                                      cat = key;
                                      if (GalleryOptions.isAccessory(cat)) {
                                        heavy = null;
                                        light = null;
                                        accType ??=
                                            GalleryOptions.accessoryTypeValues
                                                .first;
                                      } else {
                                        accType = null;
                                        heavy ??=
                                            GalleryOptions.heavyFabrics.first;
                                      }
                                    }),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            if (isAccessory) ...[
                              _sheetLabel('نوع الإكسسوار'),
                              const SizedBox(height: 6),
                              _dropdown(
                                accType,
                                GalleryOptions.accessoryTypeValues,
                                (v) => setSheet(() => accType = v),
                              ),
                            ] else ...[
                              _sheetLabel('القماش الثقيل'),
                              const SizedBox(height: 6),
                              _dropdown(
                                heavy,
                                GalleryOptions.heavyFabrics,
                                (v) => setSheet(() => heavy = v),
                              ),
                              const SizedBox(height: 14),
                              _sheetLabel('القماش الخفيف'),
                              const SizedBox(height: 6),
                              _dropdown(
                                light,
                                GalleryOptions.lightFabrics,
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
          _selectionMode ? 'تم تحديد ${_selectedIds.length}' : 'إدارة المعرض',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w900,
            fontSize: 17,
            color: AppPalette.text,
          ),
        ),
        actions: [
          if (_selectionMode) ...[
            IconButton(
              tooltip: 'إلغاء التحديد',
              onPressed: _isBulkDeleting ? null : _exitSelection,
              icon: const Icon(Icons.close_rounded),
            ),
            if (_canDelete)
              IconButton(
                tooltip: 'حذف المحدد',
                onPressed: _isBulkDeleting
                    ? null
                    : () => _deleteSelected(),
                icon: _isBulkDeleting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        Icons.delete_sweep_rounded,
                        color: AppPalette.red,
                      ),
              ),
            const SizedBox(width: 6),
          ] else ...[
            IconButton(
              tooltip: 'رفع صور',
              onPressed: _openUpload,
              icon: Icon(
                Icons.add_photo_alternate_rounded,
                color: AppPalette.gold,
              ),
            ),
            const SizedBox(width: 6),
          ],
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

          final searched = allDocs.where(_matchesSearch).toList();

          final curtains = searched
              .where(
                (d) => !GalleryOptions.isAccessory(
                  (d.data() as Map<String, dynamic>)['category']?.toString(),
                ),
              )
              .length;
          final accessories = searched.length - curtains;

          final categoryCounts = <String, int>{};
          for (final category in GalleryOptions.categories) {
            if (category == GalleryOptions.all) {
              categoryCounts[category] = curtains;
            } else if (GalleryOptions.isAccessory(category)) {
              categoryCounts[category] = accessories;
            } else {
              categoryCounts[category] = searched
                  .where(
                    (d) =>
                        (d.data() as Map<String, dynamic>)['category'] ==
                        category,
                  )
                  .length;
            }
          }

          final accessoryCounts = <String, int>{};
          for (final type in GalleryOptions.accessoryTypes) {
            accessoryCounts[type] = searched
                .where((d) {
                  final data = d.data() as Map<String, dynamic>;
                  if (!GalleryOptions.isAccessory(
                    data['category']?.toString(),
                  )) {
                    return false;
                  }
                  return type == GalleryOptions.all ||
                      data['accessory_type'] == type;
                })
                .length;
          }

          final docs = searched.where(_matchesCategory).toList();
          final allVisibleSelected =
              docs.isNotEmpty &&
              docs.every((d) => _selectedIds.contains(d.id));

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_selectionMode)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: GalleryHero(
                    title: 'صور المعرض',
                    subtitle:
                        'ابحث، راجع، عدّل أو احذف — وحدد كذا صورة مرة واحدة '
                        'لتنظيف سريع.',
                    icon: Icons.collections_rounded,
                    stats: [
                      GalleryStat(
                        label: 'إجمالي',
                        value: '${searched.length}',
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
                )
              else
                _selectionBar(
                  count: docs.length,
                  allSelected: allVisibleSelected,
                  onSelectAll: () => setState(() {
                    if (allVisibleSelected) {
                      _selectedIds.removeAll(docs.map((d) => d.id));
                      _selectionMode = _selectedIds.isNotEmpty;
                    } else {
                      _selectedIds.addAll(docs.map((d) => d.id));
                    }
                  }),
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
                    _selectedIds.clear();
                    _selectionMode = false;
                  }),
                ),
              ),
              if (_selectedCategory == GalleryOptions.accessories) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GalleryFilterBar(
                    items: GalleryOptions.accessoryTypes,
                    selected: _selectedAccessoryType,
                    counts: accessoryCounts,
                    onSelected: (value) => setState(() {
                      _selectedAccessoryType = value;
                      _selectedIds.clear();
                      _selectionMode = false;
                    }),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _searchField(),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: docs.isEmpty
                    ? GalleryEmptyState(
                        icon: _search.isNotEmpty
                            ? Icons.search_off_rounded
                            : (_selectedCategory == GalleryOptions.accessories
                                  ? Icons.category_rounded
                                  : Icons.photo_library_outlined),
                        title: _search.isNotEmpty
                            ? 'مفيش نتائج للبحث ده'
                            : 'مفيش صور في القسم ده',
                        message: _search.isNotEmpty
                            ? 'جرّب كلمة تانية، أو امسح البحث تشوف كل الصور.'
                            : (_selectedCategory == GalleryOptions.all
                                  ? 'ارفع أول صور للشغل عشان تظهر في المعرض '
                                        'وتوصل للعملاء.'
                                  : 'جرّب قسم تاني، أو ارفع صور جديدة للقسم ده.'),
                        actionLabel: 'رفع صور جديدة',
                        onAction: _openUpload,
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisExtent: 208,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                            ),
                        itemCount: docs.length,
                        itemBuilder: (context, i) {
                          final doc = docs[i];
                          final selected = _selectedIds.contains(doc.id);
                          return _ImageCard(
                            doc: doc,
                            selectionMode: _selectionMode,
                            selected: selected,
                            onTap: () {
                              if (_selectionMode) {
                                _toggleSelection(doc);
                              } else {
                                _previewImage(doc);
                              }
                            },
                            onLongPress: () => _toggleSelection(doc),
                            onEdit: _showEditSheet,
                            onDelete:
                                AdminAuthService.effectiveRole
                                    .canDeleteGallery
                                ? _deleteImage
                                : null,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _selectionBar({
    required int count,
    required bool allSelected,
    required VoidCallback onSelectAll,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppPalette.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppPalette.gold.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: AppPalette.gold,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${_selectedIds.length} صورة محددة',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: AppPalette.text,
              ),
            ),
          ),
          TextButton(
            onPressed: count == 0 ? null : onSelectAll,
            style: TextButton.styleFrom(
              foregroundColor: AppPalette.gold,
              visualDensity: VisualDensity.compact,
            ),
            child: Text(
              allSelected ? 'إلغاء الكل' : 'تحديد المعروض ($count)',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchField() {
    return Container(
      decoration: BoxDecoration(
        color: AppPalette.panel,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppPalette.line),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() {
          _search = value;
          if (_selectionMode) {
            _selectedIds.clear();
            _selectionMode = false;
          }
        }),
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 12,
          color: AppPalette.text,
        ),
        decoration: InputDecoration(
          hintText: 'ابحث بالقسم أو نوع القماش أو الإكسسوار',
          hintStyle: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 11,
            color: AppPalette.muted,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 19,
            color: AppPalette.gold,
          ),
          suffixIcon: _search.isEmpty
              ? null
              : IconButton(
                  tooltip: 'مسح البحث',
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _search = '');
                  },
                  icon: Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: AppPalette.muted,
                  ),
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
        ),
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
    required this.onTap,
    required this.onLongPress,
    required this.onEdit,
    this.onDelete,
    this.selectionMode = false,
    this.selected = false,
  });

  final DocumentSnapshot doc;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final ValueChanged<DocumentSnapshot> onEdit;
  final ValueChanged<String>? onDelete;
  final bool selectionMode;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final url = data['url']?.toString() ?? '';
    final category = data['category']?.toString() ?? '—';
    final isAccessory = GalleryOptions.isAccessory(category);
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
        onTap: onTap,
        onLongPress: onLongPress,
        child: Ink(
          decoration: BoxDecoration(
            color: AppPalette.panel,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: selected ? AppPalette.gold : AppPalette.line,
              width: selected ? 2 : 1,
            ),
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
                      if (selectionMode)
                        Positioned.fill(
                          child: Container(
                            color: selected
                                ? AppPalette.gold.withValues(alpha: 0.16)
                                : Colors.black.withValues(alpha: 0.18),
                            alignment: Alignment.center,
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected
                                    ? AppPalette.gold
                                    : Colors.black.withValues(alpha: 0.45),
                                border: Border.all(
                                  color: selected
                                      ? AppPalette.gold
                                      : AppPalette.text.withValues(alpha: 0.7),
                                  width: 1.6,
                                ),
                              ),
                              child: selected
                                  ? Icon(
                                      Icons.check_rounded,
                                      color: AppColors.bgDark,
                                      size: 19,
                                    )
                                  : null,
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
                    if (!selectionMode) ...[
                      _action(
                        icon: Icons.edit_outlined,
                        color: AppPalette.gold,
                        tooltip: 'تعديل',
                        onTap: () => onEdit(doc),
                      ),
                      if (onDelete != null)
                        _action(
                          icon: Icons.delete_outline_rounded,
                          color: AppPalette.red,
                          tooltip: 'حذف',
                          onTap: () => onDelete!(doc.id),
                        ),
                    ],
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
