import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/digits.dart';
import '../../../core/utils/gallery_flags.dart';
import '../../../core/utils/image_url.dart';
import '../../../core/utils/responsive.dart';
import '../data/gallery_admin_ops.dart';
import '../data/gallery_options.dart';
import '../theme/admin_lux.dart';
import '../widgets/gallery_ui.dart';

/// سلة المحذوفات: الصور اللي اتشالت من المعرض بتفضل هنا لحد ما ترجّعها
/// أو تمسحها نهائيًا (وقتها بس بتتمسح من Cloudinary).
class GalleryTrashPage extends StatefulWidget {
  const GalleryTrashPage({super.key});

  @override
  State<GalleryTrashPage> createState() => _GalleryTrashPageState();
}

class _GalleryTrashPageState extends State<GalleryTrashPage> {
  final Set<String> _busyIds = {};
  bool _emptying = false;

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
    Color? color,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AdminLux.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: (color ?? AdminLux.red).withValues(alpha: 0.4),
            ),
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
                backgroundColor: color ?? AdminLux.red,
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

  Future<void> _restore(DocumentSnapshot doc) async {
    if (_busyIds.contains(doc.id)) return;
    setState(() => _busyIds.add(doc.id));
    try {
      await GalleryAdminOps.restore([doc.id]);
      if (mounted) GalleryUi.snack(context, 'تم ترجيع الصورة للمعرض');
    } catch (error) {
      debugPrint('Restore failed: $error');
      if (mounted) {
        GalleryUi.snack(context, 'تعذر ترجيع الصورة، جرّب تاني', error: true);
      }
    } finally {
      if (mounted) setState(() => _busyIds.remove(doc.id));
    }
  }

  Future<void> _purgeOne(DocumentSnapshot doc) async {
    if (_busyIds.contains(doc.id)) return;
    final confirm = await _confirm(
      title: 'حذف نهائي؟',
      message:
          'الصورة هتتمسح من المعرض ومن Cloudinary نهائيًا، ومش هينفع ترجّعها تاني.',
      confirmLabel: 'حذف نهائي',
    );
    if (confirm != true || !mounted) return;

    setState(() => _busyIds.add(doc.id));
    try {
      final cleared = await GalleryAdminOps.purge([doc.id]);
      if (!mounted) return;
      GalleryUi.snack(
        context,
        cleared == 1 ? 'تم الحذف النهائي' : 'تعذر الحذف النهائي',
        error: cleared != 1,
      );
    } finally {
      if (mounted) setState(() => _busyIds.remove(doc.id));
    }
  }

  Future<void> _emptyTrash(List<DocumentSnapshot> docs) async {
    if (docs.isEmpty || _emptying) return;
    final count = docs.length;
    final confirm = await _confirm(
      title: 'تفريغ السلة؟',
      message:
          'هيتم حذف $count صورة نهائيًا من المعرض ومن Cloudinary. مش هينفع '
          'ترجّعهم تاني.',
      confirmLabel: 'حذف الكل نهائي',
    );
    if (confirm != true || !mounted) return;

    setState(() => _emptying = true);
    var cleared = 0;
    try {
      cleared = await GalleryAdminOps.purge(docs.map((d) => d.id));
    } catch (error) {
      debugPrint('Empty trash failed: $error');
    }
    if (!mounted) return;
    setState(() => _emptying = false);
    GalleryUi.snack(
      context,
      cleared == count
          ? 'تم تفريغ السلة — $cleared صورة'
          : 'تم حذف $cleared من $count صورة',
      error: cleared != count,
    );
  }

  String _deletedOn(Map<String, dynamic> data) {
    final raw = data[kGalleryDeletedAtField];
    if (raw is! Timestamp) return '';
    final date = raw.toDate();
    return toArabicDigits('${date.day}/${date.month}/${date.year}');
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
          'سلة المحذوفات',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w900,
            fontSize: 17,
            color: AdminLux.text,
          ),
        ),
      ),
      body: Responsive.center(
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('gallery_images')
              .where(kGalleryDeletedField, isEqualTo: true)
              .snapshots(),
          builder: (context, snap) {
            if (snap.hasError) {
              return GalleryEmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'تعذر تحميل السلة',
                message: 'راجع اتصال الإنترنت وصلاحيات Firebase.',
              );
            }
            if (!snap.hasData) {
              return Center(
                child: CircularProgressIndicator(color: AdminLux.gold),
              );
            }

            final docs = snap.data!.docs.toList()
              ..sort((a, b) {
                final ad = a.data()[kGalleryDeletedAtField];
                final bd = b.data()[kGalleryDeletedAtField];
                final am = ad is Timestamp ? ad.millisecondsSinceEpoch : 0;
                final bm = bd is Timestamp ? bd.millisecondsSinceEpoch : 0;
                return bm.compareTo(am);
              });

            if (docs.isEmpty) {
              return const GalleryEmptyState(
                icon: Icons.delete_outline_rounded,
                title: 'السلة فاضية',
                message:
                    'أي صورة تنقلها للسلة من إدارة المعرض هتظهر هنا، وتقدر '
                    'ترجّعها قبل الحذف النهائي.',
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: GalleryHero(
                    title: 'سلة المحذوفات',
                    subtitle:
                        'الصور هنا مش ظاهرة للعملاء. رجّعها للمعرض أو امسحها '
                        'نهائيًا — الحذف النهائي بيمسحها من Cloudinary كمان.',
                    icon: Icons.delete_sweep_rounded,
                    trailing: _emptying
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : TextButton.icon(
                            onPressed: () => _emptyTrash(docs),
                            style: TextButton.styleFrom(
                              foregroundColor: AdminLux.red,
                            ),
                            icon: const Icon(
                              Icons.delete_forever_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'تفريغ',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                              ),
                            ),
                          ),
                    stats: [
                      GalleryStat(
                        label: 'في السلة',
                        value: toArabicDigits('${docs.length}'),
                        color: AdminLux.orange,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: Responsive.gridCount(
                        context,
                        phone: 2,
                        tablet: 3,
                        desktop: 4,
                      ),
                      mainAxisExtent: Responsive.value(
                        context,
                        phone: 214.0,
                        tablet: 220.0,
                        desktop: 228.0,
                      ),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: docs.length,
                    itemBuilder: (context, i) {
                      final doc = docs[i];
                      return _TrashCard(
                        doc: doc,
                        busy: _busyIds.contains(doc.id) || _emptying,
                        deletedOn: _deletedOn(doc.data()),
                        onRestore: () => _restore(doc),
                        onPurge: () => _purgeOne(doc),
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
}

class _TrashCard extends StatelessWidget {
  const _TrashCard({
    required this.doc,
    required this.busy,
    required this.deletedOn,
    required this.onRestore,
    required this.onPurge,
  });

  final DocumentSnapshot doc;
  final bool busy;
  final String deletedOn;
  final VoidCallback onRestore;
  final VoidCallback onPurge;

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

    return Container(
      decoration: BoxDecoration(
        color: AdminLux.panel,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AdminLux.red.withValues(alpha: 0.35)),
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
                    color: Colors.black.withValues(alpha: 0.45),
                    colorBlendMode: BlendMode.darken,
                    placeholder: (_, _) => Container(color: AdminLux.panel2),
                    errorWidget: (_, _, _) => Container(
                      color: AdminLux.panel2,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: AdminLux.muted,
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
                        color: AdminLux.red.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isAccessory ? 'إكسسوار' : category,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  if (deletedOn.isNotEmpty)
                    Positioned(
                      left: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          'اتحذفت $deletedOn',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            color: AdminLux.muted,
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
                      color: AdminLux.muted,
                    ),
                  ),
                ),
                Tooltip(
                  message: 'ترجيع للمعرض',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: busy ? null : onRestore,
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              Icons.restore_rounded,
                              size: 18,
                              color: AdminLux.green,
                            ),
                    ),
                  ),
                ),
                Tooltip(
                  message: 'حذف نهائي',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: busy ? null : onPurge,
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: Icon(
                        Icons.delete_forever_rounded,
                        size: 18,
                        color: AdminLux.red,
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
}
