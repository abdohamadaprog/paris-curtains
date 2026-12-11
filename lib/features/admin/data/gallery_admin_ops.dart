import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/services/cloudinary_service.dart';
import '../../../core/utils/gallery_flags.dart';

/// عمليات إدارة صور المعرض المشتركة بين الإدارة والسلة والترتيب.
///
/// كل الحقول الجديدة اختيارية، فالصور القديمة بتفضل شغالة زي ما هي.
class GalleryAdminOps {
  GalleryAdminOps._();

  static CollectionReference<Map<String, dynamic>> get _images =>
      FirebaseFirestore.instance.collection('gallery_images');

  /// إخفاء/إظهار الصورة من واجهة العميل من غير حذفها.
  static Future<void> setHidden(String docId, bool hidden) {
    return _images.doc(docId).update({kGalleryHiddenField: hidden});
  }

  /// نقل مجموعة صور لسلة المحذوفات (حذف ناعم).
  static Future<void> softDelete(Iterable<String> ids) async {
    final list = ids.toList();
    if (list.isEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    final now = FieldValue.serverTimestamp();
    for (final id in list) {
      batch.update(_images.doc(id), {
        kGalleryDeletedField: true,
        kGalleryDeletedAtField: now,
      });
    }
    await batch.commit();
  }

  /// ترجيع صور من السلة للمعرض.
  static Future<void> restore(Iterable<String> ids) async {
    final list = ids.toList();
    if (list.isEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    for (final id in list) {
      batch.update(_images.doc(id), {
        kGalleryDeletedField: false,
        kGalleryDeletedAtField: null,
      });
    }
    await batch.commit();
  }

  /// تعيين صورة كغلاف الرئيسية. صورة واحدة بس بتكون غلاف.
  static Future<void> setCover(String docId, bool cover) async {
    final batch = FirebaseFirestore.instance.batch();
    if (cover) {
      final current = await _images
          .where(kGalleryCoverField, isEqualTo: true)
          .get();
      for (final doc in current.docs) {
        if (doc.id == docId) continue;
        batch.update(doc.reference, {kGalleryCoverField: false});
      }
    }
    batch.update(_images.doc(docId), {kGalleryCoverField: cover});
    await batch.commit();
  }

  /// حذف نهائي: من Firestore ومن Cloudinary (بيتم من السلة بس).
  static Future<int> purge(Iterable<String> ids) async {
    var cleared = 0;
    for (final id in ids) {
      try {
        final ref = _images.doc(id);
        String? url;
        try {
          url = (await ref.get()).data()?['url']?.toString();
        } catch (_) {}
        await ref.delete();
        if (url != null && url.isNotEmpty) {
          await CloudinaryService.deleteByUrl(url);
        }
        cleared++;
      } catch (error) {
        debugPrint('Permanent delete failed for $id: $error');
      }
    }
    return cleared;
  }
}
