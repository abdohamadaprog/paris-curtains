import 'package:flutter_test/flutter_test.dart';
import 'package:paris_curtains/core/utils/gallery_flags.dart';

void main() {
  group('حالة صور المعرض', () {
    test('الصور القديمة من غير حقول بتفضل ظاهرة ومش غلاف', () {
      final data = <String, dynamic>{'url': 'https://example.com/a.jpg'};
      expect(galleryIsHidden(data), isFalse);
      expect(galleryIsDeleted(data), isFalse);
      expect(galleryIsCover(data), isFalse);
      expect(galleryIsVisible(data), isTrue);
    });

    test('المخفية بتختفي من العميل بس مش محذوفة', () {
      final data = <String, dynamic>{kGalleryHiddenField: true};
      expect(galleryIsHidden(data), isTrue);
      expect(galleryIsDeleted(data), isFalse);
      expect(galleryIsCover(data), isFalse);
      expect(galleryIsVisible(data), isFalse);
    });

    test('اللي في السلة مش ظاهرة', () {
      final data = <String, dynamic>{kGalleryDeletedField: true};
      expect(galleryIsDeleted(data), isTrue);
      expect(galleryIsVisible(data), isFalse);
    });

    test('الغلاف لسه ظاهر', () {
      final data = <String, dynamic>{kGalleryCoverField: true};
      expect(galleryIsCover(data), isTrue);
      expect(galleryIsVisible(data), isTrue);
    });

    test('المخفي والمحذوف مع بعض مش ظاهر', () {
      final data = <String, dynamic>{
        kGalleryHiddenField: true,
        kGalleryDeletedField: true,
      };
      expect(galleryIsVisible(data), isFalse);
    });

    test('قيمة غير true متعدّش كحالة مفعّلة', () {
      final data = <String, dynamic>{
        kGalleryHiddenField: 'true',
        kGalleryDeletedField: 1,
        kGalleryCoverField: false,
      };
      expect(galleryIsHidden(data), isFalse);
      expect(galleryIsDeleted(data), isFalse);
      expect(galleryIsCover(data), isFalse);
      expect(galleryIsVisible(data), isTrue);
    });
  });
}
