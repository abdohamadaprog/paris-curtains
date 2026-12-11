import 'package:cached_network_image/cached_network_image.dart';
import '../theme/admin_lux.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/gallery_flags.dart';
import '../../../core/utils/image_url.dart';
import '../../../core/utils/responsive.dart';
import '../../auth/admin_auth_service.dart';
import '../data/gallery_admin_ops.dart';
import '../data/gallery_options.dart';
import '../widgets/add_option_dialog.dart';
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
  String? _heavyFilter;
  String? _lightFilter;

  final TextEditingController _searchController = TextEditingController();
  String _search = '';

  bool _selectionMode = false;
  final Set<String> _selectedIds = {};
  bool _isBulkDeleting = false;

  @override
  void initState() {
    super.initState();
    GalleryOptions.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _canDelete => AdminAuthService.effectiveRole.canDeleteGallery;

  bool get _hasFabricFilter => _heavyFilter != null || _lightFilter != null;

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
      (value) =>
          value != null && value.toString().toLowerCase().contains(query),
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

  /// فلتر القماش (ثقيل/خفيف) — بيشتغل فوق القسم المختار.
  bool _matchesFabric(DocumentSnapshot doc) {
    if (!_hasFabricFilter) return true;
    final data = doc.data() as Map<String, dynamic>;
    if (_heavyFilter != null && data['heavy_fabric'] != _heavyFilter) {
      return false;
    }
    if (_lightFilter != null && data['light_fabric'] != _lightFilter) {
      return false;
    }
    return true;
  }

  void _clearFabricFilters() {
    setState(() {
      _heavyFilter = null;
      _lightFilter = null;
      _selectedIds.clear();
      _selectionMode = false;
    });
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
      title: 'نقل $count صورة للسلة؟',
      message:
          'الصور هتتشال من المعرض فورًا وتفضل في «سلة المحذوفات»، وتقدر '
          'ترجّعها في أي وقت.',
      confirmLabel: 'نقل للسلة',
    );
    if (confirm != true || !mounted) return;

    final ids = _selectedIds.toList();
    setState(() => _isBulkDeleting = true);
    var moved = 0;
    try {
      await GalleryAdminOps.softDelete(ids);
      moved = ids.length;
    } catch (error) {
      debugPrint('Bulk soft delete failed: $error');
    }

    if (!mounted) return;
    setState(() {
      _isBulkDeleting = false;
      _selectionMode = false;
      _selectedIds.clear();
    });
    _showUndoSnack(
      moved == count
          ? 'تم نقل $moved صورة للسلة'
          : 'تم نقل $moved من $count صورة',
      moved > 0 ? ids : const [],
      error: moved != count,
    );
  }

  Future<void> _deleteImage(String docId) async {
    final confirm = await _confirm(
      title: 'نقل الصورة للسلة؟',
      message:
          'الصورة هتتشال من المعرض فورًا، وتفضل في «سلة المحذوفات» لحد ما '
          'ترجّعها أو تمسحها نهائي.',
      confirmLabel: 'نقل للسلة',
    );
    if (!mounted || confirm != true) return;

    try {
      await GalleryAdminOps.softDelete([docId]);
      if (mounted) {
        _showUndoSnack('تم نقل الصورة للسلة', [docId], error: false);
      }
    } catch (error) {
      debugPrint('Soft delete failed: $error');
      if (mounted) {
        GalleryUi.snack(context, 'تعذر حذف الصورة، جرّب تاني', error: true);
      }
    }
  }

  /// إخفاء/إظهار الصورة من غير ما تتحذف — العميل مش بيشوف المخفي.
  Future<void> _toggleHidden(DocumentSnapshot doc) async {
    final hidden = galleryIsHidden(doc.data() as Map<String, dynamic>);
    try {
      await GalleryAdminOps.setHidden(doc.id, !hidden);
      if (!mounted) return;
      GalleryUi.snack(
        context,
        hidden ? 'الصورة بقت ظاهرة في المعرض' : 'تم إخفاء الصورة من المعرض',
      );
    } catch (error) {
      debugPrint('Toggle hidden failed: $error');
      if (mounted) {
        GalleryUi.snack(context, 'تعذر تغيير حالة الصورة', error: true);
      }
    }
  }

  void _showUndoSnack(String message, List<String> ids, {required bool error}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AdminLux.panel,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: (error ? AdminLux.red : AdminLux.green).withValues(
                alpha: 0.45,
              ),
            ),
          ),
          content: Row(
            children: [
              Icon(
                error
                    ? Icons.error_outline_rounded
                    : Icons.delete_sweep_rounded,
                size: 19,
                color: error ? AdminLux.red : AdminLux.green,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  message,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    color: AdminLux.text,
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
          action: ids.isEmpty
              ? null
              : SnackBarAction(
                  label: 'تراجع',
                  textColor: AdminLux.gold,
                  onPressed: () {
                    GalleryAdminOps.restore(ids).then((_) {
                      if (!mounted) return;
                      GalleryUi.snack(context, 'تم ترجيع الصور للمعرض');
                    });
                  },
                ),
        ),
      );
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
          backgroundColor: AdminLux.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: AdminLux.red.withValues(alpha: 0.4)),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontFamily: 'Cairo',
              color: AdminLux.text,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: Text(
            message,
            style: TextStyle(
              fontFamily: 'Cairo',
              color: AdminLux.muted,
              fontSize: 12,
              height: 1.6,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                'إلغاء',
                style: TextStyle(fontFamily: 'Cairo', color: AdminLux.muted),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: AdminLux.red,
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
    var visible = !galleryIsHidden(data);
    var cover = galleryIsCover(data);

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
                color: AdminLux.bg,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
                border: Border(
                  top: BorderSide(color: AdminLux.gold.withValues(alpha: 0.35)),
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
                        color: AdminLux.line,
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
                                    color: AdminLux.text,
                                  ),
                                ),
                                Text(
                                  'التعديل بيظهر في المعرض فورًا',
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 10.5,
                                    color: AdminLux.muted,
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
                              color: AdminLux.muted,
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
                                for (final key
                                    in GalleryOptions.categories.where(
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
                                        accType ??= GalleryOptions
                                            .accessoryTypeValues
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
                                onAdd: () async {
                                  final name = await showAddOptionDialog(
                                    context,
                                    title: 'نوع إكسسوار جديد',
                                    subtitle:
                                        'هيتحفظ على السحابة ويظهر على كل الأجهزة.',
                                    hint: 'مثال: تراك مخفي',
                                    existing: GalleryOptions.accessoryTypes,
                                  );
                                  if (name == null) return;
                                  await GalleryOptions.addAccessoryType(name);
                                  if (!context.mounted) return;
                                  setSheet(() => accType = name);
                                },
                              ),
                            ] else ...[
                              _sheetLabel('القماش الثقيل'),
                              const SizedBox(height: 6),
                              _dropdown(
                                heavy,
                                GalleryOptions.heavyFabrics,
                                (v) => setSheet(() => heavy = v),
                                onAdd: () async {
                                  final name = await showAddOptionDialog(
                                    context,
                                    title: 'قماش ثقيل جديد',
                                    subtitle:
                                        'هيتحفظ على السحابة ويظهر على كل الأجهزة.',
                                    hint: 'مثال: قطيفة ملكي',
                                    existing: GalleryOptions.heavyFabrics,
                                  );
                                  if (name == null) return;
                                  await GalleryOptions.addFabric(
                                    name: name,
                                    heavy: true,
                                  );
                                  if (!context.mounted) return;
                                  setSheet(() => heavy = name);
                                },
                              ),
                              const SizedBox(height: 14),
                              _sheetLabel('القماش الخفيف'),
                              const SizedBox(height: 6),
                              _dropdown(
                                light,
                                GalleryOptions.lightFabrics,
                                (v) => setSheet(() => light = v),
                                onAdd: () async {
                                  final name = await showAddOptionDialog(
                                    context,
                                    title: 'قماش خفيف جديد',
                                    subtitle:
                                        'هيتحفظ على السحابة ويظهر على كل الأجهزة.',
                                    hint: 'مثال: شيفون مطرز',
                                    existing: GalleryOptions.lightFabrics,
                                  );
                                  if (name == null) return;
                                  await GalleryOptions.addFabric(
                                    name: name,
                                    heavy: false,
                                  );
                                  if (!context.mounted) return;
                                  setSheet(() => light = name);
                                },
                              ),
                            ],
                            const SizedBox(height: 18),
                            _sheetLabel('ظهور الصورة'),
                            const SizedBox(height: 8),
                            _switchTile(
                              icon: visible
                                  ? Icons.visibility_rounded
                                  : Icons.visibility_off_rounded,
                              color: visible ? AdminLux.green : AdminLux.orange,
                              title: 'ظهور في المعرض',
                              subtitle: visible
                                  ? 'الصورة ظاهرة للعملاء دلوقتي'
                                  : 'الصورة مخفية — مش بتظهر للعملاء',
                              value: visible,
                              onChanged: (v) => setSheet(() => visible = v),
                            ),
                            const SizedBox(height: 10),
                            _switchTile(
                              icon: Icons.photo_size_select_large_rounded,
                              color: AdminLux.gold,
                              title: 'صورة الغلاف',
                              subtitle: cover
                                  ? 'دي الصورة الكبيرة الأولى في الرئيسية'
                                  : 'خليها أول صورة كبيرة في الرئيسية',
                              value: cover,
                              onChanged: (v) => setSheet(() => cover = v),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                      decoration: BoxDecoration(
                        color: AdminLux.panel,
                        border: Border(top: BorderSide(color: AdminLux.line)),
                      ),
                      child: SizedBox(
                        height: 48,
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AdminLux.gold,
                            foregroundColor: AppColors.bgDark,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () async {
                            try {
                              await doc.reference.update({
                                'category': cat,
                                'accessory_type': accType,
                                'heavy_fabric': heavy,
                                'light_fabric': light,
                                kGalleryHiddenField: !visible,
                              });
                              if (cover != galleryIsCover(data)) {
                                await GalleryAdminOps.setCover(doc.id, cover);
                              }
                            } catch (error) {
                              debugPrint('Save image edit failed: $error');
                              if (!mounted) return;
                              GalleryUi.snack(
                                this.context,
                                'تعذر حفظ التعديلات، جرّب تاني',
                                error: true,
                              );
                              return;
                            }
                            if (!mounted) return;
                            Navigator.of(this.context).pop();
                            GalleryUi.snack(this.context, 'تم حفظ التعديلات');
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
                icon: Icon(Icons.close_rounded, color: AdminLux.text),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: double.infinity,
                height: MediaQuery.of(context).size.height * 0.7,
                child: url == null || url.isEmpty
                    ? Icon(Icons.broken_image_outlined, color: AdminLux.muted)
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
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const UploadImagePage()));
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // يعيد البناء عند تغيير الثيم

    return Scaffold(
      backgroundColor: AdminLux.bg,
      appBar: AppBar(
        backgroundColor: AdminLux.bg,
        foregroundColor: AdminLux.text,
        elevation: 0,
        title: Text(
          _selectionMode ? 'تم تحديد ${_selectedIds.length}' : 'إدارة المعرض',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w900,
            fontSize: 17,
            color: AdminLux.text,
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
                tooltip: 'نقل المحدد للسلة',
                onPressed: _isBulkDeleting ? null : () => _deleteSelected(),
                icon: _isBulkDeleting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(Icons.delete_sweep_rounded, color: AdminLux.red),
              ),
            const SizedBox(width: 6),
          ] else ...[
            IconButton(
              tooltip: 'رفع صور',
              onPressed: _openUpload,
              icon: Icon(
                Icons.add_photo_alternate_rounded,
                color: AdminLux.gold,
              ),
            ),
            const SizedBox(width: 6),
          ],
        ],
      ),
      body: Responsive.center(
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('gallery_images')
              .snapshots(),
          builder: (context, snap) {
            if (!snap.hasData) {
              return Center(
                child: CircularProgressIndicator(color: AdminLux.gold),
              );
            }

            final allDocs =
                snap.data!.docs
                    .where(
                      (d) =>
                          !galleryIsDeleted(d.data() as Map<String, dynamic>),
                    )
                    .toList()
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
              accessoryCounts[type] = searched.where((d) {
                final data = d.data() as Map<String, dynamic>;
                if (!GalleryOptions.isAccessory(data['category']?.toString())) {
                  return false;
                }
                return type == GalleryOptions.all ||
                    data['accessory_type'] == type;
              }).length;
            }

            final docs = searched.where(_matchesCategory).toList();
            final filteredDocs = docs.where(_matchesFabric).toList();
            final hasFabricFilter = _hasFabricFilter;

            bool lightMatches(DocumentSnapshot d) =>
                _lightFilter == null ||
                (d.data() as Map<String, dynamic>)['light_fabric'] ==
                    _lightFilter;
            bool heavyMatches(DocumentSnapshot d) =>
                _heavyFilter == null ||
                (d.data() as Map<String, dynamic>)['heavy_fabric'] ==
                    _heavyFilter;

            final heavyCounts = <String, int>{};
            final lightCounts = <String, int>{};
            if (!GalleryOptions.isAccessory(_selectedCategory)) {
              final forHeavy = docs.where(lightMatches);
              heavyCounts[GalleryOptions.all] = forHeavy
                  .where(
                    (d) =>
                        ((d.data() as Map<String, dynamic>)['heavy_fabric']
                                    ?.toString() ??
                                '')
                            .isNotEmpty,
                  )
                  .length;
              for (final fabric in GalleryOptions.heavyFabrics) {
                heavyCounts[fabric] = forHeavy
                    .where(
                      (d) =>
                          (d.data() as Map<String, dynamic>)['heavy_fabric'] ==
                          fabric,
                    )
                    .length;
              }

              final forLight = docs.where(heavyMatches);
              lightCounts[GalleryOptions.all] = forLight
                  .where(
                    (d) =>
                        ((d.data() as Map<String, dynamic>)['light_fabric']
                                    ?.toString() ??
                                '')
                            .isNotEmpty,
                  )
                  .length;
              for (final fabric in GalleryOptions.lightFabrics) {
                lightCounts[fabric] = forLight
                    .where(
                      (d) =>
                          (d.data() as Map<String, dynamic>)['light_fabric'] ==
                          fabric,
                    )
                    .length;
              }
            }

            final allVisibleSelected =
                filteredDocs.isNotEmpty &&
                filteredDocs.every((d) => _selectedIds.contains(d.id));

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!_selectionMode)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: GalleryHero(
                      title: 'صور المعرض',
                      subtitle:
                          'ابحث، راجع، اخفي أو انقل للسلة — وحدد كذا صورة مرة واحدة '
                          'لتنظيف سريع.',
                      icon: Icons.collections_rounded,
                      stats: [
                        GalleryStat(
                          label: 'إجمالي',
                          value: '${searched.length}',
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
                          value: '${filteredDocs.length}',
                          color: AdminLux.green,
                        ),
                      ],
                    ),
                  )
                else
                  _selectionBar(
                    count: filteredDocs.length,
                    allSelected: allVisibleSelected,
                    onSelectAll: () => setState(() {
                      if (allVisibleSelected) {
                        _selectedIds.removeAll(filteredDocs.map((d) => d.id));
                        _selectionMode = _selectedIds.isNotEmpty;
                      } else {
                        _selectedIds.addAll(filteredDocs.map((d) => d.id));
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
                      if (GalleryOptions.isAccessory(value)) {
                        _heavyFilter = null;
                        _lightFilter = null;
                      }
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
                  child: Row(
                    children: [
                      Expanded(child: _searchField()),
                      if (!GalleryOptions.isAccessory(_selectedCategory)) ...[
                        const SizedBox(width: 8),
                        _filterButton(
                          activeCount: [
                            _heavyFilter,
                            _lightFilter,
                          ].whereType<String>().length,
                          onTap: () => _openFilterSheet(
                            heavyCounts: heavyCounts,
                            lightCounts: lightCounts,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (hasFabricFilter &&
                    !GalleryOptions.isAccessory(_selectedCategory)) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _activeFiltersRow(),
                  ),
                ],
                const SizedBox(height: 10),
                Expanded(
                  child: filteredDocs.isEmpty
                      ? GalleryEmptyState(
                          icon: _search.isNotEmpty
                              ? Icons.search_off_rounded
                              : (hasFabricFilter
                                    ? Icons.filter_alt_off_rounded
                                    : (_selectedCategory ==
                                              GalleryOptions.accessories
                                          ? Icons.category_rounded
                                          : Icons.photo_library_outlined)),
                          title: _search.isNotEmpty
                              ? 'مفيش نتائج للبحث ده'
                              : (hasFabricFilter
                                    ? 'مفيش صور بالمواصفات دي'
                                    : 'مفيش صور في القسم ده'),
                          message: _search.isNotEmpty
                              ? 'جرّب كلمة تانية، أو امسح البحث تشوف كل الصور.'
                              : (hasFabricFilter
                                    ? 'غيّر فلتر القماش أو امسحه تشوف كل صور '
                                          'القسم.'
                                    : (_selectedCategory == GalleryOptions.all
                                          ? 'ارفع أول صور للشغل عشان تظهر في '
                                                'المعرض وتوصل للعملاء.'
                                          : 'جرّب قسم تاني، أو ارفع صور جديدة '
                                                'للقسم ده.')),
                          actionLabel: hasFabricFilter
                              ? 'مسح فلتر القماش'
                              : 'رفع صور جديدة',
                          onAction: hasFabricFilter
                              ? _clearFabricFilters
                              : _openUpload,
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: Responsive.gridCount(
                                  context,
                                  phone: 2,
                                  tablet: 3,
                                  desktop: 4,
                                ),
                                mainAxisExtent: Responsive.value(
                                  context,
                                  phone: 208.0,
                                  tablet: 210.0,
                                  desktop: 220.0,
                                ),
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                              ),
                          itemCount: filteredDocs.length,
                          itemBuilder: (context, i) {
                            final doc = filteredDocs[i];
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
                              onToggleHidden: _toggleHidden,
                              onDelete:
                                  AdminAuthService
                                      .effectiveRole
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
        color: AdminLux.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminLux.gold.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_rounded, color: AdminLux.gold, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${_selectedIds.length} صورة محددة',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: AdminLux.text,
              ),
            ),
          ),
          TextButton(
            onPressed: count == 0 ? null : onSelectAll,
            style: TextButton.styleFrom(
              foregroundColor: AdminLux.gold,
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
        color: AdminLux.panel,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AdminLux.line),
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
          color: AdminLux.text,
        ),
        decoration: InputDecoration(
          hintText: 'ابحث بالقسم أو نوع القماش أو الإكسسوار',
          hintStyle: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 11,
            color: AdminLux.muted,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 19,
            color: AdminLux.gold,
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
                    color: AdminLux.muted,
                  ),
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
        ),
      ),
    );
  }

  /// زر فلتر القماش جنب البحث.
  Widget _filterButton({
    required int activeCount,
    required VoidCallback onTap,
  }) {
    final active = activeCount > 0;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          height: 47,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: active
                ? AdminLux.gold.withValues(alpha: 0.14)
                : AdminLux.panel,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: active ? AdminLux.gold : AdminLux.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.tune_rounded,
                size: 18,
                color: active ? AdminLux.gold : AdminLux.muted,
              ),
              const SizedBox(width: 5),
              Text(
                'فلتر القماش',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: active ? AdminLux.gold : AdminLux.text,
                ),
              ),
              if (active) ...[
                const SizedBox(width: 5),
                Container(
                  width: 17,
                  height: 17,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AdminLux.gold,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$activeCount',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: AppColors.bgDark,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// شرائح الفلاتر النشطة تحت البحث مع إمكانية مسحها.
  Widget _activeFiltersRow() {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        if (_heavyFilter != null)
          _activeChip(
            'ثقيل: $_heavyFilter',
            onRemove: () => setState(() {
              _heavyFilter = null;
              _selectedIds.clear();
              _selectionMode = false;
            }),
          ),
        if (_lightFilter != null)
          _activeChip(
            'خفيف: $_lightFilter',
            onRemove: () => setState(() {
              _lightFilter = null;
              _selectedIds.clear();
              _selectionMode = false;
            }),
          ),
        _activeChip('مسح الفلتر', onRemove: _clearFabricFilters, isClear: true),
      ],
    );
  }

  Widget _activeChip(
    String label, {
    required VoidCallback onRemove,
    bool isClear = false,
  }) {
    final color = isClear ? AdminLux.muted : AdminLux.gold;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onRemove,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.close_rounded, size: 12, color: color),
            ],
          ),
        ),
      ),
    );
  }

  /// شيت فلترة القماش: ثقيل + خفيف بعدّادات، بيتطبق على القسم الحالي.
  Future<void> _openFilterSheet({
    required Map<String, int> heavyCounts,
    required Map<String, int> lightCounts,
  }) async {
    var heavy = _heavyFilter;
    var light = _lightFilter;

    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            Widget section(String title, IconData icon, Color color) {
              return Row(
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 6),
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: AdminLux.text,
                    ),
                  ),
                ],
              );
            }

            return Directionality(
              textDirection: TextDirection.rtl,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.86,
                ),
                decoration: BoxDecoration(
                  color: AdminLux.bg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(26),
                  ),
                  border: Border(
                    top: BorderSide(
                      color: AdminLux.gold.withValues(alpha: 0.35),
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
                          color: AdminLux.line,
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
                                color: AdminLux.gold.withValues(alpha: 0.13),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AdminLux.gold.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Icon(
                                Icons.tune_rounded,
                                color: AdminLux.gold,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'فلترة بالقماش',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w900,
                                      color: AdminLux.text,
                                    ),
                                  ),
                                  Text(
                                    'اختار نوع القماش — النتائج بتتحدث على طول',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 10.5,
                                      color: AdminLux.muted,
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
                                color: AdminLux.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              section(
                                'القماش الثقيل',
                                Icons.layers_rounded,
                                AdminLux.gold,
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 7,
                                runSpacing: 7,
                                children: [
                                  _filterChip(
                                    label: GalleryOptions.all,
                                    count: heavyCounts[GalleryOptions.all] ?? 0,
                                    selected: heavy == null,
                                    onTap: () => setSheet(() => heavy = null),
                                  ),
                                  for (final fabric
                                      in GalleryOptions.heavyFabrics)
                                    _filterChip(
                                      label: fabric,
                                      count: heavyCounts[fabric] ?? 0,
                                      selected: heavy == fabric,
                                      onTap: () =>
                                          setSheet(() => heavy = fabric),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              section(
                                'القماش الخفيف',
                                Icons.blur_on_rounded,
                                AdminLux.violet,
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 7,
                                runSpacing: 7,
                                children: [
                                  _filterChip(
                                    label: GalleryOptions.all,
                                    count: lightCounts[GalleryOptions.all] ?? 0,
                                    selected: light == null,
                                    onTap: () => setSheet(() => light = null),
                                  ),
                                  for (final fabric
                                      in GalleryOptions.lightFabrics)
                                    _filterChip(
                                      label: fabric,
                                      count: lightCounts[fabric] ?? 0,
                                      selected: light == fabric,
                                      onTap: () =>
                                          setSheet(() => light = fabric),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                        decoration: BoxDecoration(
                          color: AdminLux.panel,
                          border: Border(top: BorderSide(color: AdminLux.line)),
                        ),
                        child: Row(
                          children: [
                            TextButton(
                              onPressed: () => setSheet(() {
                                heavy = null;
                                light = null;
                              }),
                              style: TextButton.styleFrom(
                                foregroundColor: AdminLux.muted,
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
                                onPressed: () =>
                                    Navigator.pop(sheetContext, true),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AdminLux.gold,
                                  foregroundColor: AppColors.bgDark,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 22,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.check_rounded, size: 18),
                                label: const Text(
                                  'تطبيق الفلتر',
                                  style: TextStyle(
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

    if (applied != true || !mounted) return;
    setState(() {
      _heavyFilter = heavy;
      _lightFilter = light;
      _selectedIds.clear();
      _selectionMode = false;
    });
  }

  Widget _filterChip({
    required String label,
    required int count,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? AdminLux.gold.withValues(alpha: 0.16)
                : AdminLux.panel,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected ? AdminLux.gold : AdminLux.line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: selected ? AdminLux.goldLight : AdminLux.text,
                ),
              ),
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? AdminLux.gold.withValues(alpha: 0.22)
                      : AdminLux.gold.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$count',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: selected ? AdminLux.goldLight : AdminLux.gold,
                  ),
                ),
              ),
            ],
          ),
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
      color: AdminLux.muted,
    ),
  );

  Widget _switchTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(
        color: AdminLux.panel,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: value ? color.withValues(alpha: 0.5) : AdminLux.line,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: AdminLux.text,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 9.5,
                    color: AdminLux.muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.82,
            child: Switch(
              value: value,
              onChanged: onChanged,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              thumbColor: WidgetStateProperty.resolveWith(
                (states) =>
                    states.contains(WidgetState.selected) ? color : null,
              ),
              trackColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? color.withValues(alpha: 0.45)
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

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
                ? AdminLux.gold.withValues(alpha: 0.16)
                : AdminLux.panel,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected ? AdminLux.gold : AdminLux.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: selected ? AdminLux.goldLight : AdminLux.text,
            ),
          ),
        ),
      ),
    );
  }

  Widget _dropdown(
    String? value,
    List<String> items,
    ValueChanged<String?> onChanged, {
    VoidCallback? onAdd,
  }) {
    final safeItems = GalleryOptions.withCurrent(items, value);
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(
              color: AdminLux.panel,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: AdminLux.line),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                dropdownColor: AdminLux.panel,
                borderRadius: BorderRadius.circular(13),
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AdminLux.gold,
                ),
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: AdminLux.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
                items: [
                  for (final item in safeItems)
                    DropdownMenuItem(value: item, child: Text(item)),
                ],
                onChanged: onChanged,
              ),
            ),
          ),
        ),
        if (onAdd != null) ...[
          const SizedBox(width: 8),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(13),
              onTap: onAdd,
              child: Container(
                width: 46,
                height: 47,
                decoration: BoxDecoration(
                  color: AdminLux.gold.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: AdminLux.gold.withValues(alpha: 0.55),
                  ),
                ),
                child: Icon(Icons.add_rounded, color: AdminLux.gold, size: 21),
              ),
            ),
          ),
        ],
      ],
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
    this.onToggleHidden,
    this.selectionMode = false,
    this.selected = false,
  });

  final DocumentSnapshot doc;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final ValueChanged<DocumentSnapshot> onEdit;
  final ValueChanged<String>? onDelete;
  final ValueChanged<DocumentSnapshot>? onToggleHidden;
  final bool selectionMode;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final url = data['url']?.toString() ?? '';
    final category = data['category']?.toString() ?? '—';
    final isAccessory = GalleryOptions.isAccessory(category);
    final hidden = galleryIsHidden(data);
    final cover = galleryIsCover(data);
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
            color: AdminLux.panel,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: selected ? AdminLux.gold : AdminLux.line,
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
                        placeholder: (_, _) =>
                            Container(color: AdminLux.panel2),
                        errorWidget: (_, _, _) => Container(
                          color: AdminLux.panel2,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: AdminLux.muted,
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
                                  color: AdminLux.gold,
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
                                    color: AdminLux.text,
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
                            color:
                                (isAccessory ? AdminLux.violet : AdminLux.sky)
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
                      if (hidden || cover)
                        Positioned(
                          left: 6,
                          bottom: 6,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (cover)
                                _statusBadge(
                                  'الغلاف',
                                  Icons.photo_size_select_large_rounded,
                                  AdminLux.gold,
                                ),
                              if (cover && hidden) const SizedBox(width: 4),
                              if (hidden)
                                _statusBadge(
                                  'مخفي',
                                  Icons.visibility_off_rounded,
                                  AdminLux.orange,
                                ),
                            ],
                          ),
                        ),
                      if (selectionMode)
                        Positioned.fill(
                          child: Container(
                            color: selected
                                ? AdminLux.gold.withValues(alpha: 0.16)
                                : Colors.black.withValues(alpha: 0.18),
                            alignment: Alignment.center,
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected
                                    ? AdminLux.gold
                                    : Colors.black.withValues(alpha: 0.45),
                                border: Border.all(
                                  color: selected
                                      ? AdminLux.gold
                                      : AdminLux.text.withValues(alpha: 0.7),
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
                          color: AdminLux.muted,
                        ),
                      ),
                    ),
                    if (!selectionMode) ...[
                      if (onToggleHidden != null)
                        _action(
                          icon: hidden
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          color: hidden ? AdminLux.orange : AdminLux.green,
                          tooltip: hidden
                              ? 'إظهار في المعرض'
                              : 'إخفاء من المعرض',
                          onTap: () => onToggleHidden!(doc),
                        ),
                      _action(
                        icon: Icons.edit_outlined,
                        color: AdminLux.gold,
                        tooltip: 'تعديل',
                        onTap: () => onEdit(doc),
                      ),
                      if (onDelete != null)
                        _action(
                          icon: Icons.delete_outline_rounded,
                          color: AdminLux.red,
                          tooltip: 'نقل للسلة',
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

  Widget _statusBadge(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 9.5, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 8,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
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
