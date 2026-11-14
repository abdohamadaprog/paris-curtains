import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_palette.dart';

/// نافذة صغيرة لإضافة اسم جديد (قماش أو نوع إكسسوار) من غير ما تسيب الشاشة.
///
/// بترجع الاسم بعد التنظيف، أو null لو المستخدم قفل. بتتحقق من التكرار
/// والمسافات الزيادة، وعشان كده الشاشات بتعتمد عليها في كل الإضافات.
Future<String?> showAddOptionDialog(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String hint,
  required List<String> existing,
}) async {
  final controller = TextEditingController();
  String? error;

  final result = await showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          void submit() {
            final value = controller.text.trim().replaceAll(RegExp(r'\s+'), ' ');
            if (value.isEmpty) {
              setDialogState(() => error = 'اكتب الاسم الأول');
              return;
            }
            if (existing.contains(value)) {
              setDialogState(() => error = 'الاسم ده موجود بالفعل');
              return;
            }
            if (value.length > 40) {
              setDialogState(() => error = 'الاسم طويل أوي — اختصره شوية');
              return;
            }
            Navigator.pop(dialogContext, value);
          }

          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: AppPalette.panel,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: AppPalette.line),
              ),
              title: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: AppColors.goldGradient,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: AppColors.bgDark,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: AppPalette.text,
                      ),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11,
                      height: 1.6,
                      color: AppPalette.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppPalette.text,
                    ),
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppPalette.muted,
                      ),
                      errorText: error,
                      errorStyle: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 10,
                      ),
                      filled: true,
                      fillColor: AppPalette.panel2,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppPalette.line),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppPalette.line),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppPalette.gold),
                      ),
                    ),
                    onChanged: (_) {
                      if (error != null) setDialogState(() => error = null);
                    },
                    onSubmitted: (_) => submit(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    'إلغاء',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: AppPalette.muted,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.gold,
                    foregroundColor: AppColors.bgDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text(
                    'إضافة',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );

  controller.dispose();
  return result;
}
