/// حقول حالة صور المعرض — مشتركة بين واجهة العملاء ولوحة الإدارة.
///
/// كل الحقول اختيارية: أي صورة قديمة من غير الحقول دي بتتعامل كـ«منشورة،
/// مش محذوفة، مش غلاف» عشان مفيش أي بيانات قديمة تتأثر.
library;

const String kGalleryHiddenField = 'is_hidden';
const String kGalleryDeletedField = 'is_deleted';
const String kGalleryDeletedAtField = 'deleted_at';
const String kGalleryCoverField = 'is_cover';

/// الصورة مخفية من واجهة العملاء (لسه موجودة في الأدمن).
bool galleryIsHidden(Map<String, dynamic> data) =>
    data[kGalleryHiddenField] == true;

/// الصورة في سلة المحذوفات (مش بتتحذف نهائي غير من السلة).
bool galleryIsDeleted(Map<String, dynamic> data) =>
    data[kGalleryDeletedField] == true;

/// الصورة هي غلاف الرئيسية (الكارت الكبير الأول).
bool galleryIsCover(Map<String, dynamic> data) =>
    data[kGalleryCoverField] == true;

/// هل تظهر للعميل في المعرض؟
bool galleryIsVisible(Map<String, dynamic> data) =>
    !galleryIsHidden(data) && !galleryIsDeleted(data);
