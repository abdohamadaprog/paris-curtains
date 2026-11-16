import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// روابط التواصل مع باريس للستائر — مصدر واحد للرقم في كل الشاشات.
///
/// الفتح بيجرّب تطبيق الواتساب الأول وبعدها رابط الويب، عشان يشتغل
/// سواء التطبيق متثبت أو لأ، ولو الاتنين فشلوا بنطلّع رسالة واضحة.
class ParisContact {
  ParisContact._();

  /// رقم المحل (عرض بأرقام عربية في الواجهة، وبصيغة دولية في الروابط).
  static const String phone = '01027867463';

  static String get intlPhone {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('20')) return digits;
    return '20${digits.startsWith('0') ? digits.substring(1) : digits}';
  }

  static Future<void> openWhatsApp(
    BuildContext context, {
    String? message,
  }) async {
    final text = Uri.encodeComponent(
      message?.trim().isNotEmpty == true
          ? message!.trim()
          : 'السلام عليكم، عايز أستفسر عن ستائر من باريس للستائر',
    );
    final appUrl = Uri.parse('whatsapp://send?phone=$intlPhone&text=$text');
    final webUrl = Uri.parse('https://wa.me/$intlPhone?text=$text');

    try {
      final launched =
          await launchUrl(appUrl, mode: LaunchMode.externalApplication) ||
          await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        _snack(context, 'مقدرناش نفتح واتساب، جرّب تاني.');
      }
    } catch (_) {
      try {
        await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      } catch (_) {
        if (context.mounted) {
          _snack(context, 'مقدرناش نفتح واتساب، اتأكد إنه متثبت.');
        }
      }
    }
  }

  static Future<void> call(BuildContext context) async {
    final uri = Uri(scheme: 'tel', path: phone);
    try {
      final launched =
          await launchUrl(uri) ||
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        _snack(context, 'مقدرناش نفتح لوحة الاتصال.');
      }
    } catch (_) {
      if (context.mounted) {
        _snack(context, 'مقدرناش نفتح لوحة الاتصال.');
      }
    }
  }

  static void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }
}
