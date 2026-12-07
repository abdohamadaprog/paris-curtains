import 'package:flutter/widgets.dart';

/// نقاط قياس موحّدة لكل التطبيق (موبايل / تابلت / ديسكتوب).
///
/// الأرقام مختارة عشان تحافظ على شكل الموبايل زي ما هو، وتفتح المجال
/// لشكل أوسع على التابلت والشاشات الكبيرة من غير ما أي منطق يتغيّر.
abstract final class Responsive {
  /// أقل عرض بنعتبره تابلت (نفس الرقم اللي كانت بتستخدمه الفاتورة).
  static const double wideMin = 760;

  /// من هنا نعتبرها شاشة كبيرة/ديسكتوب.
  static const double desktopMin = 1100;

  /// أقصى عرض لل content في الصفحات الواسعة (زي الفاتورة).
  static const double contentMaxWidth = 1120;

  static double width(BuildContext context) =>
      MediaQuery.of(context).size.width;

  static bool isWide(BuildContext context) => width(context) >= wideMin;

  static bool isPhone(BuildContext context) => !isWide(context);

  static bool isDesktop(BuildContext context) => width(context) >= desktopMin;

  /// قيمة مختلفة حسب المقاس. لو قيمة التابلت/الديسكتوب مش موجودة
  /// بنرجّع للي قبلها، فالموبايل ما يتأثرش أبدًا.
  static T value<T>(
    BuildContext context, {
    required T phone,
    T? tablet,
    T? desktop,
  }) {
    final w = width(context);
    if (w >= desktopMin) return desktop ?? tablet ?? phone;
    if (w >= wideMin) return tablet ?? phone;
    return phone;
  }

  /// عدد أعمدة مناسب للـ Grid حسب عرض الشاشة.
  static int gridCount(
    BuildContext context, {
    int phone = 2,
    int tablet = 3,
    int desktop = 4,
  }) {
    return value(context, phone: phone, tablet: tablet, desktop: desktop);
  }

  /// هوامش الصفحة: صغيرة على الموبايل وأوسع على الشاشات الكبيرة.
  static EdgeInsets pagePadding(BuildContext context) => EdgeInsets.symmetric(
    horizontal: value(context, phone: 14, tablet: 20, desktop: 28),
  );

  /// يوسّط المحتوى ويمنعه من التمدد على الشاشات الكبيرة.
  /// على الموبايل (أقل من 1120) ما بيغيّر حاجة.
  static Widget center(Widget child, {double maxWidth = contentMaxWidth}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        // عرض تام داخل السقف ده، عشان صفحات زي الـ Column والقوائم
        // تفضل ممتلىء زي ما كانت في الـ Scaffold الأصلي.
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
