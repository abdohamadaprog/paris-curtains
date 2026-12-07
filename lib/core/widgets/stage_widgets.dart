import 'package:flutter/material.dart';

import '../constants/work_stage.dart';
import '../utils/digits.dart';

String _arabicNumber(int n) => toArabicDigits(n);

/// الشكل اللي بيظهر جوه دايرة المرحلة: رقم المرحلة (١–٥)، وأيقونة انتظار للمرحلة المؤجلة.
Widget stageMark(int stage, Color color, {double size = 18}) {
  if (WorkStage.isCancelled(stage)) {
    return Icon(Icons.hourglass_top_rounded, color: color, size: size + 2);
  }
  return Text(
    _arabicNumber(stage),
    style: TextStyle(
      color: color,
      fontWeight: FontWeight.w900,
      fontSize: size,
    ),
  );
}

/// نص المرحلة في القوايم: "٢ • جاري التحضير" أو "ملغي" من غير رقم.
String stageMenuLabel(int stage) {
  final label = WorkStage.labels[stage] ?? '';
  return WorkStage.isCancelled(stage)
      ? label
      : '${_arabicNumber(stage)} • $label';
}

/// تأكيد نقل الشغلانة للانتظار قبل ما تتحفظ (عشان الضغطة الغلط متبوّظش شغل عميل).
/// بترجّع true لو المستخدم أكّد.
Future<bool> confirmCancelWork(
  BuildContext context, {
  String? clientName,
}) async {
  final name = (clientName ?? '').trim();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('نقل الشغلانة للانتظار؟'),
      content: Text(
        name.isEmpty
            ? 'هتتحط الشغلانة في قائمة الانتظار ومش هتظهر في الشغل الحالي. '
                  'تقدر ترجّعها لأي مرحلة في أي وقت.'
            : 'شغلانة "$name" هتتحط في قائمة الانتظار ومش هتظهر في الشغل الحالي. '
                  'تقدر ترجّعها لأي مرحلة في أي وقت.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('لأ، سيبها'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: WorkStage.colors[WorkStage.cancelled],
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('أيوه، انقلها'),
        ),
      ],
    ),
  );
  return ok == true;
}
