import 'package:flutter_test/flutter_test.dart';
import 'package:paris_curtains/features/admin/data/gallery_options.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GalleryOptions.ensureLoaded();
  });

  test('إضافة قماش جديد بتظهر في القوائم وبتتحفظ', () async {
    final added = await GalleryOptions.addFabric(
      name: 'قطيفة ملكي',
      heavy: true,
    );
    expect(added, isTrue);
    expect(GalleryOptions.heavyFabrics, contains('قطيفة ملكي'));
    expect(GalleryOptions.lightFabrics, isNot(contains('قطيفة ملكي')));

    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString('gallery_custom_fabrics_v1'),
      contains('قطيفة ملكي'),
    );
  });

  test('نفس الاسم مش بيتكرر', () async {
    expect(
      await GalleryOptions.addFabric(name: 'قطيفة ملكي', heavy: true),
      isFalse,
    );
    expect(
      await GalleryOptions.addFabric(name: 'قطيفة هامر', heavy: true),
      isFalse,
    );
  });

  test('نوع إكسسوار جديد بيتضاف مرة واحدة وبيظهر في الفلاتر', () async {
    expect(await GalleryOptions.addAccessoryType('تراك مخفي'), isTrue);
    expect(
      GalleryOptions.accessoryTypeValues,
      contains('تراك مخفي'),
    );
    expect(
      GalleryOptions.accessoryTypeValues.contains(GalleryOptions.all),
      isFalse,
    );
    expect(await GalleryOptions.addAccessoryType('تراك مخفي'), isFalse);
  });

  test('الأسماء الفاضية بتترفض', () async {
    expect(await GalleryOptions.addFabric(name: '   ', heavy: false), isFalse);
    expect(await GalleryOptions.addAccessoryType(''), isFalse);
  });

  test('withCurrent بتحافظ على قيمة قديمة مش موجودة في القائمة', () {
    final result = GalleryOptions.withCurrent(['أ', 'ب'], 'ج');
    expect(result, contains('ج'));
    expect(
      GalleryOptions.withCurrent(['أ', 'ب'], 'أ'),
      equals(['أ', 'ب']),
    );
  });
}
